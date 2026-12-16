#!/usr/bin/env swift
// Gera o ícone da app com a marca mamfo.net (1024×1024 PNG).
// Uso: swiftc -O Scripts/make_icon.swift -o build/make_icon && ./build/make_icon AppIcon-1024.png
//
// Reproduz o símbolo da marca mamfo.net (assets/img/logo-mark.svg do site):
// quadrado arredondado com gradiente #2E6BFF → #0B3FC0 → #FF6A00, brilho superior
// e o "M" branco (viewBox 64: M18 45 V22 L32 37 L46 22 V45, traço 7, extremidades redondas).

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let size = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        colorSpace: cs,
        components: [
            CGFloat((hex >> 16) & 0xFF) / 255,
            CGFloat((hex >> 8) & 0xFF) / 255,
            CGFloat(hex & 0xFF) / 255,
            alpha
        ]
    )!
}

let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

// Core Graphics tem origem em baixo à esquerda; pensamos em coordenadas com origem no topo.
func rectTL(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: CGFloat(size) - y - h, width: w, height: h)
}

// MARK: Corpo do ícone (quadrado arredondado ao estilo macOS, com margem transparente)

let margin: CGFloat = 72
let bodySide: CGFloat = CGFloat(size) - margin * 2      // 880
let body = rectTL(margin, margin, bodySide, bodySide)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 200, cornerHeight: 200, transform: nil)

// Sombra suave por baixo do corpo
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 36, color: color(0x0B2E6B, 0.35))
ctx.addPath(bodyPath)
ctx.setFillColor(color(0x0B3FC0))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()

// Gradiente da marca: azul → azul profundo → laranja, do canto superior esquerdo ao inferior direito
let gradient = CGGradient(
    colorsSpace: cs,
    colors: [color(0x2E6BFF), color(0x0B3FC0), color(0xFF6A00)] as CFArray,
    locations: [0, 0.5, 1]
)!
ctx.drawLinearGradient(
    gradient,
    start: CGPoint(x: body.minX, y: body.maxY),
    end: CGPoint(x: body.maxX, y: body.minY),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
)

// Brilho superior (gloss) como no logótipo: branco 35 % no topo → transparente aos 55 %
let gloss = CGGradient(
    colorsSpace: cs,
    colors: [color(0xFFFFFF, 0.35), color(0xFFFFFF, 0.0)] as CFArray,
    locations: [0, 1]
)!
ctx.drawLinearGradient(
    gloss,
    start: CGPoint(x: body.minX, y: body.maxY),
    end: CGPoint(x: body.minX, y: body.maxY - body.height * 0.55),
    options: [.drawsAfterEndLocation]
)

// "M" branco: coordenadas do viewBox 64×64 (retângulo da marca em 2..62)
let scale = bodySide / 60
func brandPoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    let px = body.minX + (x - 2) * scale
    let pyFromTop = margin + (y - 2) * scale
    return CGPoint(x: px, y: CGFloat(size) - pyFromTop)
}

let mark = CGMutablePath()
mark.move(to: brandPoint(18, 45))
mark.addLine(to: brandPoint(18, 22))
mark.addLine(to: brandPoint(32, 37))
mark.addLine(to: brandPoint(46, 22))
mark.addLine(to: brandPoint(46, 45))

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: color(0x061A66, 0.35))
ctx.addPath(mark)
ctx.setStrokeColor(color(0xFFFFFF))
ctx.setLineWidth(7 * scale)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.strokePath()
ctx.restoreGState()

ctx.restoreGState() // fim do clip

let image = ctx.makeImage()!
let outURL = URL(fileURLWithPath: outputPath)
let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
CGImageDestinationFinalize(dest)
print("Ícone mamfo.net escrito em \(outURL.path)")
