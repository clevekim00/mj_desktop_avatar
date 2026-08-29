import AppKit

final class AvatarView: NSView {
    let engine: EmotionEngine
    var onDragWindow: ((NSPoint) -> Void)?
    var onDragEnded: (() -> Void)?
    var onAutonomousMove: ((CGFloat) -> Void)?
    var onMessageChanged: ((String?) -> Void)?
    var facingRight = true
    var characterID = CharacterDefinition.girl.id {
        didSet { needsDisplay = true }
    }
    private var timer: Timer?
    private var trackingAreaRef: NSTrackingArea?
    private var dragOrigin: NSPoint?
    private var lastPresentedMessage: String?

    init(engine: EmotionEngine) {
        self.engine = engine
        super.init(frame: NSRect(x: 0, y: 0, width: 110, height: 145))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        startAnimating()
    }

    required init?(coder: NSCoder) { nil }

    deinit { timer?.invalidate() }

    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef { removeTrackingArea(trackingAreaRef) }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
            owner: self
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        engine.handle(.pointerEntered)
    }

    override func mouseExited(with event: NSEvent) {
        engine.handle(.pointerExited)
    }

    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        engine.updatePointer(
            normalizedX: Double((p.x / bounds.width - 0.5) * 2),
            normalizedY: Double((p.y / bounds.height - 0.6) * 2)
        )
    }

    override func mouseDown(with event: NSEvent) {
        dragOrigin = NSEvent.mouseLocation
        engine.handle(event.clickCount >= 2 ? .doubleClicked : .clicked)
    }

    override func mouseDragged(with event: NSEvent) {
        if !engine.snapshot.isDragging { engine.handle(.dragStarted) }
        let current = NSEvent.mouseLocation
        if let dragOrigin {
            onDragWindow?(NSPoint(x: current.x - dragOrigin.x, y: current.y - dragOrigin.y))
        }
        dragOrigin = current
    }

    override func mouseUp(with event: NSEvent) {
        if engine.snapshot.isDragging {
            engine.handle(.dragEnded)
            onDragEnded?()
        }
        dragOrigin = nil
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        if SpriteCharacterPainter.draw(characterID: characterID, in: context, bounds: bounds, snapshot: engine.snapshot, facingRight: facingRight) {
            return
        }
        if characterID == CharacterDefinition.cat.id {
            CatCharacterPainter.draw(in: context, bounds: bounds, snapshot: engine.snapshot, facingRight: facingRight)
        } else if characterID == CharacterDefinition.boy.id {
            BoyCharacterPainter.draw(in: context, bounds: bounds, snapshot: engine.snapshot, facingRight: facingRight)
        } else {
            SwingingGirlPainter.draw(in: context, bounds: bounds, snapshot: engine.snapshot)
        }
    }

    private func startAnimating() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.engine.handle(.tick(ProcessInfo.processInfo.systemUptime))
            if self.engine.snapshot.message != self.lastPresentedMessage {
                self.lastPresentedMessage = self.engine.snapshot.message
                self.onMessageChanged?(self.lastPresentedMessage)
            }
            if let character = CharacterCatalog.shared.character(id: self.characterID) {
                let speed: Double
                switch self.engine.snapshot.action {
                case .walking: speed = character.screenMovement.walkingSpeed
                case .running: speed = character.screenMovement.runningSpeed
                default: speed = 0
                }
                if speed > 0 { self.onAutonomousMove?(CGFloat(speed)) }
            }
            self.needsDisplay = true
        }
        RunLoop.main.add(timer!, forMode: .common)
    }
}
