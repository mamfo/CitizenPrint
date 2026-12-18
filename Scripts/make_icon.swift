#!/usr/bin/env swift
// Gera o ícone do FotoPrint: o símbolo do website fotoestudio.mamfo.net
// (favicon.svg) — câmara dourada #E7B86A sobre quadrado escuro #1C1917 —
// com o enquadramento de ícone macOS (margem transparente + sombra suave).
//
// Uso:
//   swiftc -O Scripts/make_icon.swift -o build/make_icon
//   ./build/make_icon AppIcon.icns        # gera o .icns completo (iconset + iconutil)
//   ./build/make_icon AppIcon-1024.png    # só o PNG 1024×1024
//
// Desenhado apenas com Core Graphics (sem imagens externas).

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let S: CGFloat = 1024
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

// Coordenadas com origem no canto superior esquerdo (o Core Graphics usa baixo-esquerda).
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: x, y: S - y)
}

func renderIcon() -> CGImage {
    let ctx = CGContext(
        data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    // Corpo arredondado (favicon: rx 16 em 64 → 220 em 880), com margem macOS e sombra
    let margin: CGFloat = 72
    let bodySide: CGFloat = S - margin * 2
    let bodyRect = CGRect(x: margin, y: margin, width: bodySide, height: bodySide)
    let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 220, cornerHeight: 220, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 36, color: color(0x000000, 0.34))
    ctx.addPath(bodyPath)
    ctx.setFillColor(color(0x1C1917))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()

    // Símbolo do favicon.svg em coordenadas 64×64 escaladas para o corpo do ícone
    let unit = bodySide / 64
    let gold = color(0xE7B86A)
    let center = P(margin + 32 * unit, margin + 34 * unit)

    // Anel da objetiva (cx=32, cy=34, r=15, stroke 3)
    let ringRadius = 15 * unit
    ctx.setStrokeColor(gold)
    ctx.setLineWidth(3 * unit)
    ctx.strokeEllipse(in: CGRect(
        x: center.x - ringRadius, y: center.y - ringRadius,
        width: ringRadius * 2, height: ringRadius * 2
    ))

    // Centro da objetiva (r=6)
    let dotRadius = 6 * unit
    ctx.setFillColor(gold)
    ctx.fillEllipse(in: CGRect(
        x: center.x - dotRadius, y: center.y - dotRadius,
        width: dotRadius * 2, height: dotRadius * 2
    ))

    // Corpo superior da câmara: M24 14 h16 l3 6 H21 z
    let hump = CGMutablePath()
    hump.move(to: P(margin + 24 * unit, margin + 14 * unit))
    hump.addLine(to: P(margin + 40 * unit, margin + 14 * unit))
    hump.addLine(to: P(margin + 43 * unit, margin + 20 * unit))
    hump.addLine(to: P(margin + 21 * unit, margin + 20 * unit))
    hump.closeSubpath()
    ctx.addPath(hump)
    ctx.setFillColor(gold)
    ctx.fillPath()

    // Ponto de flash (cx=48, cy=20, r=2.5)
    let flashCenter = P(margin + 48 * unit, margin + 20 * unit)
    let flashRadius = 2.5 * unit
    ctx.fillEllipse(in: CGRect(
        x: flashCenter.x - flashRadius, y: flashCenter.y - flashRadius,
        width: flashRadius * 2, height: flashRadius * 2
    ))

    ctx.restoreGState()
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

func resize(_ image: CGImage, side: Int) -> CGImage {
    let ctx = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
    return ctx.makeImage()!
}

let icon = renderIcon()
let outURL = URL(fileURLWithPath: outputPath)

if outURL.pathExtension.lowercased() == "icns" {
    let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("FotoPrintIcon-\(UUID().uuidString).iconset", isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let variants: [(String, Int)] = [
            ("icon_16x16.png", 16),
            ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32),
            ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128),
            ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256),
            ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512),
            ("icon_512x512@2x.png", 1024)
        ]
        for (name, side) in variants {
            writePNG(resize(icon, side: side), to: tempDir.appendingPathComponent(name))
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        process.arguments = ["-c", "icns", tempDir.path, "-o", outURL.path]
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            fputs("erro: iconutil falhou (código \(process.terminationStatus))\n", stderr)
            exit(1)
        }
        print("Ícone escrito em \(outURL.path)")
    } catch {
        fputs("erro: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
} else {
    writePNG(icon, to: outURL)
    print("Ícone escrito em \(outURL.path)")
}
