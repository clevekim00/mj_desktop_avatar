import AppKit

enum ConversationMotion: String {
    case listening, thinking, speaking, happy, curious, neutral, error

    func apply(in context: CGContext, bounds: CGRect, characterID: String, facingRight: Bool) {
        let time = ProcessInfo.processInfo.systemUptime
        if characterID != CharacterDefinition.girl.id {
            let tori = characterID == CharacterDefinition.boy.id
            let mimi = characterID == CharacterDefinition.cat.id
            let direction = facingRight ? 1.0 : -1.0
            let pose: (tilt: Double, lift: Double, stretch: Double)
            switch self {
            case .listening: pose = (mimi ? -0.015 : 0.025, 0, 1)
            case .thinking:
                pose = (tori ? 0.07 + sin(time * 3) * 0.025 : mimi ? -0.035 : -0.085,
                        0, mimi ? 0.97 : 1)
            case .speaking:
                let pulse = abs(sin(time * (mimi ? 12 : 8)))
                pose = (tori ? sin(time * 9) * 0.045 : 0, 0, 1 + pulse * (mimi ? 0.018 : 0.035))
            case .happy:
                pose = (tori ? 0 : sin(time * (mimi ? 5 : 12)) * 0.04,
                        tori ? abs(sin(time * 6)) * 0.055 : 0, 1)
            case .curious:
                pose = tori ? (0.075 + sin(time * 4) * 0.02, 0, 1)
                    : mimi ? (-0.045, 0, 0.96 + sin(time * 4) * 0.018)
                    : (-0.11 + sin(time * 5) * 0.025, 0, 1)
            case .neutral: pose = (sin(time * 6) * 0.025, 0, 1)
            case .error: pose = (-0.04, 0, 0.98)
            }
            context.translateBy(x: bounds.midX, y: bounds.minY + bounds.height * pose.lift)
            context.rotate(by: pose.tilt * direction)
            context.scaleBy(x: 1, y: pose.stretch)
            context.translateBy(x: -bounds.midX, y: -bounds.minY)
            return
        }
        let angle: Double
        let lift: Double
        switch self {
        case .listening: (angle, lift) = (0.025, 0)
        case .thinking: (angle, lift) = (0.065 + sin(time * 2) * 0.025, 0)
        case .speaking: (angle, lift) = (sin(time * 11) * 0.035, abs(sin(time * 11)) * 0.015)
        case .happy: (angle, lift) = (sin(time * 9) * 0.04, abs(sin(time * 7)) * 0.035)
        case .curious: (angle, lift) = (0.09, 0)
        case .neutral: (angle, lift) = (sin(time * 6) * 0.025, 0)
        case .error: (angle, lift) = (-0.05, 0)
        }
        context.translateBy(x: bounds.midX, y: bounds.maxY + bounds.height * lift)
        context.rotate(by: angle)
        context.translateBy(x: -bounds.midX, y: -bounds.maxY)
    }
}

final class ConversationPanel: NSWindowController, NSWindowDelegate {
    private weak var avatar: AvatarView?
    private let character: CharacterDefinition
    private let input = NSTextField()
    private let transcript = NSTextView()
    private let status = NSTextField(labelWithString: "")
    private var task: Task<Void, Never>?
    private var activeRequestID: UUID?
    private var history: [[String: String]] = []
    private var displayed = ""
    private let smoke = ProcessInfo.processInfo.environment["AVATAR_CHAT_SMOKE_PROMPT"] != nil
    var onFirstReplyChunk: (() -> Void)?

    init(avatar: AvatarView, character: CharacterDefinition) {
        self.avatar = avatar
        self.character = character
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 350, height: 270),
                            styleMask: [.titled, .closable, .utilityWindow], backing: .buffered, defer: false)
        super.init(window: panel)
        panel.title = character.displayName
        panel.delegate = self
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        let scroll = NSScrollView()
        scroll.documentView = transcript
        scroll.hasVerticalScroller = true
        transcript.isEditable = false
        transcript.isRichText = false
        transcript.font = .systemFont(ofSize: 13)
        transcript.isVerticallyResizable = true
        transcript.autoresizingMask = [.width]
        transcript.textContainer?.widthTracksTextView = true
        input.target = self
        input.action = #selector(send)
        let sendButton = NSButton(title: "↵", target: self, action: #selector(send))
        sendButton.setAccessibilityLabel("Send")
        let stop = NSButton(title: "■", target: self, action: #selector(cancel))
        stop.setAccessibilityLabel("Stop")
        let row = NSStackView(views: [input, sendButton, stop])
        let stack = NSStackView(views: [scroll, status, row])
        stack.orientation = .vertical
        stack.alignment = .width
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 12, right: 12)
        stack.frame = panel.contentView!.bounds
        stack.autoresizingMask = [.width, .height]
        panel.contentView = stack
    }

    required init?(coder: NSCoder) { nil }

    func present(beside anchor: NSWindow) {
        guard let window else { return }
        if displayed.isEmpty, let greeting = character.conversationCard?.openingLine(language: L10n.language.rawValue) {
            displayed = "\(character.displayName): \(greeting)"
            transcript.string = displayed
            history = [["role": "assistant", "content": greeting]]
            if smoke { print("AVATAR_CHAT_GREETING=\(greeting)"); fflush(stdout) }
        }
        if let screen = anchor.screen ?? NSScreen.main {
            let area = screen.visibleFrame
            let size = window.frame.size
            let right = anchor.frame.maxX + 8
            let x = right + size.width <= area.maxX ? right : anchor.frame.minX - size.width - 8
            window.setFrameOrigin(NSPoint(x: max(area.minX, x), y: max(area.minY, min(area.maxY, anchor.frame.maxY) - size.height)))
        }
        if task == nil { setMotion(.listening, "") }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(input)
    }

    func windowWillClose(_ notification: Notification) {
        invalidateRequest()
        transcript.string = displayed
        avatar?.conversationMotion = nil
        avatar?.conversationClip = nil
    }

    private func invalidateRequest() {
        activeRequestID = nil
        task?.cancel()
        task = nil
    }

    private func ownsRequest(_ id: UUID) -> Bool {
        activeRequestID == id && avatar?.characterID == character.id
    }

    @objc private func send() {
        let value = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        input.stringValue = ""
        submit(value)
    }

    @objc private func cancel() {
        invalidateRequest()
        transcript.string = displayed
        setMotion(.listening, "")
    }

    func submit(_ prompt: String) {
        cancel()
        let requestID = UUID()
        activeRequestID = requestID
        let prefix = displayed + "\n\n› \(prompt)\n\(character.displayName): "
        transcript.string = prefix
        setMotion(.thinking, "…")
        task = Task { [weak self] in
            guard let self, ownsRequest(requestID) else { return }
            do {
                let language = L10n.language.rawValue
                let card = character.conversationCard
                let persona = card?.persona ?? "a cheerful desktop companion"
                let style = card?.speakingStyle ?? "Use short, friendly sentences."
                let system = "You are \(character.displayName), \(persona). Speaking style: \(style) Answer briefly in the app language (\(language)). Start with one line containing exactly happy, curious, or neutral, then give your reply on the next line."
                let user = ["role": "user", "content": prompt]
                var started = false
                let answer = try await stream(messages: [["role": "system", "content": system]] + history + [user]) { reply in
                    guard self.ownsRequest(requestID) else { return }
                    if !started {
                        started = true
                        self.setMotion(.speaking, "…")
                    }
                    self.transcript.string = prefix + reply
                    self.transcript.scrollToEndOfDocument(nil)
                    if let callback = self.onFirstReplyChunk {
                        self.onFirstReplyChunk = nil
                        callback()
                    }
                }
                try Task.checkCancellation()
                guard ownsRequest(requestID) else { return }
                displayed = prefix + answer.text
                history = Array((history + [user, ["role": "assistant", "content": answer.text]]).suffix(24))
                setMotion(answer.motion, "")
                if smoke, let avatar, let folder = ProcessInfo.processInfo.environment["AVATAR_CAPTURE_DIR"] {
                    for frame in 0..<12 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + (Double(frame) + 0.25) / 9) {
                            guard self.ownsRequest(requestID) else { return }
                            guard let bitmap = avatar.bitmapImageRepForCachingDisplay(in: avatar.bounds) else { return }
                            avatar.cacheDisplay(in: avatar.bounds, to: bitmap)
                            let url = URL(fileURLWithPath: folder).appendingPathComponent("\(self.character.id)-\(answer.motion.rawValue)-\(frame).png")
                            try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
                        }
                    }
                }
                if smoke { print("AVATAR_CHAT_REPLY=\(answer.text)"); fflush(stdout) }
                try await Task.sleep(for: .seconds(1.4))
                guard ownsRequest(requestID) else { return }
                setMotion(.listening, "")
                activeRequestID = nil
                task = nil
            } catch {
                guard !Task.isCancelled, ownsRequest(requestID) else { return }
                displayed = transcript.string + "\n🌷"
                transcript.string = displayed
                setMotion(.error, error.localizedDescription)
                activeRequestID = nil
                task = nil
            }
        }
    }

    private func setMotion(_ motion: ConversationMotion, _ label: String) {
        avatar?.conversationClip = character.conversationCard?.reactions[motion.rawValue]
        if smoke, let clip = avatar?.conversationClip { print("AVATAR_CHAT_CLIP=\(clip)") }
        avatar?.conversationMotion = motion
        status.stringValue = label
        if smoke { print("AVATAR_CHAT_STATE=\(motion.rawValue) character=\(character.id) \(label)"); fflush(stdout) }
    }

    private func stream(messages: [[String: String]], update: (String) -> Void) async throws -> (text: String, motion: ConversationMotion) {
        let hub = try LocalModelHub()
        let models = try await hub.models()
        let selected = LocalModelHub.preferredModel
        guard let model = selected ?? models.first else { throw ChatFailure("No local chat model is installed.") }
        guard models.contains(model) else { throw ChatFailure("The selected model is unavailable. Choose another in Local Model settings.") }
        let session = hub.makeSession()
        defer { session.invalidateAndCancel() }
        let chat = try hub.chat(model: model, messages: messages, streaming: true)
        let (bytes, reply) = try await session.bytes(for: chat)
        try LocalModelHub.check(reply)
        return try await parseReply(bytes, messages: messages, update: update)
    }

    private func parseReply(_ bytes: URLSession.AsyncBytes, messages: [[String: String]], update: (String) -> Void) async throws -> (text: String, motion: ConversationMotion) {
        var result = ""
        var preamble: String? = ""
        var motion: ConversationMotion?
        for try await line in bytes.lines where line.hasPrefix("data:") {
            try Task.checkCancellation()
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" {
                if let pending = preamble { result += pending; update(result) }
                guard !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw ChatFailure("The local model returned an empty reply.")
                }
                let resolved = motion ?? Self.inferredMotion(from: result, prompt: messages.last?["content"] ?? "")
                if smoke { print("AVATAR_CHAT_EMOTION_SOURCE=\(motion == nil ? "inferred" : "tag")"); fflush(stdout) }
                return (result, resolved)
            }
            let chunk = try JSONDecoder().decode(ChatChunk.self, from: Data(payload.utf8))
            if let error = chunk.error { throw ChatFailure(error.message) }
            guard let content = chunk.choices?.first?.delta.content, !content.isEmpty else { continue }
            if let pending = preamble {
                let combined = pending + content
                let parts = combined.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                let tag = parts[0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let tags: [String: ConversationMotion] = ["happy": .happy, "curious": .curious, "neutral": .neutral]
                if parts.count == 2, let reaction = tags[tag] {
                    motion = reaction
                    result += parts[1]
                    preamble = nil
                } else if tags.keys.contains(where: { $0.hasPrefix(tag) }), parts.count == 1, combined.utf8.count <= 32 {
                    preamble = combined
                } else {
                    result += combined
                    preamble = nil
                }
            } else {
                result += content
            }
            if !result.isEmpty { update(result) }
        }
        throw ChatFailure("The local model stream ended early.")
    }

    static func inferredMotion(from reply: String, prompt: String) -> ConversationMotion {
        let joy = #/(?i)\b(happy|glad|excited|delighted|hooray|yay|wonderful|congratulations|joyeux|feliĉa)\b|기뻐|기쁘|신나|좋아|축하|행복|嬉し|やった|开心|高兴|[😊😄🎉]/#
        let curiosity = #/(?i)\b(curious|wonder|scivola)\b|궁금|어떨까|뭘까|무엇일까|気になる|なんだろう|好奇|[?？🤔]/#
        if reply.contains(joy) { return .happy }
        if reply.contains(curiosity) { return .curious }
        if prompt.contains(joy) { return .happy }
        if prompt.contains(curiosity) { return .curious }
        return .neutral
    }

}

struct LocalModelHub {
    static let modelKey = "avatarLocalChatModel"
    static var preferredModel: String? {
        UserDefaults.standard.string(forKey: modelKey) ?? ProcessInfo.processInfo.environment["AVATAR_CHAT_MODEL"]
    }
    private let base: URL
    private let token: String

    init() throws {
        let env = ProcessInfo.processInfo.environment
        guard let token = env["MJ_HUB_TOKEN"], !token.isEmpty else {
            throw ChatFailure("Set MJ_HUB_TOKEN to the local hub token.")
        }
        self.token = token
        let port = env["MJ_HUB_PORT"].flatMap(UInt16.init) ?? 3210
        base = URL(string: "http://127.0.0.1:\(port)")!
    }

    func makeSession() -> URLSession {
        URLSession(configuration: .ephemeral, delegate: LocalChatSessionDelegate(), delegateQueue: nil)
    }

    private func request(_ path: String, timeout: TimeInterval = 60) -> URLRequest {
        var request = URLRequest(url: base.appendingPathComponent(path), timeoutInterval: timeout)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    func models() async throws -> [String] {
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let (data, response) = try await session.data(for: request("v1/models", timeout: 5))
        try Self.check(response)
        return try JSONDecoder().decode(ModelList.self, from: data).data.map(\.id)
            .filter { !$0.lowercased().contains("cloud") && !$0.lowercased().contains("embed") }
    }

    func chat(model: String, messages: [[String: String]], streaming: Bool) throws -> URLRequest {
        var chat = request("v1/chat/completions")
        chat.httpMethod = "POST"
        chat.setValue("application/json", forHTTPHeaderField: "Content-Type")
        chat.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model, "messages": messages, "stream": streaming, "max_tokens": 160,
            "metadata": ["purpose": "desktop_avatar_conversation", "policy_profile": "local_only", "timeout_ms": 60_000]
        ])
        return chat
    }

    func test(model: String, prompt: String) async throws -> String {
        struct Reply: Decodable {
            struct Choice: Decodable { let message: Message }
            struct Message: Decodable { let content: String }
            let choices: [Choice]
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let (data, response) = try await session.data(for: chat(
            model: model, messages: [["role": "user", "content": prompt]], streaming: false))
        try Self.check(response)
        guard let result = try JSONDecoder().decode(Reply.self, from: data).choices.first?.message.content,
              !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ChatFailure("The local model returned an empty reply.")
        }
        return result
    }

    static func check(_ response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
            throw ChatFailure("Local hub HTTP error (\((response as? HTTPURLResponse)?.statusCode ?? 0)).")
        }
    }
}

private struct ModelList: Decodable {
    struct Model: Decodable { let id: String }
    let data: [Model]
}

private struct ChatChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable { let content: String? }
        let delta: Delta
    }
    struct Failure: Decodable { let message: String }
    let choices: [Choice]?
    let error: Failure?
}

private struct ChatFailure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

private final class LocalChatSessionDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
