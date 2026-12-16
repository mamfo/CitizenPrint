import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum PDFExportError: LocalizedError {
    case noSheets
    case cannotCreateFile
    case cannotRenderSheet(Int)

    var errorDescription: String? {
        switch self {
        case .noSheets:
            return "Não há folhas para exportar."
        case .cannotCreateFile:
            return "Não foi possível criar o ficheiro PDF no local escolhido."
        case .cannotRenderSheet(let number):
            return "Não foi possível desenhar a folha \(number)."
        }
    }
}

/// Writes one PDF page per 15×20 cm sheet, full bleed, with the page already in the
/// orientation in which the sheet should be printed (8×6″ or 6×8″).
enum PDFExporter {

    static func export(
        sheets: [Sheet],
        cropToFill: Bool,
        cutMarks: Bool,
        to url: URL,
        dpi: CGFloat = PaperMetrics.exportDPI,
        imageFor: (Photo) -> CGImage?
    ) throws {
        guard !sheets.isEmpty else { throw PDFExportError.noSheets }

        var defaultBox = CGRect(x: 0, y: 0, width: PaperMetrics.paperWidthPt, height: PaperMetrics.paperHeightPt)
        let auxiliaryInfo: [CFString: Any] = [
            kCGPDFContextTitle: "CitizenPrint – fotos 10×15 cm em folhas 15×20 cm",
            kCGPDFContextCreator: "CitizenPrint"
        ]
        guard let ctx = CGContext(url as CFURL, mediaBox: &defaultBox, auxiliaryInfo as CFDictionary) else {
            throw PDFExportError.cannotCreateFile
        }

        for sheet in sheets {
            let inches = sheet.layout.uprightSizeInches
            let pageWidth = inches.width * PaperMetrics.pointsPerInch
            let pageHeight = inches.height * PaperMetrics.pointsPerInch
            var box = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
            let boxData = withUnsafeBytes(of: &box) { Data($0) }
            let pageInfo: [CFString: Any] = [kCGPDFContextMediaBox: boxData as CFData]

            ctx.beginPDFPage(pageInfo as CFDictionary)
            guard let image = SheetRenderer.render(
                sheet: sheet,
                dpi: dpi,
                cropToFill: cropToFill,
                cutMarks: cutMarks,
                guideLine: false,
                imageFor: imageFor
            ) else {
                ctx.endPDFPage()
                ctx.closePDF()
                throw PDFExportError.cannotRenderSheet(sheet.index)
            }
            // Embed each sheet as a high-quality JPEG so the PDF stays light (a few MB per sheet
            // instead of tens of MB with lossless compression) without visible loss in print.
            let embeddable = jpegBackedCopy(of: image) ?? image
            ctx.draw(embeddable, in: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
            ctx.endPDFPage()
        }
        ctx.closePDF()
    }

    /// Re-encodes a rendered sheet as JPEG (quality 0.95) so Core Graphics stores it with DCT
    /// compression in the PDF.
    private static func jpegBackedCopy(of image: CGImage, quality: CGFloat = 0.95) -> CGImage? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil
        ) else { return nil }
        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
            kCGImagePropertyJFIFDictionary: [kCGImagePropertyJFIFIsProgressive: false]
        ]
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        guard CGImageDestinationFinalize(destination), data.length > 0,
              let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            jpegDataProviderSource: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
