#!/usr/bin/env swift
// Gera o ícone da app «FotoPrint Licenças»: uma chave dourada #E7B86A sobre o
// mesmo quadrado escuro #1C1917 do ícone do FotoPrint (website fotoestudio.mamfo.net),
// com o enquadramento de ícone macOS (margem transparente + sombra suave).
//
// Uso:
//   swiftc -O Scripts/make_license_icon.swift -o build/make_license_icon
//   ./build/make_license_icon LicenseManagerApp/Resources/AppIcon.icns
//   ./build/make_license_icon AppIcon-1024.png
//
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

func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: S - y) }
func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: S - y - h, width: w, height: h)
}

func renderIcon() -> CGImage {
    let ctx = CGContext(
        data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    let margin: CGFloat = 72
    let bodySide: CGFloat = S - margin * 2
    let bodyPath = CGPath(roundedRect: R(margin, margin, bodySide, bodySide), cornerWidth: 220, cornerHeight: 220, transform: nil)

    // Corpo escuro com sombra suave (igual ao ícone do FotoPrint)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 36, color: color(0x000000, 0.34))
    ctx.addPath(bodyPath)
    ctx.setFillColor(color(0x1C1917))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()

    let gold = color(0xE7B86A)
    let dark = color(0x1C1917)

    // Cabo da chave (haste horizontal com ponta arredondada), do arco até à direita
    let shaft = CGPath(roundedRect: R(330, 448, 500, 84), cornerWidth: 42, cornerHeight: 42, transform: nil)
    ctx.addPath(shaft)
    ctx.setFillColor(gold)
    ctx.fillPath()

    // Dentes da chave (para baixo, junto à ponta)
    let tooth1 = CGPath(roundedRect: R(646, 516, 56, 126), cornerWidth: 12, cornerHeight: 12, transform: nil)
    ctx.addPath(tooth1)
    ctx.fillPath()
    let tooth2 = CGPath(roundedRect: R(740, 516, 56, 156), cornerWidth: 12, cornerHeight: 12, transform: nil)
    ctx.addPath(tooth2)
    ctx.fillPath()

    // Arco da chave (à esquerda)
    let bowCenter = P(330, 490)
    let bowRadius: CGFloat = 145
    ctx.setFillColor(gold)
    ctx.fillEllipse(in: CGRect(x: bowCenter.x - bowRadius, y: bowCenter.y - bowRadius, width: bowRadius * 2, height: bowRadius * 2))

    // Buraco do arco
    let holeRadius: CGFloat = 60
    ctx.setFillColor(dark)
    ctx.fillEllipse(in: CGRect(x: bowCenter.x - holeRadius, y: bowCenter.y - holeRadius, width: holeRadius * 2, height: holeRadius * 2))

    // Pequena objetiva dourada dentro do buraco (ligação visual à câmara do FotoPrint)
    let dotRadius: CGFloat = 19
    ctx.setFillColor(gold)
    ctx.fillEllipse(in: CGRect(x: bowCenter.x - dotRadius, y: bowCenter.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2))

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
        .appendingPathComponent("FotoPrintLicencasIcon-\(UUID().uuidString).iconset", isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let variants: [(String, Int)] = [
            ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
        ]
        for (name, side) in variants {
            writePNG(resize(icon, side: side), to: tempDir.appendingPathComponent(name))
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        process.arguments = ["-c", "icns", tempDir.path, "-o", outURL.path]
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { exit(1) }
        print("Ícone escrito em \(outURL.path)")
    } catch {
        fputs("erro: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
} else {
    writePNG(icon, to: outURL)
    print("Ícone escrito em \(outURL.path)")
}
