import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum AppAlert: Identifiable {
    case error(title: String, message: String)
    case pdfExported(url: URL, pagesDescription: String)

    var id: String {
        switch self {
        case .error(let title, let message): return "error|\(title)|\(message)"
        case .pdfExported(let url, _): return "pdf|\(url.path)"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    // MARK: State

    @Published var photos: [Photo] = []
    @Published var layoutMode: LayoutMode = .sideBySide { didSet { savePreferences() } }
    @Published private(set) var pendingImports: Int = 0
    @Published private(set) var isExporting: Bool = false
    @Published var alert: AppAlert?
    @Published var toastMessage: String?

    private var toastTask: Task<Void, Never>?
    private var importQueue: Task<Void, Never>?

    private init() {
        loadPreferences()
    }

    // MARK: Preferences

    private enum DefaultsKey {
        static let layoutMode = "CitizenPrint.layoutMode"
    }

    private var isLoadingPreferences = false

    private func loadPreferences() {
        // Assigning to the @Published properties below triggers their didSet observers,
        // so writes must be suspended while the stored values are being read.
        isLoadingPreferences = true
        defer { isLoadingPreferences = false }
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: DefaultsKey.layoutMode), let mode = LayoutMode(rawValue: raw) {
            layoutMode = mode
        }
    }

    private func savePreferences() {
        guard !isLoadingPreferences else { return }
        let defaults = UserDefaults.standard
        defaults.set(layoutMode.rawValue, forKey: DefaultsKey.layoutMode)
    }

    // MARK: Derived values

    var isImporting: Bool { pendingImports > 0 }

    /// True when every photo is printed alone on a full 15×20 cm sheet.
    var isFullSheetMode: Bool { layoutMode == .fullSheet }

    var sheets: [Sheet] {
        // The last photo is always duplicated for an odd count in the two-up modes: the CY-02
        // multiple-layout papers need complete pairs (two photos per 15×20 cm sheet).
        SheetBuilder.sheets(photos: photos, mode: layoutMode, duplicateLast: true)
    }

    /// Number of 15×20 cm sheets avoided by placing two photos on each sheet.
    var sheetsSaved: Int {
        max(photos.count - sheets.count, 0)
    }

    /// The physical pages sent to the printer. In the two-up modes every photo is its own
    /// 4×6″ page (the printer cuts each 10×15 cm photo); in the 15×20 mode every photo is a
    /// single 6×8″/8×6″ page.
    var printPages: [PrintPage] {
        PrintPageBuilder.pages(from: sheets)
    }

    var printButtonTitle: String {
        if isFullSheetMode {
            let count = sheets.count
            return count == 1 ? "Imprimir 1 folha" : "Imprimir \(count) folhas"
        }
        let count = printPages.count
        return count == 1 ? "Imprimir 1 foto" : "Imprimir \(count) fotos"
    }

    /// Note shown under the export button: the paper the user must confirm in the print panel.
    /// With a Citizen CY-02 installed it names the driver's paper ("PR (4x6)x2", "(6x4)x2" or "(6x8)").
    var printPaperHint: String {
        let currentPages = printPages
        guard !currentPages.isEmpty else { return "" }
        let kind = PrintController.jobKind(for: currentPages)
        let orientation = PrintController.jobOrientation(for: currentPages)
        if PrintController.hasCitizenCYPrinter {
            let paper = PrintController.citizenPaperDisplayName(kind: kind, orientation: orientation)
            return "No diálogo de impressão confirme o papel \(paper), sem margens e a 100 %."
        }
        return kind == .photos10x15
            ? "No diálogo de impressão confirme o papel 4×6″ (10×15 cm), sem margens e a 100 %."
            : "No diálogo de impressão confirme o papel 6×8″ (15×20 cm), sem margens e a 100 %."
    }

    var exportHelpText: String {
        isFullSheetMode
            ? "Guarda uma página PDF por folha 15×20 cm, pronta a imprimir ou arquivar (⇧⌘E)"
            : "Guarda uma página PDF 4×6″ (10×15 cm) por fotografia, pronta a imprimir ou arquivar (⇧⌘E)"
    }

    // MARK: Adding photos

    func presentOpenPanel() {
        let panel = NSOpenPanel()
        panel.title = "Adicionar fotografias"
        panel.message = isFullSheetMode
            ? "Escolha as fotografias para imprimir em 15×20 cm (uma fotografia 15×20 cm por folha)."
            : "Escolha as fotografias para imprimir em 10×15 cm (duas por cada 15×20 cm de rolo; a impressora corta cada foto)."
        panel.prompt = "Adicionar"
        panel.allowsMultipleSelection = true
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = PhotoLoader.panelContentTypes
        if panel.runModal() == .OK {
            addPhotos(urls: panel.urls)
        }
    }

    /// Adds image files (and images found directly inside dropped folders) to the list.
    func addPhotos(urls: [URL]) {
        let expanded = Self.expandedImageURLs(from: urls)
        guard !expanded.isEmpty else {
            if !urls.isEmpty {
                alert = .error(
                    title: "Ficheiros não suportados",
                    message: "Não foi encontrada nenhuma imagem compatível. Use JPEG, PNG, HEIC, TIFF, BMP, GIF ou WebP."
                )
            }
            return
        }

        var seen = Set(photos.map { $0.url.standardizedFileURL.path })
        let fresh = expanded.filter { url in
            let path = url.standardizedFileURL.path
            guard !seen.contains(path) else { return false }
            seen.insert(path)
            return true
        }
        guard !fresh.isEmpty else {
            showToast("Essas fotografias já estão na lista.")
            return
        }

        let skippedDuplicates = expanded.count - fresh.count
        pendingImports += 1

        // Batches are chained so that photos always keep the order in which they were added,
        // even if the user drops new files while a previous batch is still being prepared.
        let previousBatch = importQueue
        importQueue = Task { [weak self] in
            await previousBatch?.value
            let loaded: [Photo] = await Task.detached(priority: .userInitiated) {
                fresh.compactMap { PhotoLoader.makePhoto(url: $0) }
            }.value
            guard let self else { return }

            self.photos.append(contentsOf: loaded)
            self.pendingImports = max(0, self.pendingImports - 1)

            let failed = fresh.count - loaded.count
            if failed > 0 {
                self.alert = .error(
                    title: "Algumas fotografias não foram lidas",
                    message: loaded.isEmpty
                        ? "Nenhum dos \(fresh.count) ficheiros pôde ser lido como imagem."
                        : "\(failed) de \(fresh.count) ficheiro(s) não puderam ser lidos e foram ignorados."
                )
            } else if skippedDuplicates > 0 {
                self.showToast(skippedDuplicates == 1
                               ? "1 fotografia repetida foi ignorada."
                               : "\(skippedDuplicates) fotografias repetidas foram ignoradas.")
            }
        }
    }

    private static func expandedImageURLs(from urls: [URL]) -> [URL] {
        var result: [URL] = []
        let fileManager = FileManager.default
        for url in urls {
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
                let contents = (try? fileManager.contentsOfDirectory(
                    at: url,
                    includingPropertiesForKeys: [.isRegularFileKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]
                )) ?? []
                let images = contents
                    .filter { PhotoLoader.isSupported($0) }
                    .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
                result.append(contentsOf: images)
            } else if PhotoLoader.isSupported(url) {
                result.append(url)
            }
        }
        return result
    }

    // MARK: Editing the list

    func removePhoto(id: UUID) {
        withAnimation(.easeInOut(duration: 0.18)) {
            photos.removeAll { $0.id == id }
        }
    }

    func clearAll() {
        guard !photos.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            photos.removeAll()
        }
    }

    func rotatePhoto(id: UUID, by degrees: Int) {
        guard let index = photos.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            photos[index] = photos[index].rotated(by: degrees)
        }
    }

    func movePhotos(from source: IndexSet, to destination: Int) {
        photos.move(fromOffsets: source, toOffset: destination)
    }

    func movePhoto(id: UUID, offset: Int) {
        guard let index = photos.firstIndex(where: { $0.id == id }) else { return }
        let target = index + offset
        guard photos.indices.contains(target) else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            photos.swapAt(index, target)
        }
    }

    // MARK: Printing

    func printSheets() {
        guard !photos.isEmpty else { return }
        let currentSheets = sheets
        let pagesCount = PrintPageBuilder.pages(from: currentSheets).count
        let success = PrintController.run(sheets: currentSheets)
        if success {
            if isFullSheetMode {
                showToast(currentSheets.count == 1
                          ? "1 folha 15×20 cm enviada para a impressora."
                          : "\(currentSheets.count) folhas 15×20 cm enviadas para a impressora.")
            } else {
                showToast(pagesCount == 1
                          ? "1 foto 10×15 cm enviada para a impressora (corte automático)."
                          : "\(pagesCount) fotos 10×15 cm enviadas para a impressora (corte automático).")
            }
        }
    }

    // MARK: PDF export

    func exportPDF() {
        guard !photos.isEmpty, !isExporting else { return }
        let pagesToExport = printPages
        guard !pagesToExport.isEmpty else { return }
        let fullSheetMode = isFullSheetMode

        let panel = NSSavePanel()
        panel.title = fullSheetMode ? "Exportar folhas 15×20 cm em PDF" : "Exportar fotografias 10×15 cm em PDF"
        panel.prompt = "Exportar"
        panel.message = fullSheetMode
            ? "Cada página do PDF é uma folha 15×20 cm (6×8″), pronta a imprimir."
            : "Cada página do PDF é uma fotografia 10×15 cm (4×6″), impressa e cortada individualmente pela impressora."
        panel.nameFieldStringValue = defaultPDFFileName(fullSheetMode: fullSheetMode)
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let pagesDescription: String = fullSheetMode
            ? (pagesToExport.count == 1 ? "1 folha 15×20 cm" : "\(pagesToExport.count) folhas 15×20 cm")
            : (pagesToExport.count == 1 ? "1 foto 10×15 cm" : "\(pagesToExport.count) fotos 10×15 cm")
        isExporting = true
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try PDFExporter.export(pages: pagesToExport, to: url) { photo in
                        PhotoLoader.fullImage(for: photo, maxPixel: PaperMetrics.maxSourcePixel)
                    }
                }.value
                isExporting = false
                alert = .pdfExported(url: url, pagesDescription: pagesDescription)
            } catch {
                try? FileManager.default.removeItem(at: url)
                isExporting = false
                alert = .error(title: "Não foi possível exportar o PDF", message: error.localizedDescription)
            }
        }
    }

    private func defaultPDFFileName(fullSheetMode: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return fullSheetMode
            ? "CitizenPrint-15x20-\(formatter.string(from: Date())).pdf"
            : "CitizenPrint-10x15-\(formatter.string(from: Date())).pdf"
    }

    // MARK: Toast

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            toastMessage = message
        }
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                self?.toastMessage = nil
            }
        }
    }
}
