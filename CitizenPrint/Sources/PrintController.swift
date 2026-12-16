import AppKit
import CoreGraphics

/// The view handed to `NSPrintOperation`: one page per 15×20 cm sheet, printed full bleed.
final class SheetPrintView: NSView {
    private let sheets: [Sheet]
    private let pageOrientation: PageOrientation
    private let cropToFill: Bool
    private let cutMarks: Bool

    init(sheets: [Sheet], pageOrientation: PageOrientation, cropToFill: Bool, cutMarks: Bool, frame: NSRect) {
        self.sheets = sheets
        self.pageOrientation = pageOrientation
        self.cropToFill = cropToFill
        self.cutMarks = cutMarks
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { false }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        range.pointee = NSRange(location: 1, length: max(sheets.count, 1))
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect {
        bounds
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let page = NSPrintOperation.current?.currentPage ?? 1
        guard page >= 1, page <= sheets.count else { return }
        let sheet = sheets[page - 1]

        let pageImage = SheetRenderer.renderPage(
            sheet: sheet,
            pageOrientation: pageOrientation,
            dpi: PaperMetrics.printDPI,
            cropToFill: cropToFill,
            cutMarks: cutMarks,
            imageFor: { photo in
                PhotoLoader.fullImage(for: photo, maxPixel: PaperMetrics.maxSourcePixel)
            }
        )
        guard let pageImage else { return }

        context.saveGState()
        context.interpolationQuality = .high
        context.draw(pageImage, in: CGRect(origin: .zero, size: bounds.size))
        context.restoreGState()
    }
}

/// Small reminder shown at the top of the system print panel.
final class PrintReminderController: NSViewController, NSPrintPanelAccessorizing {
    private let sheetCount: Int
    private let orientation: PageOrientation
    private let isFullSheet: Bool

    init(sheetCount: Int, orientation: PageOrientation, isFullSheet: Bool) {
        self.sheetCount = sheetCount
        self.orientation = orientation
        self.isFullSheet = isFullSheet
        super.init(nibName: nil, bundle: nil)
    }

    private var perSheetSummary: String {
        isFullSheet ? "1 foto 15×20 cm por folha" : "2 fotos 10×15 cm por folha"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
        [[
            .itemName: "CitizenPrint",
            .itemDescription: "\(sheetCount) folha\(sheetCount == 1 ? "" : "s") de 15×20 cm · \(perSheetSummary) · sem margens"
        ]]
    }

    override func loadView() {
        title = "CitizenPrint"
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 76))

        let perSheetTitle = isFullSheet ? "1 foto 15×20 por folha" : "2 fotos por folha"
        let titleLabel = NSTextField(labelWithString: "CitizenPrint · \(sheetCount) folha\(sheetCount == 1 ? "" : "s") 15×20 cm · \(perSheetTitle)")
        titleLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        titleLabel.frame = NSRect(x: 4, y: 54, width: 412, height: 17)
        titleLabel.autoresizingMask = [.width]
        titleLabel.lineBreakMode = .byTruncatingTail

        let line1 = NSTextField(labelWithString: "Confirme: papel 6×8″ (15×20 cm) · sem margens · 100 %.")
        line1.font = .systemFont(ofSize: 11)
        line1.textColor = .secondaryLabelColor
        line1.frame = NSRect(x: 4, y: 31, width: 412, height: 16)
        line1.autoresizingMask = [.width]
        line1.lineBreakMode = .byTruncatingTail
        line1.toolTip = "Escolha a impressora Citizen CY-02 e confirme o papel 6×8″ (15×20 cm), sem margens e a 100 %."

        let line2 = NSTextField(labelWithString: "Se a pré-visualização mostrar a folha rodada, não é preciso mudar nada.")
        line2.font = .systemFont(ofSize: 11)
        line2.textColor = .secondaryLabelColor
        line2.frame = NSRect(x: 4, y: 9, width: 412, height: 16)
        line2.autoresizingMask = [.width]
        line2.lineBreakMode = .byTruncatingTail
        line2.toolTip = isFullSheet
            ? "A pré-visualização do sistema pode mostrar a folha rodada; a impressão sai sempre com a fotografia completa."
            : "A pré-visualização do sistema pode mostrar a folha rodada; a impressão sai sempre com as duas fotos completas."

        container.addSubview(titleLabel)
        container.addSubview(line1)
        container.addSubview(line2)
        view = container
        preferredContentSize = NSSize(width: 420, height: 76)
    }
}

/// Sets up and runs print jobs for the Citizen CY-02.
@MainActor
enum PrintController {

    private static let defaultsKey = "CitizenPrint.LastPrintInfo.v1"
    private static let skippedKeys: Set<String> = ["NSPrinter", "NSPaperSize", "NSPrintTime", "NSSavePath", "NSJobSavingURL"]

    // MARK: Job orientation

    /// Orientation of the 6×8″ page used for the whole job. When the job mixes both layouts
    /// (automatic mode), the majority wins and sheets of the other layout are rotated into the page.
    static func jobOrientation(for sheets: [Sheet]) -> PageOrientation {
        let landscape = sheets.filter { $0.layout.isLandscape }.count
        let portrait = sheets.count - landscape
        return landscape >= portrait ? .landscape : .portrait
    }

    // MARK: Print info

    /// Builds the `NSPrintInfo` for a 6×8″ (15×20 cm) borderless sheet.
    static func makePrintInfo(orientation: PageOrientation) -> NSPrintInfo {
        let info = loadSavedPrintInfo() ?? NSPrintInfo(dictionary: [:])
        configure(info, orientation: orientation)
        return info
    }

    static func configure(_ info: NSPrintInfo, orientation: PageOrientation) {
        // Paper size is always given in portrait (6×8″); the orientation then rotates the page.
        info.paperSize = NSSize(width: PaperMetrics.paperWidthPt, height: PaperMetrics.paperHeightPt)
        info.orientation = orientation == .landscape ? .landscape : .portrait
        info.leftMargin = 0
        info.rightMargin = 0
        info.topMargin = 0
        info.bottomMargin = 0
        info.horizontalPagination = .fit
        info.verticalPagination = .fit
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        info.scalingFactor = 1.0
        info.jobDisposition = .spool
    }

    private static func loadSavedPrintInfo() -> NSPrintInfo? {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dictionary = plist as? [String: Any] else { return nil }

        // If the printer saved last time is gone, start from the system defaults.
        if let name = dictionary["NSPrinterName"] as? String, !NSPrinter.printerNames.contains(name) {
            return nil
        }

        var attributes: [NSPrintInfo.AttributeKey: Any] = [:]
        for (key, value) in dictionary {
            attributes[NSPrintInfo.AttributeKey(rawValue: key)] = value
        }
        return NSPrintInfo(dictionary: attributes)
    }

    /// Persists the printer and driver options chosen in the print panel (internal so tests can exercise it).
    static func savePrintInfo(_ info: NSPrintInfo) {
        guard let raw = info.dictionary() as? [AnyHashable: Any] else { return }
        var clean: [String: Any] = [:]
        for (key, value) in raw {
            let name = String(describing: key)
            if skippedKeys.contains(name) { continue }
            if PropertyListSerialization.propertyList(value, isValidFor: .binary) {
                clean[name] = value
            }
        }
        guard let data = try? PropertyListSerialization.data(fromPropertyList: clean, format: .binary, options: 0) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    static func forgetSavedPrintInfo() {
        UserDefaults.standard.removeObject(forKey: defaultsKey)
    }

    // MARK: Running the job

    /// Shows the standard macOS print panel (application modal) with the 6×8″ full-bleed preset.
    /// Returns `true` when the job was sent to the printer or saved from the panel.
    @discardableResult
    static func run(sheets: [Sheet], cropToFill: Bool, cutMarks: Bool) -> Bool {
        guard !sheets.isEmpty else { return false }
        let orientation = jobOrientation(for: sheets)
        let info = makePrintInfo(orientation: orientation)
        let view = SheetPrintView(
            sheets: sheets,
            pageOrientation: orientation,
            cropToFill: cropToFill,
            cutMarks: cutMarks,
            frame: NSRect(origin: .zero, size: info.paperSize)
        )
        let operation = NSPrintOperation(view: view, printInfo: info)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.jobTitle = "CitizenPrint – \(sheets.count) folha\(sheets.count == 1 ? "" : "s") 15×20 cm"
        operation.printPanel.addAccessoryController(
            PrintReminderController(
                sheetCount: sheets.count,
                orientation: orientation,
                isFullSheet: sheets.contains(where: { $0.isFullSheet })
            )
        )

        let success = operation.run()
        if success {
            savePrintInfo(info)
        }
        return success
    }
}
