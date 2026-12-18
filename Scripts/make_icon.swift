#!/usr/bin/env swift
// Gera o ícone do CitizenPrint: uma folha 15×20 cm com duas fotografias 10×15 cm
// (lado a lado, com a linha tracejada de corte) a sair da ranhura de uma impressora
// fotográfica, sobre o gradiente azul → laranja da marca mamfo.net.
//
// Uso:
//   swiftc -O Scripts/make_icon.swift -o build/make_icon
//   ./build/make_icon AppIcon.icns        # gera o .icns completo (iconset + iconutil)
//   ./build/make_icon AppIcon-1024.png    # só o PNG 1024×1024
//
// O ícone é desenhado apenas com Core Graphics (sem imagens externas), para ser
// reproduzível em qualquer Mac com Command Line Tools.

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
func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: S - y - h, width: w, height: h)
}
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: x, y: S - y)
}
func roundedPath(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
    CGPath(roundedRect: R(x, y, w, h), cornerWidth: r, cornerHeight: r, transform: nil)
}

func linearGradient(_ stops: [(UInt32, CGFloat, CGFloat)], count: Int) -> CGGradient {
    let colors = stops.map { color($0.0, $0.1) }
    let locations = stops.map { $0.2 }
    return CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locations)!
}

func fillPath(_ ctx: CGContext, _ path: CGPath, gradient: CGGradient,
              from: CGPoint, to: CGPoint, options: CGGradientDrawingOptions = [.drawsBeforeStartLocation, .drawsAfterEndLocation]) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    ctx.drawLinearGradient(gradient, start: from, end: to, options: options)
    ctx.restoreGState()
}

func fillPath(_ ctx: CGContext, _ path: CGPath, color: CGColor) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setFillColor(color)
    ctx.fillPath()
    ctx.restoreGState()
}

func fillCircle(_ ctx: CGContext, centerTL: CGPoint, radius: CGFloat, color: CGColor) {
    let c = P(centerTL.x, centerTL.y)
    ctx.saveGState()
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2))
    ctx.restoreGState()
}

func radialGlow(_ ctx: CGContext, centerTL: CGPoint, radius: CGFloat, color start: CGColor, mid: CGColor? = nil, endAlpha: CGFloat = 0) {
    let center = P(centerTL.x, centerTL.y)
    let colors: [CGColor]
    let locations: [CGFloat]
    if let mid = mid {
        colors = [start, mid, color(0xFFFFFF, endAlpha)]
        locations = [0, 0.5, 1]
    } else {
        colors = [start, color(0xFFFFFF, endAlpha)]
        locations = [0, 1]
    }
    let gradient = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locations)!
    ctx.drawRadialGradient(
        gradient,
        startCenter: center, startRadius: 0,
        endCenter: center, endRadius: radius,
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
}

// MARK: - Cenas das duas fotografias

enum PhotoScene {
    case sunset
    case coast
}

func drawPhoto(_ ctx: CGContext, rect: CGRect, scene: PhotoScene) {
    let radius: CGFloat = 14
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    let x0 = rect.minX
    let y0 = S - rect.maxY
    let x1 = rect.maxX
    let y1 = S - rect.minY

    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()

    switch scene {
    case .sunset:
        // Céu de fim de tarde
        let sky = linearGradient([
            (0xFFE89A, 1, 0.00),
            (0xFFC15A, 1, 0.24),
            (0xFF8A4C, 1, 0.48),
            (0xF0507A, 1, 0.72),
            (0x6E2C82, 1, 1.00)
        ], count: 5)
        ctx.drawLinearGradient(sky, start: P(0, y0), end: P(0, y1), options: [])

        // Sol com brilho
        radialGlow(ctx, centerTL: CGPoint(x: x0 + 198, y: y0 + 86), radius: 160,
                   color: color(0xFFF3B0, 0.75), mid: color(0xFFCF6E, 0.22))
        fillCircle(ctx, centerTL: CGPoint(x: x0 + 198, y: y0 + 86), radius: 54, color: color(0xFFF9E3))

        // Nuvens finas
        let cloud1 = roundedPath(x0 + 22, y0 + 126, 124, 12, 6)
        fillPath(ctx, cloud1, color: color(0xFFF0D2, 0.34))
        let cloud2 = roundedPath(x0 + 122, y0 + 148, 124, 11, 5.5)
        fillPath(ctx, cloud2, color: color(0xFFE3C1, 0.28))
        let cloud3 = roundedPath(x0 + 52, y0 + 170, 76, 9, 4.5)
        fillPath(ctx, cloud3, color: color(0xFFD9B3, 0.22))

        // Aves
        ctx.saveGState()
        ctx.setStrokeColor(color(0xFFF5DC, 0.72))
        ctx.setLineWidth(4)
        ctx.setLineCap(.round)
        for (bx, by) in [(x0 + 86, y0 + 92), (x0 + 113, y0 + 78)] {
            ctx.move(to: P(bx - 10, by + 5))
            ctx.addQuadCurve(to: P(bx, by - 2), control: P(bx - 4, by - 5))
            ctx.addQuadCurve(to: P(bx + 10, by + 5), control: P(bx + 4, by - 5))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Serra ao fundo
        let back = CGMutablePath()
        back.move(to: P(x0, y0 + 300))
        back.addLine(to: P(x0 + 82, y0 + 226))
        back.addLine(to: P(x0 + 148, y0 + 277))
        back.addLine(to: P(x0 + 220, y0 + 204))
        back.addLine(to: P(x1, y0 + 292))
        back.addLine(to: P(x1, y1))
        back.addLine(to: P(x0, y1))
        back.closeSubpath()
        fillPath(ctx, back, gradient: linearGradient([
            (0xA8407B, 1, 0.0), (0x6E2B72, 1, 1.0)
        ], count: 2), from: P(0, y0 + 200), to: P(0, y1))

        // Serra intermédia
        let mid = CGMutablePath()
        mid.move(to: P(x0, y0 + 356))
        mid.addLine(to: P(x0 + 66, y0 + 296))
        mid.addLine(to: P(x0 + 136, y0 + 340))
        mid.addLine(to: P(x0 + 196, y0 + 282))
        mid.addLine(to: P(x1, y0 + 352))
        mid.addLine(to: P(x1, y1))
        mid.addLine(to: P(x0, y1))
        mid.closeSubpath()
        fillPath(ctx, mid, gradient: linearGradient([
            (0x5B246C, 1, 0.0), (0x32154E, 1, 1.0)
        ], count: 2), from: P(0, y0 + 280), to: P(0, y1))

        // Colina em primeiro plano
        let front = CGMutablePath()
        front.move(to: P(x0, y0 + 390))
        front.addQuadCurve(to: P(x1, y0 + 364), control: P(x0 + 146, y0 + 348))
        front.addLine(to: P(x1, y1))
        front.addLine(to: P(x0, y1))
        front.closeSubpath()
        fillPath(ctx, front, gradient: linearGradient([
            (0x261345, 1, 0.0), (0x180B30, 1, 1.0)
        ], count: 2), from: P(0, y0 + 350), to: P(0, y1))

    case .coast:
        // Céu de dia
        let sky = linearGradient([
            (0xA4EDFF, 1, 0.00),
            (0x5CCBFF, 1, 0.30),
            (0x2B86F0, 1, 0.62),
            (0x1745AE, 1, 1.00)
        ], count: 4)
        ctx.drawLinearGradient(sky, start: P(0, y0), end: P(0, y1), options: [])

        // Sol e brilho
        radialGlow(ctx, centerTL: CGPoint(x: x0 + 80, y: y0 + 84), radius: 135,
                   color: color(0xFFF6C4, 0.65), mid: color(0xFFE28A, 0.16))
        fillCircle(ctx, centerTL: CGPoint(x: x0 + 80, y: y0 + 84), radius: 42, color: color(0xFFFBE2))

        // Nuvens
        let cloud1 = roundedPath(x0 + 108, y0 + 92, 118, 14, 7)
        fillPath(ctx, cloud1, color: color(0xFFFFFF, 0.50))
        let cloud2 = roundedPath(x0 + 154, y0 + 116, 108, 11, 5.5)
        fillPath(ctx, cloud2, color: color(0xFFFFFF, 0.38))
        let cloud3 = roundedPath(x0 + 34, y0 + 142, 86, 10, 5)
        fillPath(ctx, cloud3, color: color(0xFFFFFF, 0.30))

        // Montanhas/colinas verde-água
        let back = CGMutablePath()
        back.move(to: P(x0, y0 + 272))
        back.addLine(to: P(x0 + 74, y0 + 216))
        back.addLine(to: P(x0 + 136, y0 + 256))
        back.addLine(to: P(x0 + 220, y0 + 192))
        back.addLine(to: P(x1, y0 + 258))
        back.addLine(to: P(x1, y1))
        back.addLine(to: P(x0, y1))
        back.closeSubpath()
        fillPath(ctx, back, gradient: linearGradient([
            (0x43C6B2, 1, 0.0), (0x1F8D9C, 1, 1.0)
        ], count: 2), from: P(0, y0 + 190), to: P(0, y1))

        // Faixa de névoa
        let mist = roundedPath(x0 + 20, y0 + 300, 246, 12, 6)
        fillPath(ctx, mist, color: color(0xDFFFF9, 0.18))

        let mid = CGMutablePath()
        mid.move(to: P(x0, y0 + 338))
        mid.addLine(to: P(x0 + 82, y0 + 286))
        mid.addLine(to: P(x0 + 154, y0 + 324))
        mid.addLine(to: P(x0 + 224, y0 + 272))
        mid.addLine(to: P(x1, y0 + 336))
        mid.addLine(to: P(x1, y1))
        mid.addLine(to: P(x0, y1))
        mid.closeSubpath()
        fillPath(ctx, mid, gradient: linearGradient([
            (0x188591, 1, 0.0), (0x0F6572, 1, 1.0)
        ], count: 2), from: P(0, y0 + 270), to: P(0, y1))

        let front = CGMutablePath()
        front.move(to: P(x0, y0 + 386))
        front.addQuadCurve(to: P(x1, y0 + 358), control: P(x0 + 150, y0 + 342))
        front.addLine(to: P(x1, y1))
        front.addLine(to: P(x0, y1))
        front.closeSubpath()
        fillPath(ctx, front, gradient: linearGradient([
            (0x0C4660, 1, 0.0), (0x082A48, 1, 1.0)
        ], count: 2), from: P(0, y0 + 340), to: P(0, y1))
    }

    // Brilho diagonal suave sobre a fotografia
    ctx.saveGState()
    let shine = CGMutablePath()
    shine.move(to: P(x0, y0))
    shine.addLine(to: P(x0 + 150, y0))
    shine.addLine(to: P(x0 + 48, y1))
    shine.addLine(to: P(x0, y1))
    shine.closeSubpath()
    ctx.addPath(shine)
    ctx.setFillColor(color(0xFFFFFF, 0.08))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.restoreGState()

    // Contorno discreto da fotografia
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(color(0x0B2E6B, 0.20))
    ctx.setLineWidth(2.5)
    ctx.strokePath()
    ctx.restoreGState()
}

// MARK: - Desenho do ícone

func renderIcon() -> CGImage {
    let ctx = CGContext(
        data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    let margin: CGFloat = 72
    let bodySide = S - margin * 2
    let bodyPath = roundedPath(margin, margin, bodySide, bodySide, 200)

    // Corpo arredondado com sombra
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 38, color: color(0x061A4A, 0.38))
    ctx.addPath(bodyPath)
    ctx.setFillColor(color(0x0B3FC0))
    ctx.fillPath()
    ctx.restoreGState()

    // Fundo: gradiente da marca azul → azul profundo com brilho laranja no canto inferior direito
    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()

    let base = linearGradient([
        (0x4E96FF, 1, 0.00),
        (0x2461F0, 1, 0.46),
        (0x0B319F, 1, 1.00)
    ], count: 3)
    ctx.drawLinearGradient(base, start: P(190, 96), end: P(860, 950), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

    radialGlow(ctx, centerTL: CGPoint(x: 214, y: 146), radius: 470,
               color: color(0xBBDCFF, 0.46), mid: color(0x6FA9FF, 0.15))
    radialGlow(ctx, centerTL: CGPoint(x: 868, y: 902), radius: 560,
               color: color(0xFF7A1A, 0.88), mid: color(0xFF6A00, 0.36))

    // Brilho superior
    let gloss = linearGradient([
        (0xFFFFFF, 0.22, 0.0),
        (0xFFFFFF, 0.00, 1.0)
    ], count: 2)
    ctx.drawLinearGradient(gloss, start: P(0, margin), end: P(0, margin + 340), options: [.drawsAfterEndLocation])
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()

    // MARK: Impressora (corpo base + ranhura)

    let bodyGradient = linearGradient([
        (0x2D519F, 1, 0.00),
        (0x17316E, 1, 0.42),
        (0x0A1838, 1, 1.00)
    ], count: 3)
    let printerX: CGFloat = 116
    let printerY: CGFloat = 632
    let printerW: CGFloat = 792
    let printerH: CGFloat = 194
    let printerRadius: CGFloat = 50
    let printerPath = roundedPath(printerX, printerY, printerW, printerH, printerRadius)

    // Sombra da impressora
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: color(0x020A1E, 0.50))
    ctx.addPath(printerPath)
    ctx.setFillColor(color(0x0A1838))
    ctx.fillPath()
    ctx.restoreGState()

    fillPath(ctx, printerPath, gradient: bodyGradient, from: P(0, printerY), to: P(0, printerY + printerH))

    // Ranhura escura de saída do papel (deixa só uma fenda escura dos dois lados da folha)
    let slotPath = roundedPath(162, 652, 700, 32, 14)
    fillPath(ctx, slotPath, gradient: linearGradient([
        (0x02060F, 1, 0.0), (0x0A1B3B, 1, 1.0)
    ], count: 2), from: P(0, 652), to: P(0, 684))

    // MARK: Folha 15×20 cm com as duas fotografias 10×15 cm

    let sheetPath = roundedPath(188, 188, 648, 486, 26)

    // Sombra da folha (sobre o fundo, a ranhura e a impressora)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 36, color: color(0x04122F, 0.46))
    ctx.addPath(sheetPath)
    ctx.setFillColor(color(0xFFFFFF))
    ctx.fillPath()
    ctx.restoreGState()

    fillPath(ctx, sheetPath, gradient: linearGradient([
        (0xFFFFFF, 1, 0.0), (0xF2F6FF, 1, 1.0)
    ], count: 2), from: P(0, 188), to: P(0, 674))

    // As duas fotografias 10×15 cm lado a lado (proporção 2:3)
    let photoW: CGFloat = 286
    let photoH: CGFloat = 429
    let photoY: CGFloat = 216
    let leftPhoto = R(214, photoY, photoW, photoH)
    let rightPhoto = R(524, photoY, photoW, photoH)
    drawPhoto(ctx, rect: leftPhoto, scene: .sunset)
    drawPhoto(ctx, rect: rightPhoto, scene: .coast)

    // Linha tracejada laranja de corte entre as duas fotografias (só guia visual)
    ctx.saveGState()
    ctx.setStrokeColor(color(0xFF6A00))
    ctx.setLineWidth(7)
    ctx.setLineCap(.round)
    ctx.setLineDash(phase: 0, lengths: [18, 17])
    ctx.move(to: P(512, 202))
    ctx.addLine(to: P(512, 658))
    ctx.strokePath()
    ctx.restoreGState()

    // Sombra suave na base da folha, junto à ranhura
    ctx.saveGState()
    ctx.addPath(sheetPath)
    ctx.clip()
    let sheetShade = linearGradient([
        (0x000000, 0.00, 0.0),
        (0x000000, 0.22, 1.0)
    ], count: 2)
    ctx.drawLinearGradient(sheetShade, start: P(0, 612), end: P(0, 674), options: [])
    ctx.restoreGState()

    // Lábio frontal da impressora (cobre a base da folha, como se estivesse a sair da ranhura)
    ctx.saveGState()
    ctx.addPath(printerPath)
    ctx.clip()
    ctx.clip(to: R(printerX, 668, printerW, printerH - 34))
    ctx.drawLinearGradient(bodyGradient, start: P(0, printerY), end: P(0, printerY + printerH),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()

    // Brilho na aresta do lábio
    ctx.saveGState()
    ctx.setStrokeColor(color(0xB9D4FF, 0.26))
    ctx.setLineWidth(2.5)
    ctx.move(to: P(printerX + 8, 668))
    ctx.addLine(to: P(printerX + printerW - 8, 668))
    ctx.strokePath()
    ctx.restoreGState()

    // Pequeno "M" da marca mamfo.net na frente da impressora
    let mScale: CGFloat = 1.02
    let mCenter = CGPoint(x: 238, y: 748)
    func mPoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        P(mCenter.x + (x - 32) * mScale, mCenter.y + (y - 33.5) * mScale)
    }
    ctx.saveGState()
    let mark = CGMutablePath()
    mark.move(to: mPoint(18, 45))
    mark.addLine(to: mPoint(18, 22))
    mark.addLine(to: mPoint(32, 37))
    mark.addLine(to: mPoint(46, 22))
    mark.addLine(to: mPoint(46, 45))
    ctx.addPath(mark)
    ctx.setStrokeColor(color(0xDCE9FF, 0.62))
    ctx.setLineWidth(7 * mScale)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Luz de estado laranja (marca)
    radialGlow(ctx, centerTL: CGPoint(x: 842, y: 748), radius: 42, color: color(0xFF8A2A, 0.45))
    fillCircle(ctx, centerTL: CGPoint(x: 842, y: 748), radius: 12.5, color: color(0xFF7A1A))
    fillCircle(ctx, centerTL: CGPoint(x: 838.5, y: 744.5), radius: 4, color: color(0xFFE2B0, 0.85))

    // Contorno interior subtil do corpo do ícone
    ctx.addPath(bodyPath)
    ctx.setStrokeColor(color(0xFFFFFF, 0.16))
    ctx.setLineWidth(3)
    ctx.strokePath()

    ctx.restoreGState() // fim do clip do corpo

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
        .appendingPathComponent("CitizenPrintIcon-\(UUID().uuidString).iconset", isDirectory: true)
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
