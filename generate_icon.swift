#!/usr/bin/env swift

import Foundation
import CoreGraphics
import ImageIO
// CoreText no longer needed (text removed from icon)

let size: CGFloat = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: Int(size),
    height: Int(size),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    print("Failed to create context")
    exit(1)
}

// Flip coordinates (CGContext is bottom-left origin)
ctx.translateBy(x: 0, y: size)
ctx.scaleBy(x: 1, y: -1)

let s = size

// --- Background gradient ---
let bgColors = [
    CGColor(red: 0.35, green: 0.10, blue: 0.65, alpha: 1.0),
    CGColor(red: 0.12, green: 0.05, blue: 0.35, alpha: 1.0)
]
if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors as CFArray, locations: [0, 1]) {
    ctx.drawLinearGradient(gradient,
                           start: CGPoint(x: 0, y: 0),
                           end: CGPoint(x: s, y: s),
                           options: [])
}

// --- Radial glow ---
let glowColors = [
    CGColor(red: 0.5, green: 0.2, blue: 0.8, alpha: 0.4),
    CGColor(red: 0.5, green: 0.2, blue: 0.8, alpha: 0.0)
]
if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors as CFArray, locations: [0, 1]) {
    ctx.drawRadialGradient(glow,
                           startCenter: CGPoint(x: s * 0.45, y: s * 0.4),
                           startRadius: 0,
                           endCenter: CGPoint(x: s * 0.45, y: s * 0.4),
                           endRadius: s * 0.5,
                           options: [])
}

// --- Helper: draw rounded rect card ---
func drawCard(centerX: CGFloat, centerY: CGFloat,
              cardW: CGFloat, cardH: CGFloat,
              rotation: CGFloat, alpha: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: centerX, y: centerY)
    ctx.rotate(by: rotation * .pi / 180)

    let r = s * 0.03
    let rect = CGRect(x: -cardW/2, y: -cardH/2, width: cardW, height: cardH)

    ctx.setShadow(offset: CGSize(width: 0, height: s * 0.01),
                  blur: s * 0.03,
                  color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.3))

    let path = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
    ctx.addPath(path)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: alpha))
    ctx.fillPath()

    ctx.restoreGState()
}

// Card 3 (back)
drawCard(centerX: s*0.52, centerY: s*0.48, cardW: s*0.38, cardH: s*0.50, rotation: 8, alpha: 0.2)

// Card 2 (middle)
drawCard(centerX: s*0.48, centerY: s*0.48, cardW: s*0.38, cardH: s*0.50, rotation: -5, alpha: 0.35)

// Card 1 (front)
drawCard(centerX: s*0.50, centerY: s*0.48, cardW: s*0.40, cardH: s*0.52, rotation: 0, alpha: 0.95)

// --- X mark (left of cards) ---
do {
    let xCx = s * 0.13
    let xCy = s * 0.48
    let circleR = s * 0.07
    let xSz = s * 0.035

    ctx.saveGState()
    // Red circle background with glow
    ctx.setShadow(offset: .zero, blur: s * 0.025,
                  color: CGColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 0.6))
    let circlePath = CGPath(ellipseIn: CGRect(x: xCx - circleR, y: xCy - circleR,
                                               width: circleR * 2, height: circleR * 2),
                            transform: nil)
    ctx.addPath(circlePath)
    ctx.setFillColor(CGColor(red: 0.95, green: 0.25, blue: 0.25, alpha: 0.9))
    ctx.fillPath()

    // White X inside
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.setLineWidth(xSz * 0.45)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: xCx - xSz, y: xCy - xSz))
    ctx.addLine(to: CGPoint(x: xCx + xSz, y: xCy + xSz))
    ctx.strokePath()
    ctx.move(to: CGPoint(x: xCx + xSz, y: xCy - xSz))
    ctx.addLine(to: CGPoint(x: xCx - xSz, y: xCy + xSz))
    ctx.strokePath()
    ctx.restoreGState()
}

// --- Heart (right of cards) ---
do {
    let hCx = s * 0.87
    let hCy = s * 0.48
    let circleR = s * 0.07
    let hs = s * 0.065

    ctx.saveGState()
    // Green circle background with glow
    ctx.setShadow(offset: .zero, blur: s * 0.025,
                  color: CGColor(red: 0.2, green: 0.85, blue: 0.5, alpha: 0.6))
    let circlePath = CGPath(ellipseIn: CGRect(x: hCx - circleR, y: hCy - circleR,
                                               width: circleR * 2, height: circleR * 2),
                            transform: nil)
    ctx.addPath(circlePath)
    ctx.setFillColor(CGColor(red: 0.2, green: 0.8, blue: 0.45, alpha: 0.9))
    ctx.fillPath()

    // White heart inside (bold, wide shape)
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    let heartPath = CGMutablePath()
    let topY = hCy - hs * 0.3
    let bottomY = hCy + hs * 0.75

    heartPath.move(to: CGPoint(x: hCx, y: bottomY))
    heartPath.addCurve(to: CGPoint(x: hCx - hs*0.6, y: topY),
                       control1: CGPoint(x: hCx - hs*0.15, y: hCy + hs*0.35),
                       control2: CGPoint(x: hCx - hs*0.6, y: hCy))
    heartPath.addArc(center: CGPoint(x: hCx - hs*0.3, y: topY),
                     radius: hs*0.3, startAngle: .pi, endAngle: 0, clockwise: false)
    heartPath.addArc(center: CGPoint(x: hCx + hs*0.3, y: topY),
                     radius: hs*0.3, startAngle: .pi, endAngle: 0, clockwise: false)
    heartPath.addCurve(to: CGPoint(x: hCx, y: bottomY),
                       control1: CGPoint(x: hCx + hs*0.6, y: hCy),
                       control2: CGPoint(x: hCx + hs*0.15, y: hCy + hs*0.35))
    heartPath.closeSubpath()

    ctx.addPath(heartPath)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()
}

// (No text on icon — logo should speak for itself)

// --- Save PNG ---
guard let image = ctx.makeImage() else {
    print("Failed to create image")
    exit(1)
}

let scriptDir = CommandLine.arguments.count > 0
    ? (CommandLine.arguments[0] as NSString).deletingLastPathComponent
    : "."

// Try to find the project root
let projectRoot: String
if let range = scriptDir.range(of: "PhotoDelete") {
    projectRoot = String(scriptDir[scriptDir.startIndex..<range.upperBound])
} else {
    projectRoot = FileManager.default.currentDirectoryPath
}

let outputPath = projectRoot + "/PhotoDelete/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

let url = URL(fileURLWithPath: outputPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
    // Fallback: save to current directory
    let fallbackURL = URL(fileURLWithPath: "AppIcon.png")
    guard let fallbackDest = CGImageDestinationCreateWithURL(fallbackURL as CFURL, "public.png" as CFString, 1, nil) else {
        print("Failed to create image destination")
        exit(1)
    }
    CGImageDestinationAddImage(fallbackDest, image, nil)
    CGImageDestinationFinalize(fallbackDest)
    print("Saved to: AppIcon.png (fallback)")
    exit(0)
}

CGImageDestinationAddImage(dest, image, nil)
CGImageDestinationFinalize(dest)
print("Saved icon to: \(outputPath)")
