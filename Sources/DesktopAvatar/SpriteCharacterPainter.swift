import AppKit
import CoreImage
import ImageIO

enum SpriteCharacterPainter {
    private static let reactionFrames = [
        "cat01-curious": loadReactionFrames("cat01-curious"),
        "boy01-happy": loadReactionFrames("boy01-happy"),
        "dog01-happy": loadReactionFrames("dog01-happy")
    ]

    private static func loadReactionFrames(_ name: String) -> [CGImage] {
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Resources"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil),
              sheet.width % 4 == 0, sheet.height % 2 == 0 else { return [] }
        let width = sheet.width / 4
        let height = sheet.height / 2
        return (0..<8).compactMap { index in
            sheet.cropping(to: CGRect(x: index % 4 * width, y: index / 4 * height, width: width, height: height))
        }
    }

    static func drawReaction(characterID: String, motion: ConversationMotion, in context: CGContext, bounds: CGRect, facingRight: Bool, elapsed: TimeInterval) -> Bool {
        guard let frames = reactionFrames["\(characterID)-\(motion.rawValue)"], frames.count == 8 else { return false }
        let sequence = characterID == "dog01" ? [0, 1, 2, 3, 4, 5, 6, 7, 0, 1, 2, 3] : [0, 1, 2, 3, 4, 4, 4, 5, 6, 7]
        let index = sequence[min(Int(max(0, elapsed) * 9), sequence.count - 1)]
        let frame = frames[index]
        let scale = min(bounds.width * 0.96 / CGFloat(frame.width), bounds.height * 0.94 / CGFloat(frame.height))
        let width = CGFloat(frame.width) * scale
        let height = CGFloat(frame.height) * scale
        context.saveGState()
        defer { context.restoreGState() }
        if !facingRight {
            context.translateBy(x: bounds.midX * 2, y: 0)
            context.scaleBy(x: -1, y: 1)
        }
        context.interpolationQuality = .high
        context.draw(frame, in: CGRect(x: bounds.midX - width / 2, y: bounds.minY + bounds.height * 0.025, width: width, height: height))
        return true
    }
    private static var sheets: [String: CGImage] = [:]
    private static var cleanedFrames: [String: CGImage] = [:]
    private static var frameContentBounds: [String: CGRect] = [:]
    private static var animationViewports: [String: CGRect] = [:]
    private static var animationBaselines: [String: CGFloat] = [:]
    private static var normalizedFrames: [String: CGImage] = [:]
    private static var animationCanvasSizes: [String: CGSize] = [:]
    private static let context = CIContext(options: [.cacheIntermediates: true])
    private static let whiteKeyCube: Data = {
        let dimension = 32
        var values: [Float] = []
        values.reserveCapacity(dimension * dimension * dimension * 4)
        for blue in 0..<dimension {
            for green in 0..<dimension {
                for red in 0..<dimension {
                    let r = Float(red) / Float(dimension - 1)
                    let g = Float(green) / Float(dimension - 1)
                    let b = Float(blue) / Float(dimension - 1)
                    let distanceFromWhite = max(1 - r, max(1 - g, 1 - b))
                    let alpha = min(1, max(0, (distanceFromWhite - 0.08) / 0.10))
                    values.append(r)
                    values.append(g)
                    values.append(b)
                    values.append(alpha)
                }
            }
        }
        return values.withUnsafeBytes { Data($0) }
    }()

    static func draw(characterID: String, in cg: CGContext, bounds: CGRect, snapshot: AvatarSnapshot, facingRight: Bool, animateSwing: Bool = true, holdPose: Bool = false) -> Bool {
        guard let character = CharacterCatalog.shared.character(id: characterID),
              let sheet = sheet(for: character) else { return false }
        let index = (holdPose ? animation(character: character, action: snapshot.action)?.frames.first : nil)
            ?? frameIndex(character: character, snapshot: snapshot)
        let column = index % character.gridColumns
        let row = index / character.gridColumns
        let cellWidth = sheet.width / character.gridColumns
        let cellHeight = sheet.height / character.gridRows
        let cropRect = CGRect(x: column * cellWidth, y: row * cellHeight, width: cellWidth, height: cellHeight)
        guard let cropped = sheet.cropping(to: cropRect) else { return false }
        let cacheKey = "\(characterID)-\(index)"
        let cleaned = cleanedFrame(cropped, cacheKey: cacheKey)
        let frame: CGImage
        if let name = animationKey(character: character, action: snapshot.action),
           let definition = character.animations[name],
           let normalized = normalizedFrame(
                character: character,
                animationName: name,
                definition: definition,
                frameIndex: index,
                cleaned: cleaned,
                sheet: sheet
           ) {
            frame = normalized
        } else {
            frame = cleaned
        }

        let aspect = CGFloat(frame.width) / CGFloat(frame.height)
        let renderScale = CGFloat(min(1, max(0.1, character.renderScale)))
        let padding = snapshot.action == .running || snapshot.action == .walking
            ? character.runningBottomPadding
            : character.bottomPadding
        let minimumY = bounds.minY + bounds.height * CGFloat(max(0, padding))
        let availableWidth = bounds.width * 0.98 * renderScale
        // Floor padding controls position only. Including it in the available
        // height made a larger padding shrink the whole character.
        let availableHeight = bounds.height * 0.94 * renderScale
        let targetWidth: CGFloat
        let targetHeight: CGFloat
        if aspect > availableWidth / availableHeight {
            targetWidth = availableWidth
            targetHeight = targetWidth / aspect
        } else {
            targetHeight = availableHeight
            targetWidth = targetHeight * aspect
        }
        var target = CGRect(
            x: bounds.midX - targetWidth / 2,
            y: minimumY,
            width: targetWidth,
            height: targetHeight
        )
        // Baseline normalization may move a frame down, but no opaque sprite is
        // allowed to cross the character's configured floor clearance.
        target.origin.y = max(minimumY, target.origin.y)

        cg.saveGState()
        if animateSwing, characterID == CharacterDefinition.girl.id, snapshot.action != .running {
            let angle = CGFloat(sin(ProcessInfo.processInfo.systemUptime * 1.65)) * 0.12
            let pivot = CGPoint(x: target.midX, y: target.maxY)
            cg.translateBy(x: pivot.x, y: pivot.y)
            cg.rotate(by: angle)
            cg.translateBy(x: -pivot.x, y: -pivot.y)
        }
        if !facingRight {
            cg.translateBy(x: bounds.midX * 2, y: 0)
            cg.scaleBy(x: -1, y: 1)
        }
        cg.interpolationQuality = .high
        cg.draw(frame, in: target)
        cg.restoreGState()
        return true
    }

    private static func normalizedFrame(
        character: CharacterDefinition,
        animationName: String,
        definition: SpriteAnimationDefinition,
        frameIndex: Int,
        cleaned: CGImage,
        sheet: CGImage
    ) -> CGImage? {
        let animationKey = "\(character.id)-\(animationName)"
        let normalizedKey = "\(animationKey)-\(frameIndex)"
        if let cached = normalizedFrames[normalizedKey] { return cached }

        let cellWidth = sheet.width / character.gridColumns
        let cellHeight = sheet.height / character.gridRows
        let bottomInset = CGFloat(max(0, definition.bottomInsetPixels ?? 8))
        let topInset: CGFloat = 8
        let canvasSize: CGSize
        if let cached = animationCanvasSizes[animationKey] {
            canvasSize = cached
        } else {
            var maxWidth: CGFloat = 1
            var maxHeight: CGFloat = 1
            for index in Set(definition.frames) {
                let column = index % character.gridColumns
                let row = index / character.gridColumns
                let rect = CGRect(x: column * cellWidth, y: row * cellHeight, width: cellWidth, height: cellHeight)
                guard let cropped = sheet.cropping(to: rect) else { continue }
                let key = "\(character.id)-\(index)"
                _ = cleanedFrame(cropped, cacheKey: key)
                if let content = frameContentBounds[key] {
                    maxWidth = max(maxWidth, content.width)
                    maxHeight = max(maxHeight, content.height)
                }
            }
            canvasSize = CGSize(
                width: ceil(maxWidth) + 16,
                height: ceil(maxHeight) + bottomInset + topInset
            )
            animationCanvasSizes[animationKey] = canvasSize
        }

        guard let content = frameContentBounds["\(character.id)-\(frameIndex)"],
              let characterOnly = cleaned.cropping(to: content.integral) else { return nil }
        let width = Int(canvasSize.width)
        let height = Int(canvasSize.height)
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.clear(CGRect(x: 0, y: 0, width: width, height: height))
        let x = (CGFloat(width) - CGFloat(characterOnly.width)) / 2
        context.draw(
            characterOnly,
            in: CGRect(
                x: x,
                y: bottomInset,
                width: CGFloat(characterOnly.width),
                height: CGFloat(characterOnly.height)
            )
        )
        guard let output = context.makeImage() else { return nil }
        normalizedFrames[normalizedKey] = output
        return output
    }

    private static func cleanedFrame(_ image: CGImage, cacheKey: String) -> CGImage {
        if let cached = cleanedFrames[cacheKey] { return cached }
        let width = image.width
        let height = image.height
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
        let result: CGImage? = pixels.withUnsafeMutableBytes { rawBuffer in
            guard let base = rawBuffer.baseAddress,
                  let context = CGContext(
                    data: base,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: bytesPerRow,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else { return nil }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

            let bytes = rawBuffer.bindMemory(to: UInt8.self)
            var visited = [UInt8](repeating: 0, count: width * height)
            var largest: [Int] = []
            let neighbors = [(-1, 0), (1, 0), (0, -1), (0, 1)]

            for y in 0..<height {
                for x in 0..<width {
                    let start = y * width + x
                    guard visited[start] == 0, bytes[start * 4 + 3] > 32 else { continue }
                    visited[start] = 1
                    var queue = [start]
                    var cursor = 0
                    while cursor < queue.count {
                        let current = queue[cursor]
                        cursor += 1
                        let cx = current % width
                        let cy = current / width
                        for (dx, dy) in neighbors {
                            let nx = cx + dx
                            let ny = cy + dy
                            guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                            let next = ny * width + nx
                            if visited[next] == 0, bytes[next * 4 + 3] > 32 {
                                visited[next] = 1
                                queue.append(next)
                            }
                        }
                    }
                    if queue.count > largest.count { largest = queue }
                }
            }

            guard !largest.isEmpty else { return image }
            var minX = width
            var minY = height
            var maxX = 0
            var maxY = 0
            for pixel in largest {
                let x = pixel % width
                let y = pixel / width
                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
            }
            frameContentBounds[cacheKey] = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
            var keep = [UInt8](repeating: 0, count: width * height)
            largest.forEach { keep[$0] = 1 }
            for pixel in 0..<(width * height) where keep[pixel] == 0 {
                bytes[pixel * 4] = 0
                bytes[pixel * 4 + 1] = 0
                bytes[pixel * 4 + 2] = 0
                bytes[pixel * 4 + 3] = 0
            }
            return context.makeImage()
        }
        let output = result ?? image
        cleanedFrames[cacheKey] = output
        return output
    }

    private static func frameIndex(character: CharacterDefinition, snapshot: AvatarSnapshot) -> Int {
        if let animation = animation(character: character, action: snapshot.action), !animation.frames.isEmpty {
            let elapsed = ProcessInfo.processInfo.systemUptime
            let offset = Int(elapsed * animation.fps) % animation.frames.count
            return animation.frames[offset]
        }
        return switch snapshot.emotion {
        case .idle: 0
        case .bored: 1
        case .curious: 2
        case .amused: 3
        case .happy: 4
        case .sleepy: 5
        case .surprised: 6
        case .upset: 7
        }
    }

    private static func animation(character: CharacterDefinition, action: AvatarAction) -> SpriteAnimationDefinition? {
        guard let key = animationKey(character: character, action: action) else { return nil }
        return character.animations[key]
    }

    private static func animationKey(character: CharacterDefinition, action: AvatarAction) -> String? {
        let key: String
        switch character.id {
        case CharacterDefinition.girl.id:
            key = action == .running ? "running" : "swing"
        case CharacterDefinition.boy.id:
            if action == .running || action == .walking {
                key = "running"
            } else if action == .lyingLegKick {
                key = "lyingLegKick"
            } else {
                key = "idle"
            }
        case CharacterDefinition.cat.id, CharacterDefinition.dog.id:
            key = action == .running || action == .walking ? "running" : "idle"
        default:
            key = action.rawValue
        }
        return character.animations[key] == nil ? nil : key
    }

    private static func stableViewport(
        character: CharacterDefinition,
        animationName: String,
        definition: SpriteAnimationDefinition,
        sheet: CGImage
    ) -> CGRect? {
        let viewportKey = "\(character.id)-\(animationName)"
        if let cached = animationViewports[viewportKey] { return cached }
        let cellWidth = sheet.width / character.gridColumns
        let cellHeight = sheet.height / character.gridRows
        var union: CGRect?
        var baselines: [CGFloat] = []

        for index in definition.frames {
            let column = index % character.gridColumns
            let row = index / character.gridColumns
            let cropRect = CGRect(x: column * cellWidth, y: row * cellHeight, width: cellWidth, height: cellHeight)
            guard let cropped = sheet.cropping(to: cropRect) else { continue }
            let cacheKey = "\(character.id)-\(index)"
            _ = cleanedFrame(cropped, cacheKey: cacheKey)
            guard let content = frameContentBounds[cacheKey] else { continue }
            union = union.map { $0.union(content) } ?? content
            baselines.append(content.minY)
        }

        guard var viewport = union else { return nil }
        viewport = viewport.insetBy(dx: -4, dy: -4)
        viewport = viewport.intersection(CGRect(x: 0, y: 0, width: cellWidth, height: cellHeight)).integral
        guard !viewport.isNull, viewport.width > 0, viewport.height > 0 else { return nil }
        animationViewports[viewportKey] = viewport
        let sortedBaselines = baselines.sorted()
        if !sortedBaselines.isEmpty {
            animationBaselines[viewportKey] = sortedBaselines[sortedBaselines.count / 2]
        }
        return viewport
    }

    private static func sheet(for character: CharacterDefinition) -> CGImage? {
        if let cached = sheets[character.id] { return cached }
        let resource = character.spriteSheet as NSString
        guard let url = Bundle.module.url(
            forResource: resource.deletingPathExtension,
            withExtension: resource.pathExtension,
            subdirectory: "Resources"
        ) else { return nil }

        if character.backgroundMode == "transparent",
           let source = CGImageSourceCreateWithURL(url as CFURL, nil),
           let image = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            sheets[character.id] = image
            return image
        }

        guard let input = CIImage(contentsOf: url),
              let filter = CIFilter(name: "CIColorCube") else { return nil }

        // Generated sheets have a pure white background. Convert near-white pixels
        // to alpha while retaining the colored character pixels.
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(32, forKey: "inputCubeDimension")
        filter.setValue(whiteKeyCube, forKey: "inputCubeData")
        guard let output = filter.outputImage,
              let image = context.createCGImage(output, from: output.extent) else { return nil }
        sheets[character.id] = image
        return image
    }
}
