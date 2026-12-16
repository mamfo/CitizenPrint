import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum AppAlert: Identifiable {
    case error(title: String, message: String)
    case pdfExported(url: URL, sheetCount: Int)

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
    @Published var cropToFill: Bool = true { didSet { savePreferences() } }
    @Published var duplicateLast: Bool = true { didSet { savePreferences() } }
    @Published var printCutMarks: Bool = false { didSet { savePreferences() } }
    @Published var showCutGuides: Bool = true { didSet { savePreferences() } }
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
        static let cropToFill = "CitizenPrint.cropToFill"
        static let duplicateLast = "CitizenPrint.duplicateLast"
        static let printCutMarks = "CitizenPrint.printCutMarks"
        static let showCutGuides = "CitizenPrint.showCutGuides"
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
        if defaults.object(forKey: DefaultsKey.cropToFill) != nil { cropToFill = defaults.bool(forKey: DefaultsKey.cropToFill) }
        if defaults.object(forKey: DefaultsKey.duplicateLast) != nil { duplicateLast = defaults.bool(forKey: DefaultsKey.duplicateLast) }
        if defaults.object(forKey: DefaultsKey.printCutMarks) != nil { printCutMarks = defaults.bool(forKey: DefaultsKey.printCutMarks) }
        if defaults.object(forKey: DefaultsKey.showCutGuides) != nil { showCutGuides = defaults.bool(forKey: DefaultsKey.showCutGuides) }
    }

    private func savePreferences() {
        guard !isLoadingPreferences else { return }
        let defaults = UserDefaults.standard
        defaults.set(layoutMode.rawValue, forKey: DefaultsKey.layoutMode)
        defaults.set(cropToFill, forKey: DefaultsKey.cropToFill)
        defaults.set(duplicateLast, forKey: DefaultsKey.duplicateLast)
        defaults.set(printCutMarks, forKey: DefaultsKey.printCutMarks)
        defaults.set(showCutGuides, forKey: DefaultsKey.showCutGuides)
    }

    // MARK: Derived values

    var isImporting: Bool { pendingImports > 0 }

    /// True when every photo is printed alone on a full 15×20 cm sheet.
    var isFullSheetMode: Bool { layoutMode == .fullSheet }

    var sheets: [Sheet] {
        SheetBuilder.sheets(photos: photos, mode: layoutMode, duplicateLast: duplicateLast)
    }

    /// Number of 15×20 cm sheets avoided by placing two photos on each sheet.
    var sheetsSaved: Int {
        max(photos.count - sheets.count, 0)
    }

    var printButtonTitle: String {
        let count = sheets.count
        return count == 1 ? "Imprimir 1 folha" : "Imprimir \(count) folhas"
    }

    // MARK: Adding photos

    func presentOpenPanel() {
        let panel = NSOpenPanel()
        panel.title = "Adicionar fotografias"
        panel.message = isFullSheetMode
            ? "Escolha as fotografias para imprimir em folhas 15×20 cm (uma fotografia 15×20 cm por folha)."
            : "Escolha as fotografias para imprimir em folhas 15×20 cm (duas fotos 10×15 cm por folha)."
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
        let success = PrintController.run(sheets: currentSheets, cropToFill: cropToFill, cutMarks: printCutMarks)
        if success {
            showToast(currentSheets.count == 1
                      ? "1 folha enviada para a impressora."
                      : "\(currentSheets.count) folhas enviadas para a impressora.")
        }
    }

    // MARK: PDF export

    func exportPDF() {
        guard !photos.isEmpty, !isExporting else { return }
        let sheetsToExport = sheets
        guard !sheetsToExport.isEmpty else { return }

        let panel = NSSavePanel()
        panel.title = "Exportar folhas em PDF"
        panel.prompt = "Exportar"
        panel.message = isFullSheetMode
            ? "Cada página do PDF é uma folha 15×20 cm com uma fotografia 15×20 cm, pronta a imprimir."
            : "Cada página do PDF é uma folha 15×20 cm com duas fotos 10×15 cm, pronta a imprimir."
        panel.nameFieldStringValue = defaultPDFFileName()
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let crops = cropToFill
        let marks = printCutMarks
        isExporting = true
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try PDFExporter.export(sheets: sheetsToExport, cropToFill: crops, cutMarks: marks, to: url) { photo in
                        PhotoLoader.fullImage(for: photo, maxPixel: PaperMetrics.maxSourcePixel)
                    }
                }.value
                isExporting = false
                alert = .pdfExported(url: url, sheetCount: sheetsToExport.count)
            } catch {
                try? FileManager.default.removeItem(at: url)
                isExporting = false
                alert = .error(title: "Não foi possível exportar o PDF", message: error.localizedDescription)
            }
        }
    }

    private func defaultPDFFileName() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "CitizenPrint-15x20-\(formatter.string(from: Date())).pdf"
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
