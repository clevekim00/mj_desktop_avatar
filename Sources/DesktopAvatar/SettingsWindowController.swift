import AppKit

final class CharacterPreviewView: NSView {
    let characterID: String

    init(characterID: String) {
        self.characterID = characterID
        super.init(frame: NSRect(x: 0, y: 0, width: 120, height: 150))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let snapshot = AvatarSnapshot(
            emotion: .happy, emotionStartedAt: 0, lastInteractionAt: 0,
            blink: 0, lookX: 0, lookY: 0, bounce: 0, wave: 0.2,
            isDragging: false, message: nil, action: .standing, actionPhase: 0.2
        )
        if SpriteCharacterPainter.draw(characterID: characterID, in: ctx, bounds: bounds, snapshot: snapshot, facingRight: true) {
            return
        }
        if characterID == CharacterDefinition.cat.id {
            CatCharacterPainter.draw(in: ctx, bounds: bounds, snapshot: snapshot, facingRight: true)
        } else if characterID == CharacterDefinition.boy.id {
            BoyCharacterPainter.draw(in: ctx, bounds: bounds, snapshot: snapshot, facingRight: true)
        } else {
            SwingingGirlPainter.draw(in: ctx, bounds: bounds, snapshot: snapshot)
        }
    }
}

final class CharacterCardView: NSView {
    var onSelect: (() -> Void)?
    var onUnlock: (() -> Void)?
    private let character: CharacterDefinition
    private let selected: Bool
    private let unlocked: Bool

    init(character: CharacterDefinition, selected: Bool, unlocked: Bool) {
        self.character = character
        self.selected = selected
        self.unlocked = unlocked
        super.init(frame: NSRect(x: 0, y: 0, width: 210, height: 245))
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.borderWidth = selected ? 3 : 1
        layer?.borderColor = selected ? NSColor.systemPurple.cgColor : NSColor.separatorColor.cgColor
        layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        build()
    }

    required init?(coder: NSCoder) { nil }

    private func build() {
        let locked = character.locked && !unlocked
        if locked {
            let lock = NSImageView(frame: NSRect(x: 88, y: 207, width: 34, height: 30))
            lock.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: L10n.text("rewarded"))
            lock.contentTintColor = .systemOrange
            lock.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 24, weight: .bold)
            addSubview(lock)
        }

        let preview = CharacterPreviewView(characterID: character.id)
        preview.frame = NSRect(x: 45, y: 70, width: 120, height: 145)
        addSubview(preview)

        let name = label(character.displayName, size: 17, weight: .semibold)
        name.frame = NSRect(x: 15, y: 47, width: 180, height: 24)
        name.alignment = .center
        addSubview(name)

        let badgeText = character.accessPolicy == .free ? L10n.text("free") : (locked ? L10n.text("rewarded") : L10n.text("unlocked"))
        let badge = label(badgeText, size: 10, weight: .bold)
        badge.textColor = locked ? .systemOrange : .systemGreen
        badge.frame = NSRect(x: 12, y: 28, width: 186, height: 17)
        badge.alignment = .center
        addSubview(badge)

        let button = NSButton(title: selected ? L10n.text("selected") : (locked ? L10n.text("unlock24") : L10n.text("select")), target: self, action: locked ? #selector(unlock) : #selector(selectCharacter))
        button.bezelStyle = .rounded
        button.isEnabled = !selected
        button.frame = NSRect(x: 26, y: 2, width: 158, height: 28)
        addSubview(button)
    }

    private func label(_ text: String, size: CGFloat, weight: NSFont.Weight) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.lineBreakMode = .byTruncatingTail
        return field
    }

    @objc private func selectCharacter() { onSelect?() }
    @objc private func unlock() { onUnlock?() }
}

final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    var onCharacterSelected: ((String) -> Void)?
    var onRewardRequested: ((String) -> Void)?
    var onLanguageSelected: ((AppLanguage) -> Void)?
    var onSizeChanged: ((Double) -> Void)?
    var onClose: (() -> Void)?
    private var selectedCharacterID: String
    private var unlockedCharacterIDs: Set<String>
    private var currentLanguage: AppLanguage
    private var sizeScale: Double
    private weak var sizeValueLabel: NSTextField?
    private lazy var localModels = LocalModelSettingsController()
    private let content = NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 380))

    init(selectedCharacterID: String, unlockedCharacterIDs: Set<String>, currentLanguage: AppLanguage, sizeScale: Double) {
        self.selectedCharacterID = selectedCharacterID
        self.unlockedCharacterIDs = unlockedCharacterIDs
        self.currentLanguage = currentLanguage
        self.sizeScale = sizeScale
        let window = NSWindow(contentRect: content.bounds, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = L10n.text("settings")
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.backgroundColor = .windowBackgroundColor
        window.center()
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        window.contentView = content
        rebuild()
    }

    @objc func openLocalModels() {
        guard let window, window.attachedSheet == nil else { return }
        window.beginSheet(localModels.window!)
        localModels.refresh()
    }

    required init?(coder: NSCoder) { nil }

    func windowWillClose(_ notification: Notification) { onClose?() }

    func update(selectedCharacterID: String, unlockedCharacterIDs: Set<String>, currentLanguage: AppLanguage, sizeScale: Double) {
        self.selectedCharacterID = selectedCharacterID
        self.unlockedCharacterIDs = unlockedCharacterIDs
        self.currentLanguage = currentLanguage
        self.sizeScale = sizeScale
        rebuild()
    }

    private func rebuild() {
        content.subviews.forEach { $0.removeFromSuperview() }
        let title = NSTextField(labelWithString: L10n.text("chooseCharacter"))
        title.font = .systemFont(ofSize: 22, weight: .bold)
        title.frame = NSRect(x: 24, y: 342, width: 300, height: 28)
        content.addSubview(title)
        let modelsButton = NSButton(title: "Local Model…", target: self, action: #selector(openLocalModels))
        modelsButton.frame = NSRect(x: 780, y: 337, width: 152, height: 30)
        content.addSubview(modelsButton)

        let note = NSTextField(labelWithString: L10n.text("languageNote"))
        note.font = .systemFont(ofSize: 11)
        note.textColor = .secondaryLabelColor
        note.frame = NSRect(x: 24, y: 322, width: 680, height: 18)
        content.addSubview(note)

        let languageLabel = NSTextField(labelWithString: L10n.text("language"))
        languageLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        languageLabel.frame = NSRect(x: 24, y: 291, width: 90, height: 22)
        content.addSubview(languageLabel)

        let languagePopup = NSPopUpButton(frame: NSRect(x: 112, y: 286, width: 180, height: 28), pullsDown: false)
        for language in AppLanguage.allCases {
            languagePopup.addItem(withTitle: language.nativeName)
            languagePopup.lastItem?.representedObject = language.rawValue
        }
        languagePopup.selectItem(withTitle: currentLanguage.nativeName)
        languagePopup.target = self
        languagePopup.action = #selector(languageChanged(_:))
        content.addSubview(languagePopup)

        let sizeLabel = NSTextField(labelWithString: L10n.text("characterSize"))
        sizeLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        sizeLabel.frame = NSRect(x: 320, y: 291, width: 110, height: 22)
        content.addSubview(sizeLabel)

        let slider = NSSlider(value: sizeScale, minValue: 0.1, maxValue: 1.0, target: self, action: #selector(sizeChanged(_:)))
        slider.frame = NSRect(x: 425, y: 286, width: 205, height: 28)
        slider.numberOfTickMarks = 10
        slider.allowsTickMarkValuesOnly = false
        slider.isContinuous = true
        content.addSubview(slider)

        let value = NSTextField(labelWithString: String(format: "%.1f×", sizeScale))
        value.alignment = .right
        value.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        value.frame = NSRect(x: 638, y: 291, width: 62, height: 20)
        content.addSubview(value)
        sizeValueLabel = value

        for (index, character) in CharacterDefinition.all.enumerated() {
            let card = CharacterCardView(character: character, selected: character.id == selectedCharacterID, unlocked: unlockedCharacterIDs.contains(character.id))
            card.frame.origin = NSPoint(x: 25 + index * 230, y: 28)
            card.onSelect = { [weak self] in
                self?.onCharacterSelected?(character.id)
            }
            card.onUnlock = { [weak self] in
                self?.onRewardRequested?(character.id)
            }
            content.addSubview(card)
        }
    }

    @objc private func languageChanged(_ sender: NSPopUpButton) {
        guard let raw = sender.selectedItem?.representedObject as? String, let language = AppLanguage(rawValue: raw) else { return }
        onLanguageSelected?(language)
    }

    @objc private func sizeChanged(_ sender: NSSlider) {
        let rounded = (sender.doubleValue * 10).rounded() / 10
        sizeScale = min(1, max(0.1, rounded))
        sizeValueLabel?.stringValue = String(format: "%.1f×", sizeScale)
        onSizeChanged?(sizeScale)
    }
}
