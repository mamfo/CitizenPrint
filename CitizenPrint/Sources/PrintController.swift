import AppKit
import CoreGraphics

/// What a print job is made of. The CY-02 is a roll printer with an automatic cutter.
enum PrintJobKind {
    /// Individual 10×15 cm photos: on the CY-02 they are sent in pairs using the driver's
    /// multiple-layout paper ("PR (4x6)x2" / "(6x4)x2"), so the printer prints two photos
    /// per 15×20 cm sheet and cuts the sheet into two individual 10×15 cm photos.
    case photos10x15
    /// Full 15×20 cm photos, one per sheet, using the "(6x8)" paper.
    case photos15x20
}

/// Paper formats of the Citizen CY-02 macOS driver (CY.ppd v1.0.2) that the app uses.
///
/// The driver's "x2" papers enable *multiple layout*: the application sends pairs of pages
/// (one 10×15 cm photo per page) and the printer prints both on one 15×20 cm sheet, cutting
/// the sheet as it is fed out (one cut per photo).
enum CitizenCYFormat {
    /// "PR (4x6)x2" — two portrait 10×15 cm photos per 15×20 cm sheet.
    /// PPD paper: 102x153mmx2, page 297.6 × 442.56 pt (portrait), orientation Portrait.
    case pairPortrait
    /// "(6x4)x2" — two landscape 15×10 cm photos per 15×20 cm sheet.
    /// PPD paper: 153x102mmx2, page 442.56 × 297.6 pt (landscape), orientation Portrait.
    case pairLandscape
    /// "(6x8)" — one full 15×20 cm photo per sheet.
    /// PPD paper: 153x204mm, page 442.56 × 584.64 pt portrait (orientation Landscape → 584.64 × 442.56).
    case fullSheet

    /// PPD paper name understood by the CY-02 driver.
    var paperPPDName: String {
        switch self {
        case .pairPortrait: return "102x153mmx2"
        case .pairLandscape: return "153x102mmx2"
        case .fullSheet: return "153x204mm"
        }
    }

    /// Paper name shown in the macOS print dialog's Paper Size pop-up for the CY-02.
    var paperDisplayName: String {
        switch self {
        case .pairPortrait: return "PR (4x6)x2"
        case .pairLandscape: return "(6x4)x2"
        case .fullSheet: return "(6x8)"
        }
    }
}

/// The view handed to `NSPrintOperation`: one page per photo. In the two-up modes each page is
/// a single 10×15 cm photo; the CY-02 driver pairs every two pages on one 15×20 cm sheet and
/// the printer cuts the sheet so that two individual 10×15 cm photos come out.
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

/// The view handed to `NSPrintOperation` for the demo sheets: one 15×20 cm page per sheet,
/// 8 numbered thumbnails per page (2×4). Images are loaded lazily per page and cached.
final class DemoSheetPagesView: NSView {
    private let pages: [[DemoPhotoReference]]
    private let eventName: String?
    private var pageCache: [Int: [DemoSheetItem]] = [:]

    init(pages: [[DemoPhotoReference]], eventName: String?, frame: NSRect) {
        self.pages = pages
        self.eventName = eventName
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

    private func items(forPage pageNumber: Int) -> [DemoSheetItem] {
        if let cached = pageCache[pageNumber] { return cached }
        let refs = pages[pageNumber - 1]
        let loaded: [DemoSheetItem] = refs.compactMap { ref in
            guard let image = PhotoLoader.load(url: ref.url, maxPixel: 1200)?.image else { return nil }
            return DemoSheetItem(number: ref.number, image: image)
        }
        pageCache[pageNumber] = loaded
        return loaded
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let pageNumber = NSPrintOperation.current?.currentPage ?? 1
        guard pageNumber >= 1, pageNumber <= pages.count else { return }
        let pageItems = items(forPage: pageNumber)
        guard let image = DemoSheetRenderer.render(
            items: pageItems,
            pageIndex: pageNumber - 1,
            pageCount: pages.count,
            eventName: eventName,
            dpi: PaperMetrics.printDPI
        ) else { return }
        context.saveGState()
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(origin: .zero, size: bounds.size))
        context.restoreGState()
    }
}

/// Reminder shown at the top of the system print panel for demo sheets.
final class DemoPrintReminderController: NSViewController, NSPrintPanelAccessorizing {
    private let sheetCount: Int
    private let paperName: String

    init(sheetCount: Int, paperName: String) {
        self.sheetCount = sheetCount
        self.paperName = paperName
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var sheetNoun: String { sheetCount == 1 ? "folha demo" : "folhas demo" }

    func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
        [[
            .itemName: "CitizenPrint",
            .itemDescription: "\(sheetCount) \(sheetNoun) 15×20 cm (horizontal) · 9 miniaturas numeradas por folha (3×3) · papel \(paperName)"
        ]]
    }

    override func loadView() {
        title = "CitizenPrint"
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 76))

        let titleText = "CitizenPrint · \(sheetCount) \(sheetNoun) 15×20 cm (horizontal) · 9 miniaturas por folha"
        let titleLabel = NSTextField(labelWithString: titleText)
        titleLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        titleLabel.frame = NSRect(x: 4, y: 54, width: 412, height: 17)
        titleLabel.autoresizingMask = [.width]
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.toolTip = "Cada folha 15×20 cm na horizontal (20×15 cm) leva 9 miniaturas (3×3), cada uma com o número da fotografia."

        let line1Text = "Confirme: papel \(paperName) · sem margens · 100 %."
        let line1 = NSTextField(labelWithString: line1Text)
        line1.font = .systemFont(ofSize: 11)
        line1.textColor = .secondaryLabelColor
        line1.frame = NSRect(x: 4, y: 31, width: 412, height: 16)
        line1.autoresizingMask = [.width]
        line1.lineBreakMode = .byTruncatingTail
        line1.toolTip = "Use o papel 15×20 cm (6×8) da Citizen CY-02, sem margens e a 100 %."

        let line2Text = "Cada folha leva 9 miniaturas numeradas (3×3); o número identifica a fotografia."
        let line2 = NSTextField(labelWithString: line2Text)
        line2.font = .systemFont(ofSize: 11)
        line2.textColor = .secondaryLabelColor
        line2.frame = NSRect(x: 4, y: 9, width: 412, height: 16)
        line2.autoresizingMask = [.width]
        line2.lineBreakMode = .byTruncatingTail
        line2.toolTip = "A folha demo serve para o cliente escolher as fotografias pelo número; não é registada como fotografia impressa no evento."

        container.addSubview(titleLabel)
        container.addSubview(line1)
        container.addSubview(line2)
        view = container
        preferredContentSize = NSSize(width: 420, height: 76)
    }
}

/// Small reminder shown at the top of the system print panel.
final class PrintReminderController: NSViewController, NSPrintPanelAccessorizing {
    private let pageCount: Int
    private let kind: PrintJobKind
    private let citizenFormat: CitizenCYFormat?

    init(pageCount: Int, kind: PrintJobKind, citizenFormat: CitizenCYFormat?) {
        self.pageCount = pageCount
        self.kind = kind
        self.citizenFormat = citizenFormat
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var isFullSheet: Bool { kind == .photos15x20 }
    private var noun: String { pageCount == 1 ? "foto" : "fotos" }
    private var sheetNoun: String { pageCount == 1 ? "folha" : "folhas" }

    private var fallbackPaperName: String {
        isFullSheet ? "6×8″ (15×20 cm)" : "4×6″ (10×15 cm)"
    }

    private var paperNameForDisplay: String {
        citizenFormat?.paperDisplayName ?? fallbackPaperName
    }

    private var summaryDescription: String {
        if isFullSheet {
            return "\(pageCount) \(sheetNoun) de 15×20 cm · papel \(paperNameForDisplay) · 1 foto 15×20 cm por folha · sem margens"
        }
        return "\(pageCount) \(noun) 10×15 cm · papel \(paperNameForDisplay) · 2 fotos por folha 15×20 cm · corte automático"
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

        let line1Text = "Confirme: papel \(paperNameForDisplay) · sem margens · 100 %."
        let line1 = NSTextField(labelWithString: line1Text)
        line1.font = .systemFont(ofSize: 11)
        line1.textColor = .secondaryLabelColor
        line1.frame = NSRect(x: 4, y: 31, width: 412, height: 16)
        line1.autoresizingMask = [.width]
        line1.lineBreakMode = .byTruncatingTail
        if let format = citizenFormat {
            line1.toolTip = "Impressora Citizen CY-02 com o papel \(format.paperDisplayName), sem margens e a 100 %."
        } else {
            line1.toolTip = "Escolha a impressora Citizen CY-02 (papel \(fallbackPaperName)), sem margens e a 100 %."
        }

        let line2Text: String
        let line2ToolTip: String
        if let format = citizenFormat {
            switch format {
            case .pairPortrait, .pairLandscape:
                line2Text = "A CY-02 imprime 2 fotos por folha 15×20 cm e corta-as automaticamente."
                line2ToolTip = "O formato \(format.paperDisplayName) faz a impressão múltipla: cada par de fotografias é impresso numa folha 15×20 cm, que a CY-02 corta em duas fotografias de 10×15 cm (uma por fotografia)."
            case .fullSheet:
                line2Text = "A CY-02 imprime uma folha 15×20 cm por fotografia e corta-a no fim."
                line2ToolTip = "O papel (6x8) imprime uma fotografia 15×20 cm por cada folha de 15×20 cm; a CY-02 corta o rolo no fim de cada fotografia. Se a pré-visualização mostrar a folha rodada, não é preciso mudar nada."
            }
        } else if isFullSheet {
            line2Text = "Se a pré-visualização mostrar a folha rodada, não é preciso mudar nada."
            line2ToolTip = "A pré-visualização do sistema pode mostrar a folha rodada; a impressão sai sempre com a fotografia completa."
        } else {
            line2Text = "A impressora corta cada foto automaticamente; não é preciso cortar à mão."
            line2ToolTip = "Cada fotografia segue como uma página 4×6″ (10×15 cm); duplique a última foto (a app fá-lo automaticamente) para completar cada folha 15×20 cm."
        }
        let line2 = NSTextField(labelWithString: line2Text)
        line2.font = .systemFont(ofSize: 11)
        line2.textColor = .secondaryLabelColor
        line2.frame = NSRect(x: 4, y: 9, width: 412, height: 16)
        line2.autoresizingMask = [.width]
        line2.lineBreakMode = .byTruncatingTail
        line2.toolTip = line2ToolTip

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

    /// A job is either individual 10×15 cm photos or full 15×20 cm photos.
    static func jobKind(for pages: [PrintPage]) -> PrintJobKind {
        pages.contains(where: { !$0.layout.isFullSheet }) ? .photos10x15 : .photos15x20
    }

    /// Logical orientation of the photo pages used for the whole job. When a job mixes portrait
    /// and landscape photos (automatic mode), the majority wins and pages of the other
    /// orientation are rotated into the page so the physical photos always come out right.
    static func jobOrientation(for pages: [PrintPage]) -> PageOrientation {
        let landscape = pages.filter { $0.layout.isLandscape }.count
        let portrait = pages.count - landscape
        return landscape >= portrait ? .landscape : .portrait
    }

    // MARK: Citizen CY-02 detection & paper formats

    /// True for the Citizen CY-02 print queue ("Citizen CY", "Citizen_CY_02", "CY-02"…).
    static func isCitizenCYPrinterName(_ name: String) -> Bool {
        let upper = name.uppercased()
        if upper.contains("CITIZEN") { return true }
        let tokens = upper.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        return tokens.contains("CY") || tokens.contains("CY02") || tokens.contains("CY2")
    }

    /// True when a Citizen CY printer is installed on this Mac.
    static var hasCitizenCYPrinter: Bool {
        NSPrinter.printerNames.contains(where: isCitizenCYPrinterName)
    }

    /// The CY-02 paper format for a job. Two-photo jobs use the multiple-layout "x2" papers:
    /// portrait photos → "PR (4x6)x2", landscape photos → "(6x4)x2"; full 15×20 cm photos → "(6x8)".
    static func citizenFormat(kind: PrintJobKind, orientation: PageOrientation) -> CitizenCYFormat {
        switch kind {
        case .photos10x15:
            return orientation == .portrait ? .pairPortrait : .pairLandscape
        case .photos15x20:
            return .fullSheet
        }
    }

    /// Paper name shown in the print dialog for this job on the CY-02.
    static func citizenPaperDisplayName(kind: PrintJobKind, orientation: PageOrientation) -> String {
        citizenFormat(kind: kind, orientation: orientation).paperDisplayName
    }

    /// Uses the Citizen CY-02 as destination when its driver is installed (unless the saved
    /// printer already is a Citizen CY), so the CY-02 paper formats are applied from the start.
    private static func selectCitizenPrinterIfAvailable(on info: NSPrintInfo) {
        if isCitizenCYPrinterName(info.printer.name) { return }
        guard let name = NSPrinter.printerNames.first(where: isCitizenCYPrinterName),
              let printer = NSPrinter(name: name) else { return }
        info.printer = printer
    }

    // MARK: Print info

    /// Builds the `NSPrintInfo` for the job. With the Citizen CY-02 driver the CY-02 papers are
    /// selected: "PR (4x6)x2" / "(6x4)x2" (multiple layout: two 10×15 cm photos per 15×20 cm sheet,
    /// cut by the printer) or "(6x8)" (one 15×20 cm photo per sheet). On other printers it falls
    /// back to plain 4×6″ / 6×8″ pages. Always borderless and at 100 %.
    static func makePrintInfo(kind: PrintJobKind, orientation: PageOrientation) -> NSPrintInfo {
        let info = loadSavedPrintInfo() ?? NSPrintInfo(dictionary: [:])
        selectCitizenPrinterIfAvailable(on: info)
        configure(info, kind: kind, orientation: orientation)
        return info
    }

    static func configure(_ info: NSPrintInfo, kind: PrintJobKind, orientation: PageOrientation) {
        if isCitizenCYPrinterName(info.printer.name) {
            let format = citizenFormat(kind: kind, orientation: orientation)
            info.paperName = NSPrinter.PaperName(rawValue: format.paperPPDName)
            if info.paperName?.rawValue == format.paperPPDName {
                // "PR (4x6)x2" (portrait page) and "(6x4)x2" (landscape page) already have the
                // right shape with Portrait orientation; "(6x8)" rotates with the page orientation.
                switch format {
                case .pairPortrait, .pairLandscape:
                    info.orientation = .portrait
                case .fullSheet:
                    info.orientation = orientation == .landscape ? .landscape : .portrait
                }
            } else {
                applyFallbackPaper(info, kind: kind, orientation: orientation)
            }
        } else {
            applyFallbackPaper(info, kind: kind, orientation: orientation)
        }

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

    /// Plain 4×6″ / 6×8″ pages for printers without the Citizen CY paper formats.
    private static func applyFallbackPaper(_ info: NSPrintInfo, kind: PrintJobKind, orientation: PageOrientation) {
        info.paperSize = kind == .photos10x15
            ? NSSize(width: PaperMetrics.photoPageWidthPt, height: PaperMetrics.photoPageHeightPt)
            : NSSize(width: PaperMetrics.paperWidthPt, height: PaperMetrics.paperHeightPt)
        info.orientation = orientation == .landscape ? .landscape : .portrait
    }

    /// The Citizen format actually selected on `info`, or nil when printing on another printer
    /// (or when the driver fell back to a plain paper size).
    static func activeCitizenFormat(kind: PrintJobKind, orientation: PageOrientation, info: NSPrintInfo) -> CitizenCYFormat? {
        guard isCitizenCYPrinterName(info.printer.name) else { return nil }
        let format = citizenFormat(kind: kind, orientation: orientation)
        return info.paperName?.rawValue == format.paperPPDName ? format : nil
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

    /// Shows the standard macOS print panel (application modal) with the right CY-02 preset.
    /// Two-up modes send one page per photo (the CY-02 prints two 10×15 cm photos on each
    /// 15×20 cm sheet and cuts them); the 15×20 mode sends one 15×20 cm page per photo.
    /// Every page is borderless, with the photo filling the paper edge to edge.
    /// Returns `true` when the job was sent to the printer or saved from the panel.
    @discardableResult
    static func run(sheets: [Sheet]) -> Bool {
        let pages = PrintPageBuilder.pages(from: sheets)
        guard !pages.isEmpty else { return false }
        let kind = jobKind(for: pages)
        let orientation = jobOrientation(for: pages)
        let info = makePrintInfo(kind: kind, orientation: orientation)
        let cyFormat = activeCitizenFormat(kind: kind, orientation: orientation, info: info)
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
            PrintReminderController(pageCount: pages.count, kind: kind, citizenFormat: cyFormat)
        )

        let success = operation.run()
        if success {
            savePrintInfo(info)
        }
        return success
    }

    /// Prints the event demo sheets: one 15×20 cm landscape page (20×15 cm) per sheet with
    /// 9 numbered thumbnails (3×3) on the `(6x8)` paper, borderless. Demo sheets are not
    /// counted as printed photos.
    @discardableResult
    static func runDemoSheets(pages: [[DemoPhotoReference]], eventName: String?) -> Bool {
        guard !pages.isEmpty else { return false }
        let info = makePrintInfo(kind: .photos15x20, orientation: .landscape)
        let cyFormat = activeCitizenFormat(kind: .photos15x20, orientation: .landscape, info: info)
        let paperName = cyFormat?.paperDisplayName ?? "6×8″ (20×15 cm)"
        let view = DemoSheetPagesView(
            pages: pages,
            eventName: eventName,
            frame: NSRect(origin: .zero, size: info.paperSize)
        )
        let operation = NSPrintOperation(view: view, printInfo: info)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.jobTitle = pages.count == 1
            ? "CitizenPrint – 1 folha demo 15×20 cm (horizontal, 9 miniaturas)"
            : "CitizenPrint – \(pages.count) folhas demo 15×20 cm (horizontal, 9 miniaturas por folha)"
        operation.printPanel.addAccessoryController(
            DemoPrintReminderController(sheetCount: pages.count, paperName: paperName)
        )
        let success = operation.run()
        if success {
            savePrintInfo(info)
        }
        return success
    }
}
