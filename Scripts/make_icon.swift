#!/usr/bin/env swift
// Gera o ícone da app (1024×1024 PNG). Uso: swift Scripts/make_icon.swift <saida.png>
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let size = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r / 255, g / 255, b / 255, a])!
}

let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

// Helper: Core Graphics has origin at bottom-left. We think in top-left coordinates.
func rectTL(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: CGFloat(size) - y - h, width: w, height: h)
}

func gradient(colors: [CGColor], locations: [CGFloat], from: CGPoint, to: CGPoint) -> CGGradient {
    let stops: [CGFloat]? = locations.count == colors.count ? locations : nil
    return CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: stops)!
}

// MARK: Body (rounded square with margin, macOS style)

let margin: CGFloat = 72
let body = rectTL(margin, margin, 1024 - margin * 2, 1024 - margin * 2)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 196, cornerHeight: 196, transform: nil)

// Soft drop shadow under the body
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: color(0, 0, 0, 0.35))
ctx.addPath(bodyPath)
ctx.setFillColor(color(10, 63, 168))
ctx.fillPath()
ctx.restoreGState()

// Body gradient: deep blue → azure → teal
ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()
let bodyGrad = gradient(
    colors: [color(8, 52, 160), color(10, 92, 214), color(12, 150, 214), color(18, 176, 190)],
    locations: [0, 0.38, 0.78, 1],
    from: CGPoint(x: 150, y: 900), to: CGPoint(x: 900, y: 100)
)
ctx.drawLinearGradient(bodyGrad, start: CGPoint(x: 150, y: 880), end: CGPoint(x: 900, y: 120), options: [])
// glow top-left
let glow = gradient(colors: [color(120, 210, 255, 0.55), color(120, 210, 255, 0)], locations: [0, 1], from: .zero, to: CGPoint(x: 1, y: 1))
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 330, y: 810), startRadius: 0, endCenter: CGPoint(x: 330, y: 810), endRadius: 480, options: [])
ctx.restoreGState()

// MARK: Paper card

let cardW: CGFloat = 780
let cardH: CGFloat = 572
let cardX: CGFloat = (1024 - cardW) / 2
let cardY: CGFloat = 236 // top-left y
let cardRect = rectTL(cardX, cardY, cardW, cardH)

ctx.saveGState()
// rotate the card slightly around its centre
let center = CGPoint(x: cardRect.midX, y: cardRect.midY)
ctx.translateBy(x: center.x, y: center.y)
ctx.rotate(by: 2.2 * .pi / 180)
ctx.translateBy(x: -center.x, y: -center.y)

ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 44, color: color(4, 20, 70, 0.45))
let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 46, cornerHeight: 46, transform: nil)
ctx.addPath(cardPath)
ctx.setFillColor(color(255, 255, 255))
ctx.fillPath()

// Card inner subtle gradient for a paper feel
ctx.saveGState()
ctx.addPath(cardPath)
ctx.clip()
let cardGrad = gradient(colors: [color(255, 255, 255), color(236, 242, 252)], locations: [0, 1], from: CGPoint(x: 0, y: 1024 - cardY), to: CGPoint(x: 0, y: 1024 - cardY - cardH))
ctx.drawLinearGradient(cardGrad, start: CGPoint(x: 0, y: 1024 - cardY), end: CGPoint(x: 0, y: 1024 - cardY - cardH), options: [])

// Photo tiles
let pad: CGFloat = 40
let gap: CGFloat = 30
let tileW = (cardW - pad * 2 - gap) / 2
let tileH = cardH - pad * 2
let tileY = cardY + pad

func drawTile(x: CGFloat, top: [CGColor], mid: [CGColor]?, bottom: [CGColor], sun: CGPoint, sunColor: CGColor, mountainColor: CGColor, sunRadius: CGFloat) {
    let r = rectTL(x, tileY, tileW, tileH)
    let path = CGPath(roundedRect: r, cornerWidth: 26, cornerHeight: 26, transform: nil)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let g: CGGradient
    if let mid {
        g = gradient(colors: top + mid + bottom, locations: [0, 0.55, 1], from: .zero, to: CGPoint(x: 0, y: 1))
    } else {
        g = gradient(colors: top + bottom, locations: [0, 0.6], from: .zero, to: CGPoint(x: 0, y: 1))
    }
    ctx.drawLinearGradient(
        g,
        start: CGPoint(x: r.midX, y: r.maxY),
        end: CGPoint(x: r.midX + 30, y: r.minY),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )

    // Sun
    let sunCenter = CGPoint(x: r.minX + r.width * sun.x, y: r.maxY - r.height * sun.y)
    ctx.setFillColor(sunColor)
    ctx.fillEllipse(in: CGRect(x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius, width: sunRadius * 2, height: sunRadius * 2))

    // Mountains
    ctx.setFillColor(mountainColor)
    let mountains = CGMutablePath()
    mountains.move(to: CGPoint(x: r.minX - 20, y: r.minY - 10))
    mountains.addLine(to: CGPoint(x: r.minX + r.width * 0.30, y: r.minY + r.height * 0.34))
    mountains.addLine(to: CGPoint(x: r.minX + r.width * 0.50, y: r.minY + r.height * 0.16))
    mountains.addLine(to: CGPoint(x: r.minX + r.width * 0.72, y: r.minY + r.height * 0.46))
    mountains.addLine(to: CGPoint(x: r.maxX + 20, y: r.minY + r.height * 0.10))
    mountains.addLine(to: CGPoint(x: r.maxX + 20, y: r.minY - 10))
    mountains.closeSubpath()
    ctx.addPath(mountains)
    ctx.fillPath()

    // second, closer ridge
    ctx.setFillColor(color(0, 0, 0, 0.16))
    let ridge = CGMutablePath()
    ridge.move(to: CGPoint(x: r.minX - 20, y: r.minY - 10))
    ridge.addLine(to: CGPoint(x: r.minX + r.width * 0.18, y: r.minY + r.height * 0.16))
    ridge.addLine(to: CGPoint(x: r.minX + r.width * 0.42, y: r.minY + r.height * 0.05))
    ridge.addLine(to: CGPoint(x: r.minX + r.width * 0.68, y: r.minY + r.height * 0.20))
    ridge.addLine(to: CGPoint(x: r.maxX + 20, y: r.minY - 10))
    ridge.closeSubpath()
    ctx.addPath(ridge)
    ctx.fillPath()

    ctx.restoreGState()
}

// Left tile: warm sunrise
drawTile(
    x: cardX + pad,
    top: [color(255, 214, 102), color(255, 160, 84)],
    mid: nil,
    bottom: [color(236, 72, 92), color(196, 44, 104)],
    sun: CGPoint(x: 0.62, y: 0.30), sunColor: color(255, 250, 225, 0.95), mountainColor: color(96, 22, 82, 0.50), sunRadius: 58
)
// Right tile: blue evening
drawTile(
    x: cardX + pad + tileW + gap,
    top: [color(126, 220, 255), color(84, 148, 255)],
    mid: nil,
    bottom: [color(64, 78, 214), color(52, 36, 150)],
    sun: CGPoint(x: 0.36, y: 0.27), sunColor: color(240, 250, 255, 0.95), mountainColor: color(20, 24, 96, 0.55), sunRadius: 46
)

// Dashed cut line in the gap between the two photos
let cutX = cardX + pad + tileW + gap / 2
let cutTop = tileY + 14
let cutBottom = tileY + tileH - 14
ctx.saveGState()
ctx.setStrokeColor(color(17, 78, 190, 0.85))
ctx.setLineWidth(9)
ctx.setLineCap(.round)
ctx.setLineDash(phase: 0, lengths: [20, 26])
ctx.move(to: CGPoint(x: cutX, y: 1024 - cutTop))
ctx.addLine(to: CGPoint(x: cutX, y: 1024 - cutBottom))
ctx.strokePath()
ctx.restoreGState()

ctx.restoreGState() // clip
ctx.restoreGState() // transform + shadow

// Small 2-up badge in the bottom-right corner of the card area: "2×" hint using two rounded bars? Skip text.
// Add a tiny sparkle at top-right of the card for polish
func sparkle(center: CGPoint, radius: CGFloat, color c: CGColor) {
    let path = CGMutablePath()
    for i in 0..<8 {
        let angle = CGFloat(i) * .pi / 4
        let r = i % 2 == 0 ? radius : radius * 0.32
        let p = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
    }
    path.closeSubpath()
    ctx.addPath(path)
    ctx.setFillColor(c)
    ctx.fillPath()
}
sparkle(center: CGPoint(x: 824, y: 1024 - 196), radius: 34, color: color(255, 255, 255, 0.95))
sparkle(center: CGPoint(x: 872, y: 1024 - 256), radius: 15, color: color(255, 255, 255, 0.75))
sparkle(center: CGPoint(x: 206, y: 1024 - 214), radius: 20, color: color(255, 255, 255, 0.85))

let image = ctx.makeImage()!
let outURL = URL(fileURLWithPath: outputPath)
let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
CGImageDestinationFinalize(dest)
print("Ícone escrito em \(outURL.path)")
