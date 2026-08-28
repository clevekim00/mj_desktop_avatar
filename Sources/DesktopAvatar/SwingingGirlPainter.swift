import AppKit

enum SwingingGirlPainter {
    static func draw(in context: CGContext, bounds: CGRect, snapshot: AvatarSnapshot) {
        let swing = CGFloat(snapshot.bounce) * 0.08
        let anchor = CGPoint(x: bounds.midX, y: bounds.maxY + 4)

        context.saveGState()
        context.translateBy(x: anchor.x, y: anchor.y)
        context.rotate(by: swing)
        context.translateBy(x: -anchor.x, y: -anchor.y)

        context.setStrokeColor(NSColor(calibratedRed: 0.43, green: 0.27, blue: 0.16, alpha: 0.95).cgColor)
        context.setLineWidth(2.3)
        context.setLineCap(.round)
        context.move(to: CGPoint(x: bounds.midX - 19, y: bounds.maxY + 2))
        context.addLine(to: CGPoint(x: bounds.midX - 27, y: bounds.minY + 29))
        context.move(to: CGPoint(x: bounds.midX + 19, y: bounds.maxY + 2))
        context.addLine(to: CGPoint(x: bounds.midX + 27, y: bounds.minY + 29))
        context.strokePath()

        CharacterPainter.draw(in: context, bounds: bounds.insetBy(dx: 7, dy: 5), snapshot: snapshot)

        let seat = CGRect(x: bounds.midX - 32, y: bounds.minY + 23, width: 64, height: 7)
        context.setFillColor(NSColor(calibratedRed: 0.55, green: 0.31, blue: 0.16, alpha: 1).cgColor)
        context.fillEllipse(in: CGRect(x: seat.minX - 1, y: seat.minY - 2, width: seat.width + 2, height: 6))
        context.fill(seat)
        context.restoreGState()
    }
}
