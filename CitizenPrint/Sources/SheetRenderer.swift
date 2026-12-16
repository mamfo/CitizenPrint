import Foundation
import CoreGraphics

/// Physical dimensions and rendering presets for the Citizen CY-02 media.
enum PaperMetrics {
    static let pointsPerInch: CGFloat = 72
    /// 6″ = 152.4 mm (across the 15×20 cm sheet is 152 mm).
    static let paperWidthPt: CGFloat = 6 * 72
    /// 8″ = 203.2 mm.
    static let paperHeightPt: CGFloat = 8 * 72

    /// Resolution used for the interactive previews (8″ → 1600 px, 6″ → 1200 px).
    static let previewDPI: CGFloat = 200
    /// Resolution used for printing. 600 dpi keeps detail for the CY-02 high-quality mode
    /// (300 × 600 dpi) while being downsampled by the driver in high-speed mode.
    static let printDPI: CGFloat = 600
    /// Resolution used for PDF export.
    static let exportDPI: CGFloat = 600
    /// Longest side of source images loaded for printing (pixels).
    static let maxSourcePixel: Int = 4800

    static let cutMarkLengthMM: CGFloat = 3.0
    static let mmPerInch: CGFloat = 25.4

    /// Page orientation of a 15×20 cm sheet for the print system.
    static func pageOrientation(for layout: SheetLayout) -> PageOrientation {
        layout.isLandscape ? .landscape : .portrait
    }

    /// Size in PostScript points of the oriented print page.
    static func pagePoints(for orientation: PageOrientation) -> CGSize {
        switch orientation {
        case .landscape: return CGSize(width: 8 * pointsPerInch, height: 6 * pointsPerInch)
        case .portrait: return CGSize(width: 6 * pointsPerInch, height: 8 * pointsPerInch)
        }
    }
}

/// Draws sheets made of two 10×15 cm photos on a 15×20 cm canvas.
/// All drawing happens in Core Graphics coordinates (origin bottom-left, y up).
enum SheetRenderer {

    // MARK: Sizes

    /// Pixel size of a sheet in its upright orientation.
    static func uprightPixelSize(_ layout: SheetLayout, dpi: CGFloat) -> CGSize {
        let s = layout.uprightSizeInches
        return CGSize(width: s.width * dpi, height: s.height * dpi)
    }

    /// Pixel size of the physical page in the given orientation.
    static func pagePixelSize(_ orientation: PageOrientation, dpi: CGFloat) -> CGSize {
        let s = PaperMetrics.pagePoints(for: orientation)
        return CGSize(width: s.width / PaperMetrics.pointsPerInch * dpi,
                      height: s.height / PaperMetrics.pointsPerInch * dpi)
    }

    // MARK: Public rendering API

    /// Renders a sheet the way the user sees it (upright): 8×6″ for side-by-side, 6×8″ for stacked.
    static func render(
        sheet: Sheet,
        dpi: CGFloat,
        cropToFill: Bool,
        cutMarks: Bool,
        guideLine: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        let size = uprightPixelSize(sheet.layout, dpi: dpi)
        guard let ctx = makeBitmapContext(size: size) else { return nil }
        draw(
            sheet: sheet,
            in: ctx,
            pixelSize: size,
            dpi: dpi,
            cropToFill: cropToFill,
            cutMarks: cutMarks,
            guideLine: guideLine,
            imageFor: imageFor
        )
        return ctx.makeImage()
    }

    /// Renders one full physical page for printing. When the sheet layout does not match the
    /// page orientation used for the job, the whole sheet is rotated by 90° so it still fills
    /// the 6×8″ paper edge to edge.
    static func renderPage(
        sheet: Sheet,
        pageOrientation: PageOrientation,
        dpi: CGFloat,
        cropToFill: Bool,
        cutMarks: Bool,
        imageFor: (Photo) -> CGImage?
    ) -> CGImage? {
        let pageSize = pagePixelSize(pageOrientation, dpi: dpi)
        guard let ctx = makeBitmapContext(size: pageSize) else { return nil }
        ctx.setFillColor(white)
        ctx.fill(CGRect(origin: .zero, size: pageSize))

        let sheetIsLandscape = sheet.layout.isLandscape
        let pageIsLandscape = pageOrientation == .landscape

        if sheetIsLandscape == pageIsLandscape {
            draw(
                sheet: sheet, in: ctx, pixelSize: pageSize, dpi: dpi,
                cropToFill: cropToFill, cutMarks: cutMarks, guideLine: false, imageFor: imageFor
            )
        } else if sheetIsLandscape && !pageIsLandscape {
            // Landscape sheet on a portrait page: map (x, y) → (pageWidth − y, x).
            let sheetSize = CGSize(width: pageSize.height, height: pageSize.width)
            ctx.saveGState()
            ctx.translateBy(x: pageSize.width, y: 0)
            ctx.rotate(by: .pi / 2)
            draw(
                sheet: sheet, in: ctx, pixelSize: sheetSize, dpi: dpi,
                cropToFill: cropToFill, cutMarks: cutMarks, guideLine: false, imageFor: imageFor
            )
            ctx.restoreGState()
        } else {
            // Portrait sheet on a landscape page: map (x, y) → (y, pageHeight − x).
            let sheetSize = CGSize(width: pageSize.height, height: pageSize.width)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: pageSize.height)
            ctx.rotate(by: -.pi / 2)
            draw(
                sheet: sheet, in: ctx, pixelSize: sheetSize, dpi: dpi,
                cropToFill: cropToFill, cutMarks: cutMarks, guideLine: false, imageFor: imageFor
            )
            ctx.restoreGState()
        }
        return ctx.makeImage()
    }

    // MARK: Drawing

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

    /// Draws the sheet upright into `ctx`, filling `pixelSize`.
    static func draw(
        sheet: Sheet,
        in ctx: CGContext,
        pixelSize: CGSize,
        dpi: CGFloat,
        cropToFill: Bool,
        cutMarks: Bool,
        guideLine: Bool,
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

        // Optional cut marks that are actually printed (short ticks at the sheet edges).
        // A full-sheet 15×20 cm photo is not cut, so it never gets marks.
        if cutMarks && sheet.layout.isTwoUp {
            let tickLength = PaperMetrics.cutMarkLengthMM / PaperMetrics.mmPerInch * dpi
            let lineWidth = max(2, dpi * 0.010)
            let haloWidth = lineWidth + max(2, dpi * 0.008)
            if sheet.layout == .sideBySide {
                let x = pixelSize.width / 2
                for (y0, y1) in [(CGFloat(0), tickLength), (pixelSize.height - tickLength, pixelSize.height)] {
                    strokeLine(ctx, from: CGPoint(x: x, y: y0), to: CGPoint(x: x, y: y1), width: haloWidth, color: haloColor)
                    strokeLine(ctx, from: CGPoint(x: x, y: y0), to: CGPoint(x: x, y: y1), width: lineWidth, color: markColor)
                }
            } else {
                let y = pixelSize.height / 2
                for (x0, x1) in [(CGFloat(0), tickLength), (pixelSize.width - tickLength, pixelSize.width)] {
                    strokeLine(ctx, from: CGPoint(x: x0, y: y), to: CGPoint(x: x1, y: y), width: haloWidth, color: haloColor)
                    strokeLine(ctx, from: CGPoint(x: x0, y: y), to: CGPoint(x: x1, y: y), width: lineWidth, color: markColor)
                }
            }
        }

        // On-screen only: dashed guide showing where the sheet will be cut.
        if guideLine && sheet.layout.isTwoUp {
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
    private static let markColor = CGColor(red: 1, green: 1, blue: 1, alpha: 0.95)
    private static let guideColor = CGColor(red: 1, green: 1, blue: 1, alpha: 0.95)

    private static func strokeLine(_ ctx: CGContext, from: CGPoint, to: CGPoint, width: CGFloat, color: CGColor) {
        ctx.saveGState()
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.setLineCap(.butt)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()
        ctx.restoreGState()
    }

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
