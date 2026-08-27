import AppKit

enum BoyCharacterPainter {
    static func draw(in ctx: CGContext, bounds: CGRect, snapshot s: AvatarSnapshot, facingRight: Bool) {
        ctx.saveGState()
        let scale = min(bounds.width / 280, bounds.height / 380)
        ctx.translateBy(x: bounds.midX, y: 14)
        ctx.scaleBy(x: scale * (facingRight ? 1 : -1), y: scale)

        let phase = CGFloat(s.actionPhase * .pi * 2)
        let jump = s.action == .jumping ? abs(sin(CGFloat(s.actionPhase) * .pi)) * 48 : 0
        ctx.translateBy(x: 0, y: jump)

        if s.action == .lyingLegKick {
            drawLying(ctx, s, phase)
        } else {
            drawUpright(ctx, s, phase)
        }
        ctx.restoreGState()
    }

    private static let skin = cg(0xFFD7C3)
    private static let outline = cg(0x302B38)
    private static let hair = cg(0x5A3A32)
    private static let cap = cg(0x59657E)
    private static let shirt = cg(0x75B5AE)
    private static let shorts = cg(0x3E526D)

    private static func drawUpright(_ ctx: CGContext, _ s: AvatarSnapshot, _ phase: CGFloat) {
        let sitting = s.action == .sitting
        let rising = s.action == .standingUp
        let crouch: CGFloat = sitting ? -48 : rising ? -36 * (1 - CGFloat(s.actionPhase)) : 0
        let stride: CGFloat
        switch s.action {
        case .walking: stride = sin(phase * 2) * 19
        case .running: stride = sin(phase * 3) * 30
        default: stride = 0
        }
        let lean: CGFloat = s.action == .running ? -0.13 : 0

        drawShadow(ctx, width: s.action == .jumping ? 75 : 100, alpha: s.action == .jumping ? 0.12 : 0.22)
        ctx.saveGState(); ctx.translateBy(x: 0, y: crouch); ctx.rotate(by: lean)

        if sitting {
            drawBentLeg(ctx, x: -19, angle: -0.75)
            drawBentLeg(ctx, x: 18, angle: 0.68)
        } else {
            drawLeg(ctx, x: -15, swing: stride)
            drawLeg(ctx, x: 15, swing: -stride)
        }

        drawTorso(ctx)
        let armSwing = stride * 0.65
        drawArm(ctx, shoulderX: -43, swing: -armSwing)
        drawArm(ctx, shoulderX: 43, swing: armSwing)
        drawHead(ctx, s)
        ctx.restoreGState()

        if s.action == .jumping { drawMotionLines(ctx) }
    }

    private static func drawLying(_ ctx: CGContext, _ s: AvatarSnapshot, _ phase: CGFloat) {
        drawShadow(ctx, width: 210, alpha: 0.20)
        ctx.saveGState(); ctx.translateBy(x: -5, y: 18)

        // Body and shorts lie across the desktop, inspired by the reference pose.
        rounded(ctx, CGRect(x: -55, y: 30, width: 125, height: 54), radius: 25, fill: shirt, stroke: outline)
        rounded(ctx, CGRect(x: 48, y: 35, width: 60, height: 45), radius: 17, fill: shorts, stroke: outline)

        let kick = sin(phase * 3) * 15
        drawRaisedLeg(ctx, hip: CGPoint(x: 86, y: 63), angle: 0.72 + kick * .pi / 180)
        drawRaisedLeg(ctx, hip: CGPoint(x: 99, y: 58), angle: 1.05 - kick * .pi / 180)

        // Supporting arm and cheek-on-hand pose.
        capsule(ctx, from: CGPoint(x: -36, y: 51), to: CGPoint(x: -80, y: 27), width: 18, fill: skin)
        ellipse(ctx, CGRect(x: -91, y: 18, width: 25, height: 21), skin, stroke: outline)
        capsule(ctx, from: CGPoint(x: -16, y: 50), to: CGPoint(x: 16, y: 25), width: 16, fill: skin)

        ctx.saveGState(); ctx.translateBy(x: -54, y: 77); ctx.rotate(by: -0.12)
        drawHead(ctx, s, centerY: 42)
        ctx.restoreGState()
        ctx.restoreGState()
    }

    private static func drawTorso(_ ctx: CGContext) {
        rounded(ctx, CGRect(x: -42, y: 74, width: 84, height: 88), radius: 28, fill: shirt, stroke: outline)
        path(ctx, [CGPoint(x: -18, y: 157), CGPoint(x: 0, y: 136), CGPoint(x: 18, y: 157), CGPoint(x: 11, y: 169), CGPoint(x: -11, y: 169)], cg(0xF4E9D2))
        ctx.setStrokeColor(cg(0x478F8B)); ctx.setLineWidth(2); ctx.move(to: CGPoint(x: -28, y: 93)); ctx.addQuadCurve(to: CGPoint(x: 28, y: 93), control: CGPoint(x: 0, y: 81)); ctx.strokePath()
    }

    private static func drawHead(_ ctx: CGContext, _ s: AvatarSnapshot, centerY: CGFloat = 215) {
        ellipse(ctx, CGRect(x: -49, y: centerY - 49, width: 98, height: 102), skin, stroke: outline)
        ellipse(ctx, CGRect(x: -57, y: centerY - 12, width: 15, height: 25), skin, stroke: outline)
        ellipse(ctx, CGRect(x: 42, y: centerY - 12, width: 15, height: 25), skin, stroke: outline)

        // Tousled short brown hair.
        path(ctx, [CGPoint(x: -47, y: centerY + 14), CGPoint(x: -39, y: centerY + 51), CGPoint(x: -11, y: centerY + 60), CGPoint(x: -20, y: centerY + 32), CGPoint(x: -4, y: centerY + 50), CGPoint(x: 7, y: centerY + 28), CGPoint(x: 23, y: centerY + 49), CGPoint(x: 45, y: centerY + 22), CGPoint(x: 42, y: centerY + 49), CGPoint(x: -34, y: centerY + 58)], hair)
        drawCap(ctx, y: centerY + 46)

        let eyeY = centerY + 2
        let eyeOpen: CGFloat = max(2, 19 * CGFloat(1 - s.blink))
        for x: CGFloat in [-28, 10] {
            ellipse(ctx, CGRect(x: x, y: eyeY, width: 18, height: eyeOpen), cg(0x49312C), stroke: outline)
            if eyeOpen > 7 {
                ellipse(ctx, CGRect(x: x + 5 + CGFloat(s.lookX) * 2, y: eyeY + 6 + CGFloat(s.lookY), width: 7, height: 8), cg(0xA56E4E))
                ellipse(ctx, CGRect(x: x + 7, y: eyeY + 12, width: 3, height: 3), cg(0xFFFFFF))
            }
        }
        ellipse(ctx, CGRect(x: -39, y: centerY - 13, width: 17, height: 7), cg(0xF28D8D, alpha: 0.34))
        ellipse(ctx, CGRect(x: 22, y: centerY - 13, width: 17, height: 7), cg(0xF28D8D, alpha: 0.34))
        drawMouth(ctx, s, y: centerY - 20)
    }

    private static func drawCap(_ ctx: CGContext, y: CGFloat) {
        let crown = CGMutablePath(); crown.move(to: CGPoint(x: -42, y: y)); crown.addCurve(to: CGPoint(x: 39, y: y + 1), control1: CGPoint(x: -33, y: y + 44), control2: CGPoint(x: 28, y: y + 44)); crown.addLine(to: CGPoint(x: 44, y: y - 5)); crown.closeSubpath()
        ctx.setFillColor(cap); ctx.addPath(crown); ctx.fillPath(); ctx.setStrokeColor(outline); ctx.setLineWidth(2); ctx.addPath(crown); ctx.strokePath()
        let brim = CGMutablePath(); brim.move(to: CGPoint(x: -44, y: y)); brim.addQuadCurve(to: CGPoint(x: 48, y: y - 13), control: CGPoint(x: 19, y: y - 4)); brim.addQuadCurve(to: CGPoint(x: -44, y: y), control: CGPoint(x: -9, y: y - 21)); brim.closeSubpath()
        ctx.setFillColor(cg(0x465169)); ctx.addPath(brim); ctx.fillPath(); ctx.setStrokeColor(outline); ctx.addPath(brim); ctx.strokePath()
    }

    private static func drawMouth(_ ctx: CGContext, _ s: AvatarSnapshot, y: CGFloat) {
        ctx.setStrokeColor(cg(0x9C4F5A)); ctx.setLineWidth(2); ctx.setLineCap(.round); ctx.beginPath()
        if s.emotion == .surprised {
            ctx.addEllipse(in: CGRect(x: -5, y: y - 3, width: 10, height: 13))
        } else if s.emotion == .happy || s.emotion == .amused {
            ctx.move(to: CGPoint(x: -9, y: y + 4)); ctx.addQuadCurve(to: CGPoint(x: 9, y: y + 4), control: CGPoint(x: 0, y: y - 6))
        } else {
            ctx.move(to: CGPoint(x: -6, y: y)); ctx.addQuadCurve(to: CGPoint(x: 6, y: y), control: CGPoint(x: 0, y: y - 3))
        }
        ctx.strokePath()
    }

    private static func drawLeg(_ ctx: CGContext, x: CGFloat, swing: CGFloat) {
        ctx.saveGState(); ctx.translateBy(x: x, y: 82); ctx.rotate(by: swing * .pi / 180)
        capsule(ctx, from: .zero, to: CGPoint(x: 0, y: -64), width: 17, fill: skin)
        rounded(ctx, CGRect(x: -13, y: -1, width: 26, height: 31), radius: 9, fill: shorts, stroke: outline)
        rounded(ctx, CGRect(x: -15, y: -72, width: 31, height: 17), radius: 8, fill: cg(0xE8E5DB), stroke: outline)
        ctx.restoreGState()
    }

    private static func drawBentLeg(_ ctx: CGContext, x: CGFloat, angle: CGFloat) {
        ctx.saveGState(); ctx.translateBy(x: x, y: 83); ctx.rotate(by: angle)
        capsule(ctx, from: .zero, to: CGPoint(x: 0, y: -38), width: 18, fill: skin)
        rounded(ctx, CGRect(x: -14, y: -2, width: 28, height: 31), radius: 9, fill: shorts, stroke: outline)
        rounded(ctx, CGRect(x: -13, y: -48, width: 34, height: 16), radius: 8, fill: cg(0xE8E5DB), stroke: outline)
        ctx.restoreGState()
    }

    private static func drawArm(_ ctx: CGContext, shoulderX: CGFloat, swing: CGFloat) {
        ctx.saveGState(); ctx.translateBy(x: shoulderX, y: 139); ctx.rotate(by: swing * .pi / 180)
        capsule(ctx, from: .zero, to: CGPoint(x: 0, y: -57), width: 16, fill: shirt)
        ellipse(ctx, CGRect(x: -8, y: -65, width: 16, height: 17), skin, stroke: outline); ctx.restoreGState()
    }

    private static func drawRaisedLeg(_ ctx: CGContext, hip: CGPoint, angle: CGFloat) {
        ctx.saveGState(); ctx.translateBy(x: hip.x, y: hip.y); ctx.rotate(by: angle)
        capsule(ctx, from: .zero, to: CGPoint(x: 0, y: 66), width: 18, fill: skin)
        ellipse(ctx, CGRect(x: -10, y: 58, width: 25, height: 17), skin, stroke: outline); ctx.restoreGState()
    }

    private static func drawShadow(_ ctx: CGContext, width: CGFloat, alpha: CGFloat) {
        ellipse(ctx, CGRect(x: -width / 2, y: -2, width: width, height: 16), cg(0x35323D, alpha: alpha))
    }

    private static func drawMotionLines(_ ctx: CGContext) {
        ctx.setStrokeColor(cg(0x79AFC5, alpha: 0.55)); ctx.setLineWidth(3); ctx.setLineCap(.round)
        for x: CGFloat in [-50, 0, 50] { ctx.move(to: CGPoint(x: x, y: 4)); ctx.addLine(to: CGPoint(x: x, y: -16)); ctx.strokePath() }
    }

    private static func capsule(_ ctx: CGContext, from: CGPoint, to: CGPoint, width: CGFloat, fill: CGColor) {
        ctx.setStrokeColor(fill); ctx.setLineWidth(width); ctx.setLineCap(.round); ctx.move(to: from); ctx.addLine(to: to); ctx.strokePath()
    }

    private static func rounded(_ ctx: CGContext, _ rect: CGRect, radius: CGFloat, fill: CGColor, stroke: CGColor? = nil) {
        let p = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.setFillColor(fill); ctx.addPath(p); ctx.fillPath()
        if let stroke { ctx.setStrokeColor(stroke); ctx.setLineWidth(1.7); ctx.addPath(p); ctx.strokePath() }
    }

    private static func ellipse(_ ctx: CGContext, _ rect: CGRect, _ fill: CGColor, stroke: CGColor? = nil) {
        ctx.setFillColor(fill); ctx.fillEllipse(in: rect)
        if let stroke { ctx.setStrokeColor(stroke); ctx.setLineWidth(1.5); ctx.strokeEllipse(in: rect) }
    }

    private static func path(_ ctx: CGContext, _ points: [CGPoint], _ fill: CGColor) {
        guard let first = points.first else { return }
        ctx.beginPath(); ctx.move(to: first); points.dropFirst().forEach { ctx.addLine(to: $0) }; ctx.closePath(); ctx.setFillColor(fill); ctx.fillPath()
    }

    private static func cg(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }
}
