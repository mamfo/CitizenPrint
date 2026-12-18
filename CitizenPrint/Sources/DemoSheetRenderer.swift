import Foundation
import CoreGraphics
import CoreText

/// Fotografia numerada pronta a desenhar numa folha demo.
struct DemoSheetItem {
    let number: Int
    let image: CGImage
}

/// Referência leve (número + ficheiro) usada no ecrã de impressão; a imagem é carregada
/// apenas quando a página é desenhada.
struct DemoPhotoReference: Equatable {
    let number: Int
    let url: URL
}

/// Desenha a «folha demo» em 15×20 cm na horizontal (página 8×6″): 9 miniaturas por folha
/// (3 colunas × 3 linhas), com o número da fotografia bem visível por baixo de cada uma.
enum DemoSheetRenderer {

    static let itemsPerSheet = 9
    static let columns = 3
    static let rows = 3
    static let pageWidthPt: CGFloat = 8 * 72
    static let pageHeightPt: CGFloat = 6 * 72

    static let margin: CGFloat = 20
    static let headerBaselinePt: CGFloat = 22
    static let headerDividerYPt: CGFloat = 28
    static let gridTopPt: CGFloat = 36
    static let gridBottomMarginPt: CGFloat = 14
    static let columnGapPt: CGFloat = 12
    static let rowGapPt: CGFloat = 8
    static let labelAreaPt: CGFloat = 23

    /// Número de folhas necessárias para `itemCount` miniaturas (9 por folha).
    static func sheetCount(for itemCount: Int) -> Int {
        guard itemCount > 0 else { return 0 }
        return (itemCount + itemsPerSheet - 1) / itemsPerSheet
    }

    /// Divide os itens em páginas de 8 miniaturas.
    static func paginate<T>(_ items: [T]) -> [[T]] {
        guard !items.isEmpty else { return [] }
        return stride(from: 0, to: items.count, by: itemsPerSheet).map { start in
            Array(items[start..<min(start + itemsPerSheet, items.count)])
        }
    }

    // MARK: Geometria (coordenadas em pontos, origem no canto superior esquerdo)

    static func cellRect(forIndex index: Int) -> CGRect {
        let width = pageWidthPt - margin * 2
        let height = pageHeightPt - gridBottomMarginPt - gridTopPt
        let cellW = (width - columnGapPt * CGFloat(columns - 1)) / CGFloat(columns)
        let cellH = (height - rowGapPt * CGFloat(rows - 1)) / CGFloat(rows)
        let col = index % columns
        let row = index / columns
        return CGRect(
            x: margin + CGFloat(col) * (cellW + columnGapPt),
            y: gridTopPt + CGFloat(row) * (cellH + rowGapPt),
            width: cellW,
            height: cellH
        )
    }

    static func imageAreaRect(forIndex index: Int) -> CGRect {
        let cell = cellRect(forIndex: index)
        return CGRect(
            x: cell.minX + 6,
            y: cell.minY + 2,
            width: cell.width - 12,
            height: cell.height - labelAreaPt - 2
        )
    }

    static func fittedImageRect(imageSize: CGSize, in area: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return area }
        let scale = min(area.width / imageSize.width, area.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: area.midX - w / 2, y: area.midY - h / 2, width: w, height: h)
    }

    static func labelCenter(forIndex index: Int) -> CGPoint {
        let cell = cellRect(forIndex: index)
        return CGPoint(x: cell.midX, y: cell.maxY - 10)
    }

    // MARK: Desenho

    private static func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        return CGColor(
            colorSpace: space,
            components: [
                CGFloat((hex >> 16) & 0xFF) / 255,
                CGFloat((hex >> 8) & 0xFF) / 255,
                CGFloat(hex & 0xFF) / 255,
                alpha
            ]
        )!
    }

    private static func makeLine(_ text: String, fontName: String, size: CGFloat, scale: CGFloat, color: CGColor) -> CTLine {
        let font = CTFontCreateWithName(fontName as CFString, size * scale, nil)
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    }

    private static func lineWidth(_ line: CTLine) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    private static func truncatedText(_ text: String, fontName: String, size: CGFloat, scale: CGFloat, maxWidthPixels: CGFloat) -> String {
        let color = color(0x000000)
        func width(_ string: String) -> CGFloat {
            lineWidth(makeLine(string, fontName: fontName, size: size, scale: scale, color: color))
        }
        guard width(text) > maxWidthPixels else { return text }
        var candidate = text
        while candidate.count > 1 {
            candidate.removeLast()
            let withEllipsis = candidate + "…"
            if width(withEllipsis) <= maxWidthPixels { return withEllipsis }
        }
        return "…"
    }

    private static func drawLine(_ line: CTLine, x: CGFloat, baselineCG: CGFloat, in ctx: CGContext) {
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: x, y: baselineCG)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    /// Desenha uma página (até 9 miniaturas) da folha demo.
    /// - Parameters:
    ///   - items: miniaturas da página (máximo 9; as restantes células ficam em branco).
    ///   - pageIndex: índice 0-based da página.
    ///   - pageCount: total de páginas (para o cabeçalho «Folha X de N»).
    ///   - eventName: nome do evento activo, mostrado no cabeçalho (opcional).
    ///   - dpi: resolução de desenho (600 dpi para impressão na CY-02).
    static func render(
        items: [DemoSheetItem],
        pageIndex: Int,
        pageCount: Int,
        eventName: String?,
        dpi: CGFloat = PaperMetrics.printDPI
    ) -> CGImage? {
        guard pageCount > 0, pageIndex >= 0, pageIndex < pageCount else { return nil }
        let scale = dpi / 72
        let pixelW = Int((pageWidthPt * scale).rounded())
        let pixelH = Int((pageHeightPt * scale).rounded())
        guard pixelW > 0, pixelH > 0 else { return nil }

        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil, width: pixelW, height: pixelH,
            bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        let pageH = CGFloat(pixelH)
        let white = color(0xFFFFFF)
        let navy = color(0x0B2E6B)
        let muted = color(0x5C6B85)
        let divider = color(0xD7E0F0)
        let border = color(0xB9C7E0, 0.9)
        let pill = color(0x0B3FC0)

        func rectTL(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: x * scale, y: pageH - (y + h) * scale, width: w * scale, height: h * scale)
        }
        func baselineCG(fromTop y: CGFloat) -> CGFloat {
            pageH - y * scale
        }

        // Fundo branco (papel fotográfico)
        ctx.setFillColor(white)
        ctx.fill(CGRect(x: 0, y: 0, width: pixelW, height: pixelH))

        // Cabeçalho: nome do evento / folha demo à esquerda, «Folha X de N» à direita
        let namePart = eventName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let leftText = namePart.isEmpty ? "FOLHA DEMO" : "FOLHA DEMO · \(namePart)"
        let maxLeftWidth = (pageWidthPt - margin * 2 - 74) * scale
        let leftFitted = truncatedText(leftText, fontName: "HelveticaNeue-Bold", size: 10.5, scale: scale, maxWidthPixels: maxLeftWidth)
        let leftLine = makeLine(leftFitted, fontName: "HelveticaNeue-Bold", size: 10.5, scale: scale, color: navy)
        drawLine(leftLine, x: margin * scale, baselineCG: baselineCG(fromTop: headerBaselinePt), in: ctx)

        let rightText = "Folha \(pageIndex + 1) de \(pageCount)"
        let rightLine = makeLine(rightText, fontName: "HelveticaNeue-Medium", size: 9.5, scale: scale, color: muted)
        let rightX = (pageWidthPt - margin) * scale - lineWidth(rightLine)
        drawLine(rightLine, x: rightX, baselineCG: baselineCG(fromTop: headerBaselinePt), in: ctx)

        // Linha fina por baixo do cabeçalho
        ctx.setFillColor(divider)
        ctx.fill(rectTL(margin, headerDividerYPt, pageWidthPt - margin * 2, 0.7))

        // 9 miniaturas: 3 colunas × 3 linhas
        for index in 0..<itemsPerSheet where index < items.count {
            let item = items[index]
            let area = imageAreaRect(forIndex: index)
            let fitted = fittedImageRect(imageSize: CGSize(width: item.image.width, height: item.image.height), in: area)
            let drawRect = rectTL(fitted.minX, fitted.minY, fitted.width, fitted.height)

            // Miniatura com sombra suave e contorno discreto
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -1.8 * scale), blur: 5 * scale, color: color(0x0B2E6B, 0.22))
            ctx.interpolationQuality = .high
            ctx.draw(item.image, in: drawRect)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.setStrokeColor(border)
            ctx.setLineWidth(max(1, 0.8 * scale))
            ctx.stroke(drawRect.insetBy(dx: -0.4 * scale, dy: -0.4 * scale))
            ctx.restoreGState()

            // Etiqueta com o número da fotografia (pílula azul, número branco)
            let label = String(item.number)
            let line = makeLine(label, fontName: "HelveticaNeue-Bold", size: 14, scale: scale, color: white)
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            let textWidth = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
            let pillWpt = max(38, textWidth / scale + 18)
            let pillHpt: CGFloat = 19
            let center = labelCenter(forIndex: index)
            let pillRect = rectTL(center.x - pillWpt / 2, center.y - pillHpt / 2, pillWpt, pillHpt)
            let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillHpt / 2 * scale, cornerHeight: pillHpt / 2 * scale, transform: nil)
            ctx.saveGState()
            ctx.addPath(pillPath)
            ctx.setFillColor(pill)
            ctx.fillPath()
            ctx.restoreGState()

            let centerCG = CGPoint(x: center.x * scale, y: pageH - center.y * scale)
            let baseline = centerCG.y - (ascent - descent) / 2
            drawLine(line, x: centerCG.x - textWidth / 2, baselineCG: baseline, in: ctx)
        }

        return ctx.makeImage()
    }
}
