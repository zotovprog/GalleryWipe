import SwiftUI
import UIKit

/// Generates the app icon as a UIImage using CoreGraphics
/// Call AppIconGenerator.generateIcon() to get a 1024x1024 PNG
struct AppIconGenerator {

    static func generateIcon(size: CGFloat = 1024) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))

        return renderer.image { context in
            let ctx = context.cgContext
            let rect = CGRect(x: 0, y: 0, width: size, height: size)

            // Background gradient: deep purple to dark blue
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let gradientColors = [
                UIColor(red: 0.35, green: 0.1, blue: 0.65, alpha: 1.0).cgColor,
                UIColor(red: 0.12, green: 0.05, blue: 0.35, alpha: 1.0).cgColor
            ] as CFArray
            let gradient = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0, 1])!
            ctx.drawLinearGradient(gradient,
                                   start: CGPoint(x: 0, y: 0),
                                   end: CGPoint(x: size, y: size),
                                   options: [])

            // Subtle radial glow in center
            let glowColors = [
                UIColor(red: 0.5, green: 0.2, blue: 0.8, alpha: 0.4).cgColor,
                UIColor(red: 0.5, green: 0.2, blue: 0.8, alpha: 0.0).cgColor
            ] as CFArray
            let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0, 1])!
            ctx.drawRadialGradient(glowGradient,
                                    startCenter: CGPoint(x: size * 0.45, y: size * 0.4),
                                    startRadius: 0,
                                    endCenter: CGPoint(x: size * 0.45, y: size * 0.4),
                                    endRadius: size * 0.5,
                                    options: [])

            let s = size // shorthand

            // --- Card stack (3 cards, back to front) ---

            // Card 3 (back-most, slightly rotated right)
            drawCard(ctx: ctx, size: s,
                     centerX: s * 0.52, centerY: s * 0.42,
                     cardW: s * 0.38, cardH: s * 0.50,
                     rotation: 8,
                     color: UIColor(white: 0.95, alpha: 0.2))

            // Card 2 (middle, slightly rotated left)
            drawCard(ctx: ctx, size: s,
                     centerX: s * 0.48, centerY: s * 0.42,
                     cardW: s * 0.38, cardH: s * 0.50,
                     rotation: -5,
                     color: UIColor(white: 0.95, alpha: 0.35))

            // Card 1 (front, no rotation) — main card
            drawCard(ctx: ctx, size: s,
                     centerX: s * 0.50, centerY: s * 0.42,
                     cardW: s * 0.40, cardH: s * 0.52,
                     rotation: 0,
                     color: UIColor(white: 1.0, alpha: 0.95))

            // --- Heart icon on the front card ---
            let heartSize = s * 0.14
            let heartX = s * 0.50
            let heartY = s * 0.40
            drawHeart(ctx: ctx, centerX: heartX, centerY: heartY, size: heartSize,
                      color: UIColor(red: 0.3, green: 0.85, blue: 0.5, alpha: 0.9))

            // --- X mark (subtle, on left side) ---
            let xSize = s * 0.06
            let xX = s * 0.25
            let xY = s * 0.35
            drawXMark(ctx: ctx, centerX: xX, centerY: xY, size: xSize,
                      color: UIColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 0.7))

            // --- Swipe arrow hint ---
            drawSwipeArrow(ctx: ctx, size: s)

            // --- App name at bottom ---
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: s * 0.075, weight: .heavy),
                .foregroundColor: UIColor.white,
                .paragraphStyle: paragraphStyle
            ]

            let text = "GalleryWipe"
            let textRect = CGRect(x: 0, y: s * 0.78, width: s, height: s * 0.12)
            text.draw(in: textRect, withAttributes: attrs)
        }
    }

    // MARK: - Draw a rounded card

    private static func drawCard(ctx: CGContext, size: CGFloat,
                                  centerX: CGFloat, centerY: CGFloat,
                                  cardW: CGFloat, cardH: CGFloat,
                                  rotation: CGFloat,
                                  color: UIColor) {
        ctx.saveGState()
        ctx.translateBy(x: centerX, y: centerY)
        ctx.rotate(by: rotation * .pi / 180)

        let cardRect = CGRect(x: -cardW / 2, y: -cardH / 2, width: cardW, height: cardH)
        let path = UIBezierPath(roundedRect: cardRect, cornerRadius: size * 0.03)

        // Shadow
        ctx.setShadow(offset: CGSize(width: 0, height: size * 0.01),
                       blur: size * 0.03,
                       color: UIColor(white: 0, alpha: 0.3).cgColor)

        color.setFill()
        path.fill()

        ctx.restoreGState()
    }

    // MARK: - Draw heart shape

    private static func drawHeart(ctx: CGContext, centerX: CGFloat, centerY: CGFloat,
                                   size: CGFloat, color: UIColor) {
        ctx.saveGState()

        let path = UIBezierPath()
        let topY = centerY - size * 0.35
        let bottomY = centerY + size * 0.65

        path.move(to: CGPoint(x: centerX, y: bottomY))

        // Left curve
        path.addCurve(
            to: CGPoint(x: centerX - size * 0.55, y: topY),
            controlPoint1: CGPoint(x: centerX - size * 0.1, y: centerY + size * 0.2),
            controlPoint2: CGPoint(x: centerX - size * 0.55, y: centerY - size * 0.1)
        )

        // Left top bump
        path.addArc(
            withCenter: CGPoint(x: centerX - size * 0.275, y: topY),
            radius: size * 0.275,
            startAngle: .pi,
            endAngle: 0,
            clockwise: true
        )

        // Right top bump
        path.addArc(
            withCenter: CGPoint(x: centerX + size * 0.275, y: topY),
            radius: size * 0.275,
            startAngle: .pi,
            endAngle: 0,
            clockwise: true
        )

        // Right curve
        path.addCurve(
            to: CGPoint(x: centerX, y: bottomY),
            controlPoint1: CGPoint(x: centerX + size * 0.55, y: centerY - size * 0.1),
            controlPoint2: CGPoint(x: centerX + size * 0.1, y: centerY + size * 0.2)
        )

        path.close()

        // Glow shadow
        ctx.setShadow(offset: .zero, blur: size * 0.3,
                       color: UIColor(red: 0.3, green: 0.85, blue: 0.5, alpha: 0.6).cgColor)
        color.setFill()
        path.fill()

        ctx.restoreGState()
    }

    // MARK: - Draw X mark

    private static func drawXMark(ctx: CGContext, centerX: CGFloat, centerY: CGFloat,
                                   size: CGFloat, color: UIColor) {
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: size * 0.5,
                       color: UIColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 0.5).cgColor)

        let lineWidth = size * 0.3
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)

        ctx.move(to: CGPoint(x: centerX - size, y: centerY - size))
        ctx.addLine(to: CGPoint(x: centerX + size, y: centerY + size))
        ctx.strokePath()

        ctx.move(to: CGPoint(x: centerX + size, y: centerY - size))
        ctx.addLine(to: CGPoint(x: centerX - size, y: centerY + size))
        ctx.strokePath()

        ctx.restoreGState()
    }

    // MARK: - Draw swipe arrow hint

    private static func drawSwipeArrow(ctx: CGContext, size: CGFloat) {
        ctx.saveGState()

        let arrowColor = UIColor(white: 1.0, alpha: 0.25)
        ctx.setStrokeColor(arrowColor.cgColor)
        ctx.setLineWidth(size * 0.012)
        ctx.setLineCap(.round)

        // Left arrow
        let leftStartX = size * 0.33
        let arrowY = size * 0.68
        let leftEndX = size * 0.20

        ctx.move(to: CGPoint(x: leftStartX, y: arrowY))
        ctx.addLine(to: CGPoint(x: leftEndX, y: arrowY))
        ctx.strokePath()

        // Left arrowhead
        ctx.move(to: CGPoint(x: leftEndX + size * 0.03, y: arrowY - size * 0.025))
        ctx.addLine(to: CGPoint(x: leftEndX, y: arrowY))
        ctx.addLine(to: CGPoint(x: leftEndX + size * 0.03, y: arrowY + size * 0.025))
        ctx.strokePath()

        // Right arrow
        let rightStartX = size * 0.67
        let rightEndX = size * 0.80

        ctx.move(to: CGPoint(x: rightStartX, y: arrowY))
        ctx.addLine(to: CGPoint(x: rightEndX, y: arrowY))
        ctx.strokePath()

        // Right arrowhead
        ctx.move(to: CGPoint(x: rightEndX - size * 0.03, y: arrowY - size * 0.025))
        ctx.addLine(to: CGPoint(x: rightEndX, y: arrowY))
        ctx.addLine(to: CGPoint(x: rightEndX - size * 0.03, y: arrowY + size * 0.025))
        ctx.strokePath()

        ctx.restoreGState()
    }
}
