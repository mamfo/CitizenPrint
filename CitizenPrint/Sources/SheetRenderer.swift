import Foundation
import CoreGraphics

/// Physical dimensions and rendering presets for the Citizen CY-02 media.
enum PaperMetrics {
    static let pointsPerInch: CGFloat = 72
    /// 6″ = 152.4 mm (width of the roll — shared by 10×15 cm and 15×20 cm prints).
    static let paperWidthPt: CGFloat = 6 * 72
    /// 8″ = 203.2 mm (cut length of a 15×20 cm photo).
    static let paperHeightPt: CGFloat = 8 * 72
    /// 4″ = 101.6 mm (cut length of an individual 10×15 cm photo).
    static let photoPageWidthPt: CGFloat = 4 * 72
    /// 6″ = 152.4 mm (width of an individual 10×15 cm photo).
    static let photoPageHeightPt: CGFloat = 6 * 72

    /// Resolution used for the interactive previews (8″ → 1600 px, 6″ → 1200 px, 4″ → 800 px).
    static let previewDPI: CGFloat = 200
    /// Resolution used for printing. 600 dpi keeps detail for the CY-02 high-quality mode
    /// (300 × 600 dpi) while being downsampled by the driver in high-speed mode.
    static let printDPI: CGFloat = 600
    /// Resolution used for PDF export.
    static let exportDPI: CGFloat = 600
    /// Longest side of source images loaded for printing (pixels).
    static let maxSourcePixel: Int = 4800

    static let mmPerInch: CGFloat = 25.4

    /// Page orientation of a 15×20 cm sheet for the print system.
    static func pageOrientation(for layout: SheetLayout) -> PageOrientation {
        layout.isLandscape ? .landscape : .portrait
    }

    /// Size in PostScript points of the oriented 15×20 cm page (6×8″ or 8×6″).
    static func pagePoints(for orientation: PageOrientation) -> CGSize {
        switch orientation {
        case .landscape: return CGSize(width: 8 * pointsPerInch, height: 6 * pointsPerInch)
        case .portrait: return CGSize(width: 6 * pointsPerInch, height: 8 * pointsPerInch)
        }
    }

    /// Size in PostScript points of the oriented 4×6″ page used for individual 10×15 cm photos.
    static func photoPagePoints(for orientation: PageOrientation) -> CGSize {
        switch orientation {
        case .landscape: return CGSize(width: 6 * pointsPerInch, height: 4 * pointsPerInch)
        case .portrait: return CGSize(width: 4 * pointsPerInch, height: 6 * pointsPerInch)
        }
    }
}

/// Draws the virtual 15×20 cm sheets shown in the previews and the individual pages that are
/// sent to the printer (each 10×15 cm photo on its own 4×6″ page so the CY-02 cuts it).
/// All drawing happens in Core Graphics coordinates (origin bottom-left, y up).
enum SheetRenderer {

    // MARK: Sizes

    /// Pixel size of a virtual sheet in its upright orientation.
    static func uprightPixelSize(_ layout: SheetLayout, dpi: CGFloat) -> CGSize {
        let s = layout.uprightSizeInches
        return CGSize(width: s.width * dpi, height: s.height * dpi)
    }

    /// Pixel size of one printed page in its upright orientation.
    static func uprightPixelSize(_ layout: PrintPageLayout, dpi: CGFloat) -> CGSize {
        let s = layout.uprightSizeInches
        return CGSize(width: s.width * dpi, height: s.height * dpi)
    }

    /// Pixel size of a 6×8″ physical page in the given orientation.
    static func pagePixelSize(_ orientation: PageOrientation, dpi: CGFloat) -> CGSize {
        let s = PaperMetrics.pagePoints(for: orientation)
        return CGSize(width: s.width / PaperMetrics.pointsPerInch * dpi,
                      height: s.height / PaperMetrics.pointsPerInch * dpi)
    }

    /// Pixel size of a 4×6″ physical page in the given orientation.
    static func photoPagePixelSize(_ orientation: PageOrientation, dpi: CGFloat) -> CGSize {
        let s = PaperMetrics.photoPagePoints(for: orientation)
        return CGSize(width: s.width / PaperMetrics.pointsPerInch * dpi,
                      height: s.height / PaperMetrics.pointsPerInch * dpi)
    }

    // MARK: Virtual sheets (preview / tests)

    /// Renders a virtual 15×20 cm sheet the way the user sees it: 8×6″ for side-by-side and
    /// full-landscape, 6×8″ for stacked and full-portrait. `showDivider` draws the dashed
    /// on-screen line between the two individual photos of a two-up strip (never printed).
    static func render(
        sheet: Sheet,
        dpi: CGFloat,
        cropToFill: Bool,
        showDivider: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        let size = uprightPixelSize(sheet.layout, dpi: dpi)
        guard let ctx = makeBitmapContext(size: size) else { return nil }
        draw(
            sheet: sheet, in: ctx, pixelSize: size, dpi: dpi,
            cropToFill: cropToFill, showDivider: showDivider, imageFor: imageFor
        )
        return ctx.makeImage()
    }

    /// Renders a virtual sheet onto a 6×8″ physical page (tests of the composition geometry).
    static func renderPage(
        sheet: Sheet,
        pageOrientation: PageOrientation,
        dpi: CGFloat,
        cropToFill: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        renderOnPage(
            contentIsLandscape: sheet.layout.isLandscape,
            pageOrientation: pageOrientation,
            pagePixelSize: pagePixelSize(pageOrientation, dpi: dpi)
        ) { ctx, pixelSize in
            draw(
                sheet: sheet, in: ctx, pixelSize: pixelSize, dpi: dpi,
                cropToFill: cropToFill, showDivider: false, imageFor: imageFor
            )
        }
    }

    // MARK: Individual print pages

    /// Renders one print page upright: a single 10×15 cm photo on its own 4×6″/6×4″ page,
    /// or a full 15×20 cm photo on a 6×8″/8×6″ page. The photo fills the page (cropped) or
    /// fits inside it with white margins.
    static func renderPrintPage(
        _ page: PrintPage,
        dpi: CGFloat,
        cropToFill: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        let size = uprightPixelSize(page.layout, dpi: dpi)
        guard let ctx = makeBitmapContext(size: size) else { return nil }
        drawPrintPage(page, in: ctx, pixelSize: size, cropToFill: cropToFill, imageFor: imageFor)
        return ctx.makeImage()
    }

    /// Renders one print page onto the physical page used by the print job (4×6″ for 10×15 cm
    /// photos, 6×8″ for full 15×20 cm photos). When the page orientation for the job differs
    /// from the page's natural orientation, the content is rotated 90° so it still fills the
    /// paper edge to edge and comes out upright after cutting.
    static func renderPrintPage(
        _ page: PrintPage,
        pageOrientation: PageOrientation,
        dpi: CGFloat,
        cropToFill: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        let pixelSize = page.layout.isFullSheet
            ? pagePixelSize(pageOrientation, dpi: dpi)
            : photoPagePixelSize(pageOrientation, dpi: dpi)
        return renderOnPage(
            contentIsLandscape: page.layout.isLandscape,
            pageOrientation: pageOrientation,
            pagePixelSize: pixelSize
        ) { ctx, size in
            drawPrintPage(page, in: ctx, pixelSize: size, cropToFill: cropToFill, imageFor: imageFor)
        }
    }

    private static func drawPrintPage(
        _ page: PrintPage,
        in ctx: CGContext,
        pixelSize: CGSize,
        cropToFill: Bool,
        imageFor: (Photo) -> CGImage?
    ) {
        let canvas = CGRect(origin: .zero, size: pixelSize)
        ctx.saveGState()
        ctx.interpolationQuality = .high
        ctx.setFillColor(white)
        ctx.fill(canvas)
        if let image = imageFor(page.photo) {
            drawPhoto(image, rotation: page.photo.rotation, in: canvas, cropToFill: cropToFill, ctx: ctx)
        }
        ctx.restoreGState()
    }

    /// Draws upright content into a physical page, rotating it 90° when the content and the
    /// page orientation do not match.
    private static func renderOnPage(
        contentIsLandscape: Bool,
        pageOrientation: PageOrientation,
        pagePixelSize: CGSize,
        drawContent: (CGContext, CGSize) -> Void
    ) -> CGImage? {
        guard let ctx = makeBitmapContext(size: pagePixelSize) else { return nil }
        ctx.setFillColor(white)
        ctx.fill(CGRect(origin: .zero, size: pagePixelSize))

        let pageIsLandscape = pageOrientation == .landscape
        if contentIsLandscape == pageIsLandscape {
            drawContent(ctx, pagePixelSize)
        } else if contentIsLandscape && !pageIsLandscape {
            // Landscape content on a portrait page: map (x, y) → (pageWidth − y, x).
            ctx.saveGState()
            ctx.translateBy(x: pagePixelSize.width, y: 0)
            ctx.rotate(by: .pi / 2)
            drawContent(ctx, CGSize(width: pagePixelSize.height, height: pagePixelSize.width))
            ctx.restoreGState()
        } else {
            // Portrait content on a landscape page: map (x, y) → (y, pageHeight − x).
            ctx.saveGState()
            ctx.translateBy(x: 0, y: pagePixelSize.height)
            ctx.rotate(by: -.pi / 2)
            drawContent(ctx, CGSize(width: pagePixelSize.height, height: pagePixelSize.width))
            ctx.restoreGState()
        }
        return ctx.makeImage()
    }

    // MARK: Virtual sheet drawing

    private static let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

    private static func makeBitmapContext(size: CGSize) -> CGContext? {
        let width = Int(size.width.rounded())
        let height = Int(size.height.rounded())
        guard width > 0, height > 0 else { return nil }
        return CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
    }

    /// Draws a virtual sheet upright into `ctx`, filling `pixelSize`.
    static func draw(
        sheet: Sheet,
        in ctx: CGContext,
        pixelSize: CGSize,
        dpi: CGFloat,
        cropToFill: Bool,
        showDivider: Bool,
        imageFor: (Photo) -> CGImage?
    ) {
        let canvas = CGRect(origin: .zero, size: pixelSize)

        ctx.saveGState()
        ctx.interpolationQuality = .high
        ctx.setFillColor(white)
        ctx.fill(canvas)

        // Cells in Core Graphics coordinates (y up).
        // Side by side: two portrait cells split by a vertical line (8×6″ upright sheet).
        // Stacked: two landscape cells split by a horizontal line (6×8″ upright sheet).
        // Full sheet: a single cell covering the whole 15×20 cm sheet (6×8″ or 8×6″).
        let rects: [CGRect]
        switch sheet.layout {
        case .sideBySide:
            let width = pixelSize.width / 2
            rects = [
                CGRect(x: 0, y: 0, width: width, height: pixelSize.height),          // left
                CGRect(x: width, y: 0, width: width, height: pixelSize.height)       // right
            ]
        case .stacked:
            let height = pixelSize.height / 2
            rects = [
                CGRect(x: 0, y: height, width: pixelSize.width, height: height),     // top
                CGRect(x: 0, y: 0, width: pixelSize.width, height: height)           // bottom
            ]
        case .fullPortrait, .fullLandscape:
            rects = [canvas]
        }

        for (position, photo) in sheet.cells.enumerated() {
            let rect = rects[position]
            ctx.setFillColor(white)
            ctx.fill(rect)
            guard let photo, let image = imageFor(photo) else { continue }
            drawPhoto(image, rotation: photo.rotation, in: rect, cropToFill: cropToFill, ctx: ctx)
        }

        // On-screen only: dashed divider showing that the strip holds two individual photos
        // (the printer cuts them automatically; this line is never printed).
        if showDivider && sheet.layout.isTwoUp {
            let lineWidth = max(2, dpi * 0.010)
            let haloWidth = lineWidth + max(2, dpi * 0.008)
            let dash: [CGFloat] = [dpi * 0.13, dpi * 0.09]
            if sheet.layout == .sideBySide {
                let x = pixelSize.width / 2
                strokeDashedLine(ctx, from: CGPoint(x: x, y: 0), to: CGPoint(x: x, y: pixelSize.height), width: haloWidth, color: haloColor, dash: dash)
                strokeDashedLine(ctx, from: CGPoint(x: x, y: 0), to: CGPoint(x: x, y: pixelSize.height), width: lineWidth, color: guideColor, dash: dash)
            } else {
                let y = pixelSize.height / 2
                strokeDashedLine(ctx, from: CGPoint(x: 0, y: y), to: CGPoint(x: pixelSize.width, y: y), width: haloWidth, color: haloColor, dash: dash)
                strokeDashedLine(ctx, from: CGPoint(x: 0, y: y), to: CGPoint(x: pixelSize.width, y: y), width: lineWidth, color: guideColor, dash: dash)
            }
        }

        ctx.restoreGState()
    }

    /// Draws one photo into a cell using aspect-fill (crop) or aspect-fit (caber inteira).
    static func drawPhoto(_ image: CGImage, rotation: Int, in cell: CGRect, cropToFill: Bool, ctx: CGContext) {
        let iw = CGFloat(image.width)
        let ih = CGFloat(image.height)
        guard iw > 0, ih > 0 else { return }

        let rot = ((rotation % 360) + 360) % 360
        let swapped = rot % 180 == 90
        let rotatedWidth = swapped ? ih : iw
        let rotatedHeight = swapped ? iw : ih

        let scale = cropToFill
            ? max(cell.width / rotatedWidth, cell.height / rotatedHeight)
            : min(cell.width / rotatedWidth, cell.height / rotatedHeight)

        let drawWidth = iw * scale
        let drawHeight = ih * scale

        ctx.saveGState()
        ctx.clip(to: cell)
        ctx.translateBy(x: cell.midX, y: cell.midY)
        if rot != 0 {
            // Visual clockwise rotation in a y-up coordinate system.
            ctx.rotate(by: -CGFloat(rot) * .pi / 180)
        }
        ctx.draw(image, in: CGRect(x: -drawWidth / 2, y: -drawHeight / 2, width: drawWidth, height: drawHeight))
        ctx.restoreGState()
    }

    // MARK: Line helpers

    private static let haloColor = CGColor(red: 0, green: 0, blue: 0, alpha: 0.55)
    private static let guideColor = CGColor(red: 1, green: 1, blue: 1, alpha: 0.95)

    private static func strokeDashedLine(_ ctx: CGContext, from: CGPoint, to: CGPoint, width: CGFloat, color: CGColor, dash: [CGFloat]) {
        ctx.saveGState()
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.setLineCap(.butt)
        ctx.setLineDash(phase: 0, lengths: dash)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()
        ctx.restoreGState()
    }
}
