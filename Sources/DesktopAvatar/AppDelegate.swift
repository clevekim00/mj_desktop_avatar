import AppKit

final class AvatarPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: AvatarPanel!
    private var avatarView: AvatarView!
    private var statusItem: NSStatusItem!
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        createPanel()
        createStatusMenu()
        panel.orderFrontRegardless()
        print("AVATAR_WINDOW_ID=\(panel.windowNumber)")
    }

    func applicationWillTerminate(_ notification: Notification) {
        savePosition()
    }

    private func createPanel() {
        let size = NSSize(width: 140, height: 190)
        let origin = restoredOrigin(for: size)
        panel = AvatarPanel(
            contentRect: NSRect(origin: origin, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false

        avatarView = AvatarView(engine: EmotionEngine(personality: CharacterDefinition.boy.personality))
        if let raw = ProcessInfo.processInfo.environment["AVATAR_PREVIEW_EMOTION"],
           let emotion = Emotion(rawValue: raw) {
            avatarView.engine.lockEmotionForPreview(emotion)
        }
        if let raw = ProcessInfo.processInfo.environment["AVATAR_PREVIEW_ACTION"],
           let action = AvatarAction(rawValue: raw) {
            avatarView.engine.forceActionForPreview(action)
        }
        avatarView.onDragWindow = { [weak self] delta in
            guard let self else { return }
            var frame = self.panel.frame
            frame.origin.x += delta.x
            frame.origin.y += delta.y
            self.panel.setFrameOrigin(frame.origin)
        }
        avatarView.onDragEnded = { [weak self] in self?.savePosition() }
        avatarView.onAutonomousMove = { [weak self] speed in self?.moveAutonomously(speed: speed) }
        panel.contentView = avatarView
    }

    private func createStatusMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "face.smiling.inverse", accessibilityDescription: "모모")
        let menu = NSMenu()
        let title = NSMenuItem(title: "토리 · 데스크톱 토이", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())
        menu.addItem(withTitle: "토리에게 인사하기", action: #selector(greet), keyEquivalent: "g")
        menu.addItem(withTitle: "캐릭터 보이기/숨기기", action: #selector(toggleVisibility), keyEquivalent: "h")
        menu.addItem(withTitle: "위치 초기화", action: #selector(resetPosition), keyEquivalent: "r")
        menu.addItem(.separator())
        let emotionMenu = NSMenuItem(title: "감정 미리보기", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for emotion in Emotion.allCases {
            let item = NSMenuItem(title: emotion.koreanName, action: #selector(previewEmotion(_:)), keyEquivalent: "")
            item.representedObject = emotion.rawValue
            submenu.addItem(item)
        }
        emotionMenu.submenu = submenu
        menu.addItem(emotionMenu)
        let actionMenu = NSMenuItem(title: "행동 미리보기", action: nil, keyEquivalent: "")
        let actionSubmenu = NSMenu()
        for action in AvatarAction.allCases {
            let item = NSMenuItem(title: action.koreanName, action: #selector(previewAction(_:)), keyEquivalent: "")
            item.representedObject = action.rawValue
            actionSubmenu.addItem(item)
        }
        actionMenu.submenu = actionSubmenu
        menu.addItem(actionMenu)
        menu.addItem(.separator())
        menu.addItem(withTitle: "종료", action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        submenu.items.forEach { $0.target = self }
        actionSubmenu.items.forEach { $0.target = self }
        statusItem.menu = menu
    }

    @objc private func greet() {
        panel.orderFrontRegardless()
        avatarView.engine.handle(.doubleClicked)
    }

    @objc private func toggleVisibility() {
        panel.isVisible ? panel.orderOut(nil) : panel.orderFrontRegardless()
    }

    @objc private func resetPosition() {
        guard let screen = NSScreen.main else { return }
        let x = screen.visibleFrame.maxX - panel.frame.width - 24
        let y = screen.visibleFrame.minY + 24
        panel.setFrameOrigin(NSPoint(x: x, y: y))
        savePosition()
    }

    @objc private func previewEmotion(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let emotion = Emotion(rawValue: raw) else { return }
        switch emotion {
        case .curious: avatarView.engine.handle(.pointerEntered)
        case .amused, .happy: avatarView.engine.handle(.doubleClicked)
        case .surprised, .upset: avatarView.engine.handle(.clicked)
        default: avatarView.engine.forceEmotionForPreview(emotion)
        }
        panel.orderFrontRegardless()
    }

    @objc private func previewAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = AvatarAction(rawValue: raw) else { return }
        avatarView.engine.forceActionForPreview(action)
        panel.orderFrontRegardless()
    }

    @objc private func quit() { NSApp.terminate(nil) }

    private func savePosition() {
        defaults.set(panel.frame.origin.x, forKey: "avatar.x")
        defaults.set(panel.frame.origin.y, forKey: "avatar.y")
    }

    private func moveAutonomously(speed: CGFloat) {
        guard !avatarView.engine.snapshot.isDragging, let screen = panel.screen ?? NSScreen.main else { return }
        var frame = panel.frame
        let direction: CGFloat = avatarView.facingRight ? 1 : -1
        frame.origin.x += speed * direction
        if frame.maxX >= screen.visibleFrame.maxX {
            frame.origin.x = screen.visibleFrame.maxX - frame.width
            avatarView.facingRight = false
        } else if frame.minX <= screen.visibleFrame.minX {
            frame.origin.x = screen.visibleFrame.minX
            avatarView.facingRight = true
        }
        panel.setFrameOrigin(frame.origin)
    }

    private func restoredOrigin(for size: NSSize) -> NSPoint {
        let stored = NSPoint(x: defaults.double(forKey: "avatar.x"), y: defaults.double(forKey: "avatar.y"))
        if defaults.object(forKey: "avatar.x") != nil,
           NSScreen.screens.contains(where: { $0.visibleFrame.intersects(NSRect(origin: stored, size: size)) }) {
            return stored
        }
        guard let screen = NSScreen.main else { return NSPoint(x: 80, y: 80) }
        return NSPoint(x: screen.visibleFrame.maxX - size.width - 24, y: screen.visibleFrame.minY + 24)
    }
}
