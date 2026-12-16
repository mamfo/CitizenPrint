import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum PDFExportError: LocalizedError {
    case noPages
    case cannotCreateFile
    case cannotRenderPage(Int)

    var errorDescription: String? {
        switch self {
        case .noPages:
            return "Não há fotografias para exportar."
        case .cannotCreateFile:
            return "Não foi possível criar o ficheiro PDF no local escolhido."
        case .cannotRenderPage(let number):
            return "Não foi possível desenhar a página \(number)."
        }
    }
}

/// Writes one PDF page per physical print page the printer will cut:
/// - individual 10×15 cm photos → 4×6″ pages (288×432 pt) or 6×4″ pages (432×288 pt);
/// - full 15×20 cm photos → 6×8″ pages (432×576 pt) or 8×6″ pages (576×432 pt).
/// Each page is full bleed and already in the orientation in which it should be printed.
enum PDFExporter {

    static func export(
        pages: [PrintPage],
        cropToFill: Bool,
        to url: URL,
        dpi: CGFloat = PaperMetrics.exportDPI,
        imageFor: (Photo) -> CGImage?
    ) throws {
        guard !pages.isEmpty else { throw PDFExportError.noPages }

        var defaultBox = CGRect(x: 0, y: 0, width: PaperMetrics.paperWidthPt, height: PaperMetrics.paperHeightPt)
        let auxiliaryInfo: [CFString: Any] = [
            kCGPDFContextTitle: "CitizenPrint – fotografias para a Citizen CY-02",
            kCGPDFContextCreator: "CitizenPrint"
        ]
        guard let ctx = CGContext(url as CFURL, mediaBox: &defaultBox, auxiliaryInfo as CFDictionary) else {
            throw PDFExportError.cannotCreateFile
        }

        for (index, page) in pages.enumerated() {
            let inches = page.layout.uprightSizeInches
            let pageWidth = inches.width * PaperMetrics.pointsPerInch
            let pageHeight = inches.height * PaperMetrics.pointsPerInch
            var box = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
            let boxData = withUnsafeBytes(of: &box) { Data($0) }
            let pageInfo: [CFString: Any] = [kCGPDFContextMediaBox: boxData as CFData]

            ctx.beginPDFPage(pageInfo as CFDictionary)
            guard let image = SheetRenderer.renderPrintPage(
                page,
                dpi: dpi,
                cropToFill: cropToFill,
                imageFor: imageFor
            ) else {
                ctx.endPDFPage()
                ctx.closePDF()
                throw PDFExportError.cannotRenderPage(index + 1)
            }
            // Embed each page as a high-quality JPEG so the PDF stays light (a few MB per page
            // instead of tens of MB with lossless compression) without visible loss in print.
            let embeddable = jpegBackedCopy(of: image) ?? image
            ctx.draw(embeddable, in: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
            ctx.endPDFPage()
        }
        ctx.closePDF()
    }

    /// Re-encodes a rendered page as JPEG (quality 0.95) so Core Graphics stores it with DCT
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
