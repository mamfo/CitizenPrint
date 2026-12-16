import AppKit
import CoreGraphics

/// What a print job is made of. The CY-02 is a roll printer with an automatic cutter:
/// every page sent to it is cut off the roll.
enum PrintJobKind {
    /// Individual 10×15 cm photos, each on its own 4×6″ page (two pages per 15×20 cm of roll).
    case photos10x15
    /// Full 15×20 cm photos, each on its own 6×8″ page.
    case photos15x20
}

/// The view handed to `NSPrintOperation`: one page per physical print page. For two-up modes
/// each page carries a single 10×15 cm photo (4×6″), so the printer cuts every photo itself.
final class PrintPagesView: NSView {
    private let pages: [PrintPage]
    private let pageOrientation: PageOrientation

    init(pages: [PrintPage], pageOrientation: PageOrientation, frame: NSRect) {
        self.pages = pages
        self.pageOrientation = pageOrientation
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { false }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        range.pointee = NSRange(location: 1, length: max(pages.count, 1))
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect {
        bounds
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let pageNumber = NSPrintOperation.current?.currentPage ?? 1
        guard pageNumber >= 1, pageNumber <= pages.count else { return }
        let page = pages[pageNumber - 1]

        let pageImage = SheetRenderer.renderPrintPage(
            page,
            pageOrientation: pageOrientation,
            dpi: PaperMetrics.printDPI,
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
    private let pageCount: Int
    private let kind: PrintJobKind

    init(pageCount: Int, kind: PrintJobKind) {
        self.pageCount = pageCount
        self.kind = kind
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var isFullSheet: Bool { kind == .photos15x20 }
    private var noun: String { pageCount == 1 ? "foto" : "fotos" }
    private var sheetNoun: String { pageCount == 1 ? "folha" : "folhas" }

    private var summaryDescription: String {
        isFullSheet
            ? "\(pageCount) \(sheetNoun) de 15×20 cm · 1 foto 15×20 cm por folha · sem margens"
            : "\(pageCount) \(noun) 10×15 cm (cortadas individualmente pela impressora) · sem margens"
    }

    func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
        [[.itemName: "CitizenPrint", .itemDescription: summaryDescription]]
    }

    override func loadView() {
        title = "CitizenPrint"
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 76))

        let titleText = isFullSheet
            ? "CitizenPrint · \(pageCount) \(sheetNoun) 15×20 cm · 1 foto 15×20 por folha"
            : "CitizenPrint · \(pageCount) \(noun) 10×15 cm · corte automático"
        let titleLabel = NSTextField(labelWithString: titleText)
        titleLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        titleLabel.frame = NSRect(x: 4, y: 54, width: 412, height: 17)
        titleLabel.autoresizingMask = [.width]
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.toolTip = summaryDescription

        let line1Text = isFullSheet
            ? "Confirme: papel 6×8″ (15×20 cm) · sem margens · 100 %."
            : "Confirme: papel 4×6″ (10×15 cm) · sem margens · 100 %."
        let line1 = NSTextField(labelWithString: line1Text)
        line1.font = .systemFont(ofSize: 11)
        line1.textColor = .secondaryLabelColor
        line1.frame = NSRect(x: 4, y: 31, width: 412, height: 16)
        line1.autoresizingMask = [.width]
        line1.lineBreakMode = .byTruncatingTail
        line1.toolTip = isFullSheet
            ? "Escolha a impressora Citizen CY-02 e confirme o papel 6×8″ (15×20 cm), sem margens e a 100 %."
            : "Escolha a impressora Citizen CY-02 e confirme o papel 4×6″ (10×15 cm), sem margens e a 100 %."

        let line2Text = isFullSheet
            ? "Se a pré-visualização mostrar a folha rodada, não é preciso mudar nada."
            : "A impressora corta cada foto automaticamente; não é preciso cortar à mão."
        let line2 = NSTextField(labelWithString: line2Text)
        line2.font = .systemFont(ofSize: 11)
        line2.textColor = .secondaryLabelColor
        line2.frame = NSRect(x: 4, y: 9, width: 412, height: 16)
        line2.autoresizingMask = [.width]
        line2.lineBreakMode = .byTruncatingTail
        line2.toolTip = isFullSheet
            ? "A pré-visualização do sistema pode mostrar a folha rodada; a impressão sai sempre com a fotografia completa."
            : "Cada fotografia segue como uma página 4×6″ (10×15 cm); a CY-02 corta o rolo depois de cada foto. Duas fotos usam 8″ de rolo (o mesmo que uma folha 15×20 cm)."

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

    // MARK: Job geometry

    /// A job is either individual 10×15 cm photos (4×6″ pages) or full 15×20 cm photos (6×8″ pages).
    static func jobKind(for pages: [PrintPage]) -> PrintJobKind {
        pages.contains(where: { !$0.layout.isFullSheet }) ? .photos10x15 : .photos15x20
    }

    /// Orientation of the physical page used for the whole job. When a job mixes portrait and
    /// landscape photos (automatic mode), the majority wins and pages of the other orientation
    /// are rotated into the page.
    static func jobOrientation(for pages: [PrintPage]) -> PageOrientation {
        let landscape = pages.filter { $0.layout.isLandscape }.count
        let portrait = pages.count - landscape
        return landscape >= portrait ? .landscape : .portrait
    }

    // MARK: Print info

    /// Builds the `NSPrintInfo` for the job: 4×6″ (10×15 cm) pages for individual photos or
    /// 6×8″ (15×20 cm) pages for full-sheet photos, always borderless and at 100 %.
    static func makePrintInfo(kind: PrintJobKind, orientation: PageOrientation) -> NSPrintInfo {
        let info = loadSavedPrintInfo() ?? NSPrintInfo(dictionary: [:])
        configure(info, kind: kind, orientation: orientation)
        return info
    }

    static func configure(_ info: NSPrintInfo, kind: PrintJobKind, orientation: PageOrientation) {
        // Paper size is always given in portrait (4×6″ or 6×8″); the orientation then rotates the page.
        info.paperSize = kind == .photos10x15
            ? NSSize(width: PaperMetrics.photoPageWidthPt, height: PaperMetrics.photoPageHeightPt)
            : NSSize(width: PaperMetrics.paperWidthPt, height: PaperMetrics.paperHeightPt)
        info.orientation = orientation == .landscape ? .landscape : .portrait
        info.leftMargin = 0
        info.rightMargin = 0
        info.topMargin = 0
        info.bottomMargin = 0
        // Clip (not fit) keeps the page at 100 % and lets it run to the paper edges: even if a
        // driver reports a smaller imageable area, the photo is never shrunk with white borders.
        info.horizontalPagination = .clip
        info.verticalPagination = .clip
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

    /// Shows the standard macOS print panel (application modal) with the right page preset.
    /// Each virtual 15×20 cm sheet of a two-up mode becomes two 4×6″ pages (one photo each), so
    /// the CY-02 prints and cuts two individual 10×15 cm photos. Full-sheet sheets become one
    /// 6×8″ page each. Every page is printed borderless, with the photo filling the paper edge
    /// to edge. Returns `true` when the job was sent to the printer or saved from the panel.
    @discardableResult
    static func run(sheets: [Sheet]) -> Bool {
        let pages = PrintPageBuilder.pages(from: sheets)
        guard !pages.isEmpty else { return false }
        let kind = jobKind(for: pages)
        let orientation = jobOrientation(for: pages)
        let info = makePrintInfo(kind: kind, orientation: orientation)
        let view = PrintPagesView(
            pages: pages,
            pageOrientation: orientation,
            frame: NSRect(origin: .zero, size: info.paperSize)
        )
        let operation = NSPrintOperation(view: view, printInfo: info)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.jobTitle = kind == .photos10x15
            ? "CitizenPrint – \(pages.count) \(pages.count == 1 ? "foto" : "fotos") 10×15 cm (corte automático)"
            : "CitizenPrint – \(pages.count) \(pages.count == 1 ? "folha" : "folhas") 15×20 cm"
        operation.printPanel.addAccessoryController(
            PrintReminderController(pageCount: pages.count, kind: kind)
        )

        let success = operation.run()
        if success {
            savePrintInfo(info)
        }
        return success
    }
}
