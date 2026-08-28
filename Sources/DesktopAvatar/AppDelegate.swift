import AppKit

final class AvatarPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: AvatarPanel!
    private var avatarView: AvatarView!
    private var statusItem: NSStatusItem!
    private var settingsWindowController: SettingsWindowController?
    private let defaults = UserDefaults.standard
    private var currentLanguage: AppLanguage {
        get {
            guard let raw = defaults.string(forKey: "appLanguage"), let saved = AppLanguage(rawValue: raw) else { return AppLanguage.system }
            return saved
        }
        set { defaults.set(newValue.rawValue, forKey: "appLanguage") }
    }

    private var selectedCharacterID: String {
        get { defaults.string(forKey: "selectedCharacterID") ?? CharacterDefinition.girl.id }
        set { defaults.set(newValue, forKey: "selectedCharacterID") }
    }

    private var unlockedCharacterIDs: Set<String> {
        var result: Set<String> = [CharacterDefinition.girl.id, CharacterDefinition.cat.id]
        if defaults.double(forKey: "boy.unlockUntil") > Date().timeIntervalSince1970 {
            result.insert(CharacterDefinition.boy.id)
        }
        return result
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        L10n.language = currentLanguage
        NSApp.setActivationPolicy(.accessory)
        createPanel()
        createStatusMenu()
        panel.orderFrontRegardless()
        print("AVATAR_WINDOW_ID=\(panel.windowNumber)")
        if ProcessInfo.processInfo.environment["AVATAR_OPEN_SETTINGS"] == "1" {
            DispatchQueue.main.async { [weak self] in self?.openSettings() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        savePosition()
    }

    private func createPanel() {
        let size = NSSize(width: 110, height: 145)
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
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false

        avatarView = AvatarView(engine: EmotionEngine(personality: CharacterDefinition.girl.personality))
        if CharacterDefinition.all.contains(where: { $0.id == selectedCharacterID }), unlockedCharacterIDs.contains(selectedCharacterID) {
            avatarView.characterID = selectedCharacterID
        } else {
            selectedCharacterID = CharacterDefinition.girl.id
            avatarView.characterID = CharacterDefinition.girl.id
        }
        if let previewID = ProcessInfo.processInfo.environment["AVATAR_PREVIEW_CHARACTER"],
           CharacterDefinition.all.contains(where: { $0.id == previewID }) {
            avatarView.characterID = previewID
        }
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
        if statusItem == nil {
            statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        }
        statusItem.button?.image = NSImage(systemSymbolName: "face.smiling.inverse", accessibilityDescription: L10n.text("appTitle"))
        let menu = NSMenu()
        let characterName: String
        switch selectedCharacterID {
        case CharacterDefinition.girl.id: characterName = L10n.text("momo")
        case CharacterDefinition.cat.id: characterName = L10n.text("mimi")
        default: characterName = L10n.text("tori")
        }
        let title = NSMenuItem(title: "\(characterName) · \(L10n.text("appTitle"))", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("greet"), action: #selector(greet), keyEquivalent: "g")
        menu.addItem(withTitle: L10n.text("toggle"), action: #selector(toggleVisibility), keyEquivalent: "h")
        menu.addItem(withTitle: L10n.text("reset"), action: #selector(resetPosition), keyEquivalent: "r")
        menu.addItem(withTitle: L10n.text("settings"), action: #selector(openSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        let emotionMenu = NSMenuItem(title: L10n.text("emotionPreview"), action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for emotion in Emotion.allCases {
            let item = NSMenuItem(title: L10n.emotion(emotion), action: #selector(previewEmotion(_:)), keyEquivalent: "")
            item.representedObject = emotion.rawValue
            submenu.addItem(item)
        }
        emotionMenu.submenu = submenu
        menu.addItem(emotionMenu)
        let actionMenu = NSMenuItem(title: L10n.text("actionPreview"), action: nil, keyEquivalent: "")
        let actionSubmenu = NSMenu()
        for action in AvatarAction.allCases {
            let item = NSMenuItem(title: L10n.action(action), action: #selector(previewAction(_:)), keyEquivalent: "")
            item.representedObject = action.rawValue
            actionSubmenu.addItem(item)
        }
        actionMenu.submenu = actionSubmenu
        menu.addItem(actionMenu)
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("quit"), action: #selector(quit), keyEquivalent: "q")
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
        let x = screen.visibleFrame.midX - panel.frame.width / 2
        let y = screen.visibleFrame.maxY - panel.frame.height + 12
        panel.setFrameOrigin(NSPoint(x: x, y: y))
        savePosition()
    }

    @objc private func openSettings() {
        NSApp.setActivationPolicy(.regular)
        if settingsWindowController == nil {
            let controller = SettingsWindowController(selectedCharacterID: selectedCharacterID, unlockedCharacterIDs: unlockedCharacterIDs, currentLanguage: currentLanguage)
            controller.onCharacterSelected = { [weak self] id in self?.selectCharacter(id) }
            controller.onRewardRequested = { [weak self] id in self?.simulateRewardedAd(for: id) }
            controller.onLanguageSelected = { [weak self] language in self?.selectLanguage(language) }
            controller.onClose = { NSApp.setActivationPolicy(.accessory) }
            settingsWindowController = controller
        }
        settingsWindowController?.update(selectedCharacterID: selectedCharacterID, unlockedCharacterIDs: unlockedCharacterIDs, currentLanguage: currentLanguage)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
        settingsWindowController?.window?.orderFrontRegardless()
        if let number = settingsWindowController?.window?.windowNumber {
            print("SETTINGS_WINDOW_ID=\(number)")
        }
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

    private func selectCharacter(_ id: String) {
        guard unlockedCharacterIDs.contains(id) else { return }
        selectedCharacterID = id
        avatarView.characterID = id
        createStatusMenu()
        settingsWindowController?.update(selectedCharacterID: id, unlockedCharacterIDs: unlockedCharacterIDs, currentLanguage: currentLanguage)
        panel.orderFrontRegardless()
    }

    private func simulateRewardedAd(for id: String) {
        guard id == CharacterDefinition.boy.id else { return }
        let alert = NSAlert()
        alert.messageText = L10n.text("rewarded")
        alert.informativeText = L10n.text("unlock24")
        alert.addButton(withTitle: "OK")
        alert.runModal()
        defaults.set(Date().addingTimeInterval(24 * 60 * 60).timeIntervalSince1970, forKey: "boy.unlockUntil")
        settingsWindowController?.update(selectedCharacterID: selectedCharacterID, unlockedCharacterIDs: unlockedCharacterIDs, currentLanguage: currentLanguage)
    }

    private func selectLanguage(_ language: AppLanguage) {
        currentLanguage = language
        L10n.language = language
        createStatusMenu()
        settingsWindowController?.window?.title = L10n.text("settings")
        settingsWindowController?.update(selectedCharacterID: selectedCharacterID, unlockedCharacterIDs: unlockedCharacterIDs, currentLanguage: language)
    }

    private func savePosition() {
        defaults.set(panel.frame.origin.x, forKey: "avatar.x")
        defaults.set(panel.frame.origin.y, forKey: "avatar.y")
    }

    private func moveAutonomously(speed: CGFloat) {
        guard !avatarView.engine.snapshot.isDragging, let screen = panel.screen ?? NSScreen.main else { return }
        var frame = panel.frame
        let direction: CGFloat = avatarView.facingRight ? 1 : -1
        frame.origin.x += speed * direction
        frame.origin.y = screen.visibleFrame.maxY - frame.height + 12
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
        if defaults.integer(forKey: "avatar.positionVersion") >= 3,
           defaults.object(forKey: "avatar.x") != nil,
           NSScreen.screens.contains(where: { $0.visibleFrame.intersects(NSRect(origin: stored, size: size)) }) {
            return stored
        }
        guard let screen = NSScreen.main else { return NSPoint(x: 80, y: 80) }
        defaults.set(3, forKey: "avatar.positionVersion")
        return NSPoint(x: screen.visibleFrame.midX - size.width / 2, y: screen.visibleFrame.maxY - size.height + 12)
    }
}
