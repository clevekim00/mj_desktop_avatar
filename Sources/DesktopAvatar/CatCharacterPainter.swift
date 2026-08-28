import AppKit

enum CatCharacterPainter {
    static func draw(in context: CGContext, bounds: CGRect, snapshot: AvatarSnapshot, facingRight: Bool) {
        let sx = bounds.width / 140
        let sy = bounds.height / 190
        context.saveGState()
        context.scaleBy(x: sx, y: sy)
        if !facingRight {
            context.translateBy(x: 140, y: 0)
            context.scaleBy(x: -1, y: 1)
        }

        let phase = CGFloat(snapshot.actionPhase * .pi * 8)
        let bob = abs(sin(phase)) * 5 + CGFloat(snapshot.bounce) * 2
        context.translateBy(x: 0, y: bob)

        let outline = NSColor(calibratedRed: 0.31, green: 0.22, blue: 0.18, alpha: 1)
        let fur = NSColor(calibratedRed: 0.96, green: 0.66, blue: 0.34, alpha: 1)
        let cream = NSColor(calibratedRed: 1.0, green: 0.91, blue: 0.72, alpha: 1)

        context.setStrokeColor(outline.cgColor)
        context.setLineWidth(6)
        context.setLineCap(.round)
        context.move(to: CGPoint(x: 35, y: 80))
        context.addCurve(to: CGPoint(x: 18, y: 125), control1: CGPoint(x: 4, y: 90), control2: CGPoint(x: 12, y: 120))
        context.addCurve(to: CGPoint(x: 38, y: 135), control1: CGPoint(x: 20, y: 140), control2: CGPoint(x: 34, y: 140))
        context.strokePath()

        context.setFillColor(fur.cgColor)
        context.setStrokeColor(outline.cgColor)
        context.setLineWidth(2.2)
        let body = CGRect(x: 28, y: 58, width: 82, height: 65)
        context.fillEllipse(in: body)
        context.strokeEllipse(in: body)

        drawLeg(context, from: CGPoint(x: 52, y: 67), angle: sin(phase) * 0.55, color: fur, outline: outline)
        drawLeg(context, from: CGPoint(x: 85, y: 67), angle: -sin(phase) * 0.55, color: fur, outline: outline)

        context.setFillColor(fur.cgColor)
        let leftEar = CGMutablePath()
        leftEar.move(to: CGPoint(x: 77, y: 147)); leftEar.addLine(to: CGPoint(x: 80, y: 176)); leftEar.addLine(to: CGPoint(x: 98, y: 154)); leftEar.closeSubpath()
        let rightEar = CGMutablePath()
        rightEar.move(to: CGPoint(x: 105, y: 155)); rightEar.addLine(to: CGPoint(x: 125, y: 173)); rightEar.addLine(to: CGPoint(x: 123, y: 143)); rightEar.closeSubpath()
        context.addPath(leftEar); context.addPath(rightEar); context.fillPath()
        context.setStrokeColor(outline.cgColor); context.addPath(leftEar); context.addPath(rightEar); context.strokePath()
        context.setFillColor(fur.cgColor)
        context.fillEllipse(in: CGRect(x: 73, y: 105, width: 56, height: 58))
        context.strokeEllipse(in: CGRect(x: 73, y: 105, width: 56, height: 58))

        context.setFillColor(cream.cgColor)
        context.fillEllipse(in: CGRect(x: 82, y: 111, width: 38, height: 30))
        let blinkHeight = max(1.2, 8 * (1 - CGFloat(snapshot.blink)))
        context.setFillColor(outline.cgColor)
        context.fillEllipse(in: CGRect(x: 86, y: 139, width: 7, height: blinkHeight))
        context.fillEllipse(in: CGRect(x: 109, y: 139, width: 7, height: blinkHeight))
        context.setFillColor(NSColor.systemPink.cgColor)
        context.fillEllipse(in: CGRect(x: 97, y: 126, width: 8, height: 6))
        context.setStrokeColor(outline.cgColor); context.setLineWidth(1.4)
        context.move(to: CGPoint(x: 101, y: 126)); context.addLine(to: CGPoint(x: 101, y: 121))
        context.addCurve(to: CGPoint(x: 92, y: 122), control1: CGPoint(x: 98, y: 117), control2: CGPoint(x: 94, y: 119))
        context.move(to: CGPoint(x: 101, y: 121)); context.addCurve(to: CGPoint(x: 110, y: 122), control1: CGPoint(x: 104, y: 117), control2: CGPoint(x: 108, y: 119))
        context.strokePath()

        for offset in [-5.0, 1.0, 7.0] {
            context.move(to: CGPoint(x: 83, y: 125 + offset)); context.addLine(to: CGPoint(x: 65, y: 128 + offset))
            context.move(to: CGPoint(x: 119, y: 125 + offset)); context.addLine(to: CGPoint(x: 136, y: 128 + offset))
        }
        context.strokePath()
        context.restoreGState()
    }

    private static func drawLeg(_ context: CGContext, from: CGPoint, angle: CGFloat, color: NSColor, outline: NSColor) {
        context.saveGState()
        context.translateBy(x: from.x, y: from.y)
        context.rotate(by: angle)
        context.setStrokeColor(outline.cgColor); context.setLineWidth(14); context.setLineCap(.round)
        context.move(to: .zero); context.addLine(to: CGPoint(x: 17, y: -22)); context.strokePath()
        context.setStrokeColor(color.cgColor); context.setLineWidth(10)
        context.move(to: .zero); context.addLine(to: CGPoint(x: 17, y: -22)); context.strokePath()
        context.restoreGState()
    }
}
