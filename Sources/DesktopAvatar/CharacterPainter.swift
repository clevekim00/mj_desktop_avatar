import AppKit

enum CharacterPainter {
    static func draw(in ctx: CGContext, bounds: CGRect, snapshot s: AvatarSnapshot) {
        ctx.saveGState()
        let scale = min(bounds.width / 280, bounds.height / 380)
        ctx.translateBy(x: bounds.midX, y: 18)
        ctx.scaleBy(x: scale, y: scale)

        let emotionalLift: CGFloat = s.emotion == .amused ? CGFloat(max(0, s.bounce)) * 8 : CGFloat(s.bounce) * 1.4
        ctx.translateBy(x: 0, y: emotionalLift)

        drawShadow(ctx)
        drawBody(ctx, s)
        drawHairBack(ctx, s)
        drawHead(ctx, s)
        drawFace(ctx, s)
        drawHairFront(ctx, s)
        drawArms(ctx, s)
        drawEffects(ctx, s)
        if let message = s.message { drawBubble(ctx, text: message) }
        ctx.restoreGState()
    }

    private static func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }

    private static func ellipse(_ ctx: CGContext, _ rect: CGRect, _ fill: CGColor, stroke: CGColor? = nil, width: CGFloat = 1) {
        ctx.setFillColor(fill); ctx.fillEllipse(in: rect)
        if let stroke { ctx.setStrokeColor(stroke); ctx.setLineWidth(width); ctx.strokeEllipse(in: rect) }
    }

    private static func path(_ ctx: CGContext, points: [CGPoint], fill: CGColor, curve: Bool = false) {
        guard let first = points.first else { return }
        ctx.beginPath(); ctx.move(to: first)
        if curve, points.count >= 4 {
            var i = 1
            while i + 2 < points.count {
                ctx.addCurve(to: points[i + 2], control1: points[i], control2: points[i + 1]); i += 3
            }
        } else {
            points.dropFirst().forEach { ctx.addLine(to: $0) }
        }
        ctx.closePath(); ctx.setFillColor(fill); ctx.fillPath()
    }

    private static func drawShadow(_ ctx: CGContext) {
        ctx.saveGState(); ctx.setShadow(offset: .zero, blur: 12, color: color(0x3A3152, alpha: 0.28))
        ellipse(ctx, CGRect(x: -64, y: -2, width: 128, height: 21), color(0x514766, alpha: 0.20)); ctx.restoreGState()
    }

    private static func drawBody(_ ctx: CGContext, _ s: AvatarSnapshot) {
        // Reference-inspired slim white uniform with a navy inner collar.
        let blouse = CGMutablePath()
        blouse.move(to: CGPoint(x: -25, y: 112))
        blouse.addCurve(to: CGPoint(x: -61, y: 18), control1: CGPoint(x: -43, y: 101), control2: CGPoint(x: -58, y: 57))
        blouse.addCurve(to: CGPoint(x: 66, y: 18), control1: CGPoint(x: -28, y: 2), control2: CGPoint(x: 28, y: 2))
        blouse.addCurve(to: CGPoint(x: 25, y: 112), control1: CGPoint(x: 58, y: 57), control2: CGPoint(x: 43, y: 101))
        blouse.closeSubpath()
        ctx.setFillColor(color(0xF4F4FA)); ctx.addPath(blouse); ctx.fillPath()
        ctx.setStrokeColor(color(0xB8BAC8)); ctx.setLineWidth(1.5); ctx.addPath(blouse); ctx.strokePath()

        path(ctx, points: [CGPoint(x: -22, y: 111), CGPoint(x: -7, y: 84), CGPoint(x: 0, y: 70), CGPoint(x: 7, y: 84), CGPoint(x: 22, y: 111), CGPoint(x: 16, y: 120), CGPoint(x: -16, y: 120)], fill: color(0x303854))
        let leftCollar = CGMutablePath(); leftCollar.move(to: CGPoint(x: -26, y: 113)); leftCollar.addLine(to: CGPoint(x: -7, y: 84)); leftCollar.addLine(to: CGPoint(x: -1, y: 100)); leftCollar.addLine(to: CGPoint(x: -17, y: 122)); leftCollar.closeSubpath()
        ctx.setFillColor(color(0xFCFCFF)); ctx.addPath(leftCollar); ctx.fillPath()
        let rightCollar = leftCollar.copy(using: nil)!; ctx.saveGState(); ctx.scaleBy(x: -1, y: 1); ctx.addPath(rightCollar); ctx.setFillColor(color(0xFCFCFF)); ctx.fillPath(); ctx.restoreGState()

        ellipse(ctx, CGRect(x: -23, y: -4, width: 17, height: 22), color(0x343346))
        ellipse(ctx, CGRect(x: 6, y: -4, width: 17, height: 22), color(0x343346))
        ellipse(ctx, CGRect(x: -20, y: 16, width: 11, height: 50), color(0xFFF1E8))
        ellipse(ctx, CGRect(x: 9, y: 16, width: 11, height: 50), color(0xFFF1E8))
    }

    private static func drawHairBack(_ ctx: CGContext, _ s: AvatarSnapshot) {
        let sway = CGFloat(s.wave) * 5
        let dark = color(0x241D22)
        // Long ponytail and high tied crown.
        ellipse(ctx, CGRect(x: -70 + sway, y: 88, width: 55, height: 172), dark, stroke: color(0x151215), width: 1.5)
        ellipse(ctx, CGRect(x: -42 + sway * 0.4, y: 218, width: 72, height: 74), color(0x2B2227), stroke: color(0x151215), width: 1.5)
        ellipse(ctx, CGRect(x: -48, y: 119, width: 96, height: 121), color(0x30262B), stroke: color(0x171317), width: 1.5)
        path(ctx, points: [CGPoint(x: -43, y: 177), CGPoint(x: -67 + sway, y: 67), CGPoint(x: -39, y: 83), CGPoint(x: -21, y: 157)], fill: dark)
        path(ctx, points: [CGPoint(x: 43, y: 179), CGPoint(x: 58 - sway * 0.3, y: 98), CGPoint(x: 35, y: 108), CGPoint(x: 21, y: 157)], fill: dark)
    }

    private static func drawHead(_ ctx: CGContext, _ s: AvatarSnapshot) {
        let face = CGMutablePath()
        face.move(to: CGPoint(x: 0, y: 116))
        face.addCurve(to: CGPoint(x: -42, y: 167), control1: CGPoint(x: -25, y: 120), control2: CGPoint(x: -43, y: 143))
        face.addCurve(to: CGPoint(x: 0, y: 229), control1: CGPoint(x: -43, y: 199), control2: CGPoint(x: -28, y: 226))
        face.addCurve(to: CGPoint(x: 42, y: 167), control1: CGPoint(x: 28, y: 226), control2: CGPoint(x: 43, y: 199))
        face.addCurve(to: CGPoint(x: 0, y: 116), control1: CGPoint(x: 43, y: 143), control2: CGPoint(x: 25, y: 120)); face.closeSubpath()
        ctx.setFillColor(color(0xFFE1D1)); ctx.addPath(face); ctx.fillPath()
        ctx.setStrokeColor(color(0xB77D78)); ctx.setLineWidth(1.2); ctx.addPath(face); ctx.strokePath()
        ellipse(ctx, CGRect(x: -49, y: 159, width: 13, height: 25), color(0xFFD7C7))
        ellipse(ctx, CGRect(x: 36, y: 159, width: 13, height: 25), color(0xFFD7C7))
    }

    private static func drawFace(_ ctx: CGContext, _ s: AvatarSnapshot) {
        let lookX = CGFloat(s.lookX) * 3
        let lookY = CGFloat(s.lookY) * 2
        let eyeHeight: CGFloat
        switch s.emotion {
        case .sleepy, .bored: eyeHeight = 5
        case .surprised: eyeHeight = 25
        case .amused, .happy: eyeHeight = 11
        default: eyeHeight = 20
        }
        let blinkHeight = max(1.5, eyeHeight * CGFloat(1 - s.blink))
        for x: CGFloat in [-28, 12] {
            ellipse(ctx, CGRect(x: x, y: 163 + (eyeHeight - blinkHeight) / 2, width: 16, height: blinkHeight * 0.8), color(0x38261F))
            if blinkHeight > 8 {
                ellipse(ctx, CGRect(x: x + 4 + lookX, y: 166 + lookY, width: 9, height: 11), color(0x785341))
                ellipse(ctx, CGRect(x: x + 7 + lookX, y: 168 + lookY, width: 5, height: 7), color(0x2D211D))
                ellipse(ctx, CGRect(x: x + 6 + lookX, y: 174 + lookY, width: 2.8, height: 2.8), color(0xFFFFFF))
            }
        }
        ctx.setStrokeColor(color(0x4B3430)); ctx.setLineWidth(2.3)
        ctx.move(to: CGPoint(x: -30, y: 187)); ctx.addQuadCurve(to: CGPoint(x: -10, y: 188), control: CGPoint(x: -20, y: 193)); ctx.strokePath()
        ctx.move(to: CGPoint(x: 10, y: 188)); ctx.addQuadCurve(to: CGPoint(x: 30, y: 187), control: CGPoint(x: 20, y: 193)); ctx.strokePath()
        ellipse(ctx, CGRect(x: -38, y: 149, width: 16, height: 7), color(0xF28F97, alpha: 0.25))
        ellipse(ctx, CGRect(x: 22, y: 149, width: 16, height: 7), color(0xF28F97, alpha: 0.25))

        ctx.setStrokeColor(color(0x9B5367)); ctx.setLineWidth(2.4); ctx.setLineCap(.round); ctx.beginPath()
        switch s.emotion {
        case .happy, .amused:
            ctx.move(to: CGPoint(x: -8, y: 141)); ctx.addQuadCurve(to: CGPoint(x: 8, y: 141), control: CGPoint(x: 0, y: 132))
        case .surprised:
            ctx.addEllipse(in: CGRect(x: -5, y: 134, width: 10, height: 13))
        case .upset:
            ctx.move(to: CGPoint(x: -7, y: 137)); ctx.addQuadCurve(to: CGPoint(x: 7, y: 137), control: CGPoint(x: 0, y: 145))
        case .sleepy:
            ctx.move(to: CGPoint(x: -5, y: 138)); ctx.addLine(to: CGPoint(x: 5, y: 138))
        default:
            ctx.move(to: CGPoint(x: -6, y: 138)); ctx.addQuadCurve(to: CGPoint(x: 6, y: 138), control: CGPoint(x: 0, y: 135))
        }
        ctx.strokePath()
    }

    private static func drawHairFront(_ ctx: CGContext, _ s: AvatarSnapshot) {
        let hair = color(0x2C2328)
        path(ctx, points: [CGPoint(x: -43, y: 202), CGPoint(x: -36, y: 232), CGPoint(x: -3, y: 241), CGPoint(x: -13, y: 192), CGPoint(x: -24, y: 215), CGPoint(x: -33, y: 184)], fill: hair)
        path(ctx, points: [CGPoint(x: 43, y: 202), CGPoint(x: 34, y: 234), CGPoint(x: -1, y: 241), CGPoint(x: 10, y: 197), CGPoint(x: 22, y: 218), CGPoint(x: 31, y: 184)], fill: hair)
        // Wispy center-parted bangs.
        path(ctx, points: [CGPoint(x: -6, y: 239), CGPoint(x: -16, y: 191), CGPoint(x: -3, y: 202), CGPoint(x: 2, y: 235)], fill: color(0x3B2D32))
        path(ctx, points: [CGPoint(x: 3, y: 239), CGPoint(x: 19, y: 195), CGPoint(x: 9, y: 188), CGPoint(x: -2, y: 231)], fill: color(0x3B2D32))
        ellipse(ctx, CGRect(x: -13, y: 232, width: 26, height: 9), color(0x1D181B))
    }

    private static func drawArms(_ ctx: CGContext, _ s: AvatarSnapshot) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 78)
        ctx.rotate(by: CGFloat(s.wave) * 0.20)
        ellipse(ctx, CGRect(x: 35, y: -42, width: 16, height: 73), color(0xF3F3F8), stroke: color(0xB8BAC8), width: 1)
        ctx.restoreGState()
        ctx.saveGState(); ctx.translateBy(x: -43, y: 78); ctx.rotate(by: -CGFloat(s.wave) * 0.08)
        ellipse(ctx, CGRect(x: -8, y: -42, width: 16, height: 73), color(0xF3F3F8), stroke: color(0xB8BAC8), width: 1); ctx.restoreGState()
    }

    private static func drawEffects(_ ctx: CGContext, _ s: AvatarSnapshot) {
        if s.emotion == .curious {
            let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 28, weight: .bold), .foregroundColor: NSColor.systemPurple]
            NSAttributedString(string: "?", attributes: attrs).draw(at: CGPoint(x: 68, y: 236))
        } else if s.emotion == .sleepy {
            let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 21, weight: .bold), .foregroundColor: NSColor.systemIndigo.withAlphaComponent(0.75)]
            NSAttributedString(string: "z Z", attributes: attrs).draw(at: CGPoint(x: 61, y: 230))
        } else if s.emotion == .amused || s.emotion == .happy {
            for p in [CGPoint(x: -79, y: 217), CGPoint(x: 70, y: 195), CGPoint(x: 75, y: 251)] {
                drawStar(ctx, center: p, radius: 6, fill: color(0xFFD35C))
            }
        }
    }

    private static func drawStar(_ ctx: CGContext, center: CGPoint, radius: CGFloat, fill: CGColor) {
        ctx.beginPath()
        for i in 0..<8 {
            let angle = CGFloat(i) * .pi / 4
            let r = i.isMultiple(of: 2) ? radius : radius * 0.35
            let p = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            i == 0 ? ctx.move(to: p) : ctx.addLine(to: p)
        }
        ctx.closePath(); ctx.setFillColor(fill); ctx.fillPath()
    }

    private static func drawBubble(_ ctx: CGContext, text: String) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: NSColor(calibratedWhite: 0.18, alpha: 1)
        ]
        let attributed = NSAttributedString(string: text, attributes: attrs)
        let size = attributed.size()
        let rect = CGRect(x: -size.width / 2 - 11, y: 278, width: size.width + 22, height: 34)
        let bubble = NSBezierPath(roundedRect: rect, xRadius: 13, yRadius: 13)
        NSColor.white.withAlphaComponent(0.94).setFill(); bubble.fill()
        NSColor(calibratedRed: 0.58, green: 0.49, blue: 0.83, alpha: 0.65).setStroke(); bubble.lineWidth = 1.5; bubble.stroke()
        attributed.draw(at: CGPoint(x: rect.minX + 11, y: rect.minY + 9))
    }
}
