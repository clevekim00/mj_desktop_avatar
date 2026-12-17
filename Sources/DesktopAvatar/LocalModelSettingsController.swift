import AppKit

final class LocalModelSettingsController: NSWindowController {
    private let status = NSTextField(labelWithString: "")
    private let models = NSPopUpButton()
    private let input = NSTextField()
    private let output = NSTextField(wrappingLabelWithString: "")
    private lazy var send = NSButton(title: "Send test", target: self, action: #selector(sendTest))
    private var task: Task<Void, Never>?
    private let smokePrompt = ProcessInfo.processInfo.environment["AVATAR_MODEL_SETTINGS_TEST"]

    init() {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 510, height: 265),
                            styleMask: [.titled], backing: .buffered, defer: false)
        super.init(window: panel)
        panel.title = "Local Model"
        let refresh = NSButton(title: "Check connection", target: self, action: #selector(refresh))
        let close = NSButton(title: "Done", target: self, action: #selector(dismiss))
        input.placeholderString = "Type a test message"
        input.target = self
        input.action = #selector(sendTest)
        models.target = self
        models.action = #selector(selectModel)
        models.setAccessibilityLabel("Installed chat models")
        input.setAccessibilityLabel("Test message")
        let rows: [(NSView, CGRect)] = [
            (status, CGRect(x: 20, y: 222, width: 320, height: 22)),
            (refresh, CGRect(x: 342, y: 218, width: 148, height: 30)),
            (models, CGRect(x: 20, y: 180, width: 470, height: 28)),
            (input, CGRect(x: 20, y: 140, width: 365, height: 26)),
            (send, CGRect(x: 390, y: 139, width: 100, height: 28)),
            (output, CGRect(x: 20, y: 50, width: 470, height: 78)),
            (close, CGRect(x: 390, y: 12, width: 100, height: 28))
        ]
        for (view, frame) in rows {
            view.frame = frame
            panel.contentView?.addSubview(view)
        }
    }

    required init?(coder: NSCoder) { nil }

    @objc func refresh() {
        task?.cancel()
        models.removeAllItems()
        models.isEnabled = true
        send.isEnabled = false
        output.stringValue = ""
        status.stringValue = "Checking local hub…"
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let installed = try await LocalModelHub().models()
                try Task.checkCancellation()
                models.addItems(withTitles: installed)
                if let preferred = LocalModelHub.preferredModel, installed.contains(preferred) {
                    models.selectItem(withTitle: preferred)
                }
                status.stringValue = installed.isEmpty ? "Connected · No available chat models" : "Connected · \(installed.count) installed models"
                send.isEnabled = !installed.isEmpty
                if let smokePrompt, !installed.isEmpty {
                    print("MODEL_SETTINGS_STATUS=\(status.stringValue) MODELS=\(installed)")
                    input.stringValue = smokePrompt
                    sendTest()
                }
            } catch {
                guard !Task.isCancelled else { return }
                status.stringValue = "Connection unavailable"
                output.stringValue = error.localizedDescription
                if smokePrompt != nil { print("MODEL_SETTINGS_ERROR=\(output.stringValue)"); fflush(stdout) }
            }
        }
    }

    @objc private func selectModel() {
        guard let model = models.titleOfSelectedItem else { return }
        UserDefaults.standard.set(model, forKey: LocalModelHub.modelKey)
        output.stringValue = ""
    }

    @objc private func sendTest() {
        let prompt = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard send.isEnabled, let model = models.titleOfSelectedItem, !prompt.isEmpty else { return }
        if smokePrompt == nil { selectModel() }
        task?.cancel()
        send.isEnabled = false
        models.isEnabled = false
        output.stringValue = "Waiting for \(model)…"
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let reply = try await LocalModelHub().test(model: model, prompt: prompt)
                try Task.checkCancellation()
                output.stringValue = reply
                if smokePrompt != nil { print("MODEL_SETTINGS_REPLY=\(model) \(reply)"); fflush(stdout) }
            } catch {
                guard !Task.isCancelled else { return }
                output.stringValue = error.localizedDescription
                if smokePrompt != nil { print("MODEL_SETTINGS_ERROR=\(output.stringValue)"); fflush(stdout) }
            }
            models.isEnabled = true
            send.isEnabled = true
        }
    }

    @objc private func dismiss() {
        task?.cancel()
        models.isEnabled = true
        if let window { window.sheetParent?.endSheet(window) }
    }
}
