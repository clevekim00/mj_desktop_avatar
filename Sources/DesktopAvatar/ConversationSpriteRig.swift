import AppKit

/// Moves regions of the existing sprite independently, in avatar-view coordinates.
enum ConversationSpriteRig {
    case curiousCat, happyDog, happyBoy

    init?(characterID: String, motion: ConversationMotion?) {
        switch (characterID, motion) {
        case ("cat01", .curious): self = .curiousCat
        case ("dog01", .happy): self = .happyDog
        case ("boy01", .happy): self = .happyBoy
        default: return nil
        }
    }

    func draw(in context: CGContext, bounds: CGRect, sprite: () -> Void) {
        // The guides use the default 110 × 145 point view, with top-left origin.
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: bounds.minX + x * bounds.width / 110,
                    y: bounds.maxY - y * bounds.height / 145)
        }
        func polygon(_ points: [(CGFloat, CGFloat)]) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: points.map { point($0.0, $0.1) })
            path.closeSubpath()
            return path
        }
        struct Joint {
            let region: CGPath
            let pivot: CGPoint
            let angle: CGFloat
            var lift: CGFloat = 0
        }
        let time = ProcessInfo.processInfo.systemUptime
        let joints: [Joint]
        switch self {
        case .curiousCat:
            let tilt = CGFloat(0.15 + 0.13 * sin(time * 6))
            let perk = CGFloat(0.09 + 0.07 * sin(time * 11))
            joints = [
                Joint(region: polygon([(5, 23), (104, 23), (104, 88), (72, 97), (47, 98), (17, 92), (5, 80)]),
                      pivot: point(52, 94), angle: tilt),
                Joint(region: polygon([(23, 32), (48, 35), (42, 54), (24, 64)]),
                      pivot: point(32, 56), angle: -perk, lift: 1.5),
                Joint(region: polygon([(65, 39), (99, 34), (99, 71), (77, 62)]),
                      pivot: point(77, 61), angle: perk, lift: 1.5)
            ]
        case .happyDog:
            joints = [Joint(region: polygon([(5, 92), (36, 92), (37, 110), (34, 128), (37, 137), (5, 138)]),
                            pivot: point(35, 127), angle: CGFloat(sin(time * 19)) * 0.32)]
        case .happyBoy:
            joints = [Joint(region: polygon([(61, 109), (68, 109), (76, 118), (72, 125), (63, 125), (58, 121)]),
                            pivot: point(62, 121), angle: CGFloat(0.80 + 0.40 * sin(time * 11)), lift: 2)]
        }

        // Preserve the source underneath the joints so rotation cannot open
        // transparent seams through the neck, shoulder or tail root.
        sprite()

        context.saveGState()
        for (index, joint) in joints.enumerated() {
            context.saveGState()
            context.translateBy(x: joint.pivot.x, y: joint.pivot.y + joint.lift * bounds.height / 145)
            context.rotate(by: joint.angle)
            context.translateBy(x: -joint.pivot.x, y: -joint.pivot.y)
            context.addPath(joint.region)
            context.clip()
            sprite()
            context.restoreGState()
            if index == 0 {
                context.translateBy(x: joint.pivot.x, y: joint.pivot.y)
                context.rotate(by: joint.angle)
                context.translateBy(x: -joint.pivot.x, y: -joint.pivot.y)
            }
        }
        context.restoreGState()
    }
}
