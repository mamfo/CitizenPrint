import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum WorkspaceMode: String {
    case photos
    case event
}

enum AppAlert: Identifiable {
    case error(title: String, message: String)
    case pdfExported(url: URL, pagesDescription: String)
    case licenseRequired(message: String)
    case confirmEventPrint(count: Int)
    case confirmSimulatedPrint(count: Int, eventName: String)
    case confirmFinishEvent(name: String, totalPhotos: Int)
    case confirmClearEventHistory(eventName: String)
    case eventExported(url: URL, eventName: String, totalPhotos: Int)

    var id: String {
        switch self {
        case .error(let title, let message): return "error|\(title)|\(message)"
        case .pdfExported(let url, _): return "pdf|\(url.path)"
        case .licenseRequired(let message): return "license|\(message)"
        case .confirmEventPrint(let count): return "confirmPrint|\(count)"
        case .confirmSimulatedPrint(let count, let name): return "confirmSimulated|\(name)|\(count)"
        case .confirmFinishEvent(let name, let totalPhotos): return "confirmFinish|\(name)|\(totalPhotos)"
        case .confirmClearEventHistory(let name): return "clearHistory|\(name)"
        case .eventExported(let url, _, _): return "eventExported|\(url.path)"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    // MARK: State

    @Published var photos: [Photo] = []
    @Published var layoutMode: LayoutMode = .sideBySide { didSet { savePreferences() } }
    @Published var workspaceMode: WorkspaceMode = .photos { didSet { savePreferences() } }
    @Published private(set) var pendingImports: Int = 0
    @Published private(set) var isExporting: Bool = false
    @Published var alert: AppAlert?
    @Published var toastMessage: String?

    // Evento / fotografias por número
    @Published private(set) var eventArchive = EventArchive()
    @Published private(set) var eventFolderURL: URL?
    @Published var eventNumbersText: String = ""
    @Published private(set) var eventEntries: [EventNumberEntry] = []

    private var toastTask: Task<Void, Never>?
    private var importQueue: Task<Void, Never>?
    private let eventStore = EventStore()
    private var eventLoadTask: Task<Void, Never>?
    private var eventLoadGeneration: Int = 0
    private var eventPhotoCache: [String: Photo] = [:]

    private init() {
        AppPaths.migrateLegacyDataIfNeeded()
        loadPreferences()
        eventArchive = eventStore.load()
        if let path = UserDefaults.standard.string(forKey: DefaultsKey.eventFolderPath) {
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue {
                eventFolderURL = URL(fileURLWithPath: path, isDirectory: true)
            }
        }
        refreshEventSelection()
    }

    // MARK: Preferences

    private enum DefaultsKey {
        static let layoutMode = "CitizenPrint.layoutMode"
        static let workspaceMode = "CitizenPrint.workspaceMode"
        static let eventFolderPath = "CitizenPrint.eventFolderPath"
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
        if let raw = defaults.string(forKey: DefaultsKey.workspaceMode), let mode = WorkspaceMode(rawValue: raw) {
            workspaceMode = mode
        }
    }

    private func savePreferences() {
        guard !isLoadingPreferences else { return }
        let defaults = UserDefaults.standard
        defaults.set(layoutMode.rawValue, forKey: DefaultsKey.layoutMode)
        defaults.set(workspaceMode.rawValue, forKey: DefaultsKey.workspaceMode)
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

    // MARK: Event derived values

    var activeEvent: EventRecord? { eventArchive.activeEvent }
    var finishedEvents: [EventRecord] { eventArchive.finishedEvents }
    var eventFoundPhotos: [Photo] { eventEntries.compactMap(\.photo) }
    var eventFoundNumbers: [Int] { eventEntries.compactMap { $0.photo != nil ? $0.number : nil } }
    /// Números em falta (únicos, pela ordem de entrada) para não repetir o aviso quando
    /// o mesmo número foi escrito várias vezes.
    var eventMissingNumbers: [Int] {
        var seen = Set<Int>()
        var missing: [Int] = []
        for entry in eventEntries where entry.url == nil || entry.failed {
            if seen.insert(entry.number).inserted { missing.append(entry.number) }
        }
        return missing
    }
    var eventHasPendingPhotos: Bool { eventEntries.contains { $0.url != nil && $0.photo == nil && !$0.failed } }
    var eventSelectedCount: Int { eventFoundPhotos.count }
    var eventRequestedCount: Int { eventEntries.count }
    var eventPrintButtonTitle: String {
        let count = eventSelectedCount
        if count == 0 { return "Imprimir" }
        return count == 1 ? "Imprimir 1 foto" : "Imprimir \(count) fotos"
    }
    var eventPrintsNewestFirst: [EventPrintRecord] {
        Array((activeEvent?.prints ?? []).reversed())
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

    func printCurrentJob() {
        switch workspaceMode {
        case .photos: printSheets()
        case .event: requestEventPrint()
        }
    }

    func printSheets() {
        guard !photos.isEmpty else { return }
        guard LicensePolicy.allowsPrinting(photoCount: photos.count, licensed: LicenseManager.shared.isLicensed) else {
            showLicenseRequired("O modo limitado permite imprimir até \(LicensePolicy.maxUnlicensedPhotosPerJob) fotografias por trabalho. Ative a licença nas Definições para imprimir sem limite.")
            return
        }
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
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("A exportação PDF está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        guard !isExporting else { return }
        let sourcePhotos = workspaceMode == .event ? eventFoundPhotos : photos
        guard !sourcePhotos.isEmpty else { return }
        let sourceSheets = SheetBuilder.sheets(photos: sourcePhotos, mode: layoutMode, duplicateLast: true)
        let pagesToExport = PrintPageBuilder.pages(from: sourceSheets)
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
            ? "FotoPrint-15x20-\(formatter.string(from: Date())).pdf"
            : "FotoPrint-10x15-\(formatter.string(from: Date())).pdf"
    }

    // MARK: Event (fotografias por número)

    func chooseEventFolder() {
        let panel = NSOpenPanel()
        panel.title = "Escolher pasta das fotografias"
        panel.message = "Escolha a pasta com as fotografias numeradas (ex.: 101.jpg, 102.jpg)."
        panel.prompt = "Selecionar"
        panel.allowedContentTypes = [.folder]
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            setEventFolder(url)
        }
    }

    func setEventFolder(_ url: URL?) {
        eventFolderURL = url
        if let url {
            UserDefaults.standard.set(url.path, forKey: DefaultsKey.eventFolderPath)
        } else {
            UserDefaults.standard.removeObject(forKey: DefaultsKey.eventFolderPath)
        }
        eventPhotoCache.removeAll()
        refreshEventSelection()
    }

    func updateEventNumbersText(_ text: String) {
        guard text != eventNumbersText else { return }
        eventNumbersText = text
        refreshEventSelection()
    }

    /// Renomeia as fotografias da pasta actual, por ordem de nome, para 1.jpg, 2.jpg, …
    /// (sem zeros à esquerda; extensão original mantida). Pede confirmação e o número inicial.
    func requestRenameEventPhotos() {
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("O modo Evento está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        guard let folder = eventFolderURL else {
            alert = .error(
                title: "Sem pasta selecionada",
                message: "Escolha primeiro a pasta das fotografias antes de as renomear."
            )
            return
        }
        let files = PhotoRenamer.imageFiles(in: folder)
        guard !files.isEmpty else {
            alert = .error(
                title: "Sem fotografias para renomear",
                message: "Não foram encontradas imagens suportadas na pasta «\(folder.lastPathComponent)»."
            )
            return
        }

        let nsAlert = NSAlert()
        nsAlert.messageText = "Renomear fotografias para números"
        nsAlert.informativeText = "Serão renomeadas \(files.count == 1 ? "1 fotografia" : "\(files.count) fotografias") em «\(folder.lastPathComponent)», por ordem de nome, para números sequenciais sem zeros à esquerda (ex.: 1.jpg, 2.jpg, …). Os nomes originais são substituídos e os números escritos são limpos."
        nsAlert.alertStyle = .warning
        nsAlert.addButton(withTitle: "Renomear")
        nsAlert.addButton(withTitle: "Cancelar")

        let startField = NSTextField(frame: NSRect(x: 112, y: 4, width: 108, height: 24))
        startField.stringValue = "1"
        startField.alignment = .right
        startField.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        startField.placeholderString = "1"
        let startLabel = NSTextField(labelWithString: "Começar no número:")
        startLabel.frame = NSRect(x: 0, y: 8, width: 106, height: 18)
        startLabel.font = .systemFont(ofSize: 12)
        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 230, height: 32))
        accessory.addSubview(startLabel)
        accessory.addSubview(startField)
        nsAlert.accessoryView = accessory
        nsAlert.window.initialFirstResponder = startField

        guard nsAlert.runModal() == .alertFirstButtonReturn else { return }

        let startText = startField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !startText.isEmpty,
              startText.allSatisfy({ $0.isASCII && $0.isNumber }),
              startText.first != "0",
              let start = Int(startText), start >= 1 else {
            alert = .error(
                title: "Número inicial inválido",
                message: "Indique um número inteiro positivo, sem zeros à esquerda (por exemplo 1 ou 101)."
            )
            return
        }

        do {
            let result = try PhotoRenamer.rename(files: files, start: start)
            eventNumbersText = ""
            eventPhotoCache.removeAll()
            refreshEventSelection()
            showToast(result.renamedCount == 1
                      ? "1 fotografia renomeada para \(result.firstNumber)."
                      : "\(result.renamedCount) fotografias renomeadas para \(result.firstNumber)…\(result.lastNumber).")
        } catch {
            alert = .error(title: "Não foi possível renomear as fotografias", message: error.localizedDescription)
        }
    }

    /// Relê os números e a pasta, actualiza a grelha e carrega as miniaturas em segundo plano.
    private func refreshEventSelection() {
        eventLoadTask?.cancel()
        eventLoadGeneration += 1
        let generation = eventLoadGeneration
        let numbers = PhotoNumbering.parseNumbers(eventNumbersText)

        guard let folder = eventFolderURL else {
            eventEntries = numbers.map { EventNumberEntry(number: $0, url: nil, photo: nil) }
            return
        }

        let urls = PhotoNumbering.resolve(numbers: numbers, inFolder: folder)
        var entries: [EventNumberEntry] = []
        var pending: [(id: UUID, number: Int, url: URL)] = []
        for number in numbers {
            if let url = urls[number] {
                if let cached = eventPhotoCache[url.standardizedFileURL.path] {
                    entries.append(EventNumberEntry(number: number, url: url, photo: cached))
                } else {
                    let entry = EventNumberEntry(number: number, url: url, photo: nil)
                    entries.append(entry)
                    pending.append((id: entry.id, number: number, url: url))
                }
            } else {
                entries.append(EventNumberEntry(number: number, url: nil, photo: nil))
            }
        }
        eventEntries = entries
        guard !pending.isEmpty else { return }

        let itemsToLoad = pending
        eventLoadTask = Task { [weak self] in
            let loaded: [(id: UUID, number: Int, url: URL, photo: Photo?)] = await Task.detached(priority: .userInitiated) {
                itemsToLoad.map { item in
                    (id: item.id, number: item.number, url: item.url, photo: PhotoLoader.makePhoto(url: item.url))
                }
            }.value
            guard !Task.isCancelled, let self, generation == self.eventLoadGeneration else { return }
            var updated = self.eventEntries
            for item in loaded {
                guard let index = updated.firstIndex(where: { $0.id == item.id }) else { continue }
                updated[index].photo = item.photo
                updated[index].failed = (item.photo == nil)
                if let photo = item.photo {
                    self.eventPhotoCache[item.url.standardizedFileURL.path] = photo
                }
            }
            self.eventEntries = updated
        }
    }

    func startEvent(named name: String) {
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("O modo Evento está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        let previous = eventArchive
        var updated = eventArchive
        do {
            let event = try updated.startEvent(name: name)
            do {
                try eventStore.save(updated)
            } catch {
                eventArchive = previous
                alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
                return
            }
            eventArchive = updated
            showToast("Evento «\(event.name)» iniciado.")
        } catch let error as EventArchiveError {
            alert = .error(title: "Não foi possível iniciar o evento", message: error.localizedDescription)
        } catch {
            alert = .error(title: "Não foi possível iniciar o evento", message: error.localizedDescription)
        }
    }

    func requestFinishEvent() {
        guard let event = activeEvent else { return }
        alert = .confirmFinishEvent(name: event.name, totalPhotos: event.totalPhotos)
    }

    /// Abre o painel para guardar os totais do evento e termina-o depois de gravar o ficheiro.
    func confirmFinishEventExport() {
        guard let active = activeEvent else { return }
        let endDate = Date()
        let finished = active.finished(at: endDate)

        let panel = NSSavePanel()
        panel.title = "Exportar totais do evento"
        panel.prompt = "Exportar e terminar"
        panel.message = "Escolha onde guardar os totais do evento «\(active.name)»."
        panel.canCreateDirectories = true
        var format: EventExportFormat = .csv
        let contentType: (EventExportFormat) -> UTType = { format in
            format == .csv ? .commaSeparatedText : .json
        }
        panel.allowedContentTypes = [contentType(format)]
        panel.nameFieldStringValue = EventExporter.suggestedFileName(for: finished, format: format)

        let accessory = EventExportAccessory(initialFormat: format)
        accessory.onChange = { newFormat in
            format = newFormat
            panel.allowedContentTypes = [contentType(newFormat)]
            let stem = (panel.nameFieldStringValue as NSString).deletingPathExtension
            panel.nameFieldStringValue = "\(stem).\(newFormat.fileExtension)"
        }
        panel.accessoryView = accessory.view

        guard panel.runModal() == .OK, var url = panel.url else { return }
        if url.pathExtension.lowercased() != format.fileExtension {
            url = url.deletingPathExtension().appendingPathExtension(format.fileExtension)
        }

        do {
            let data = try EventExporter.data(for: finished, format: format)
            try data.write(to: url, options: .atomic)
        } catch {
            alert = .error(title: "Não foi possível exportar os totais", message: error.localizedDescription)
            return
        }

        let previous = eventArchive
        var updated = eventArchive
        do {
            _ = try updated.finishActiveEvent(at: endDate)
        } catch {
            alert = .error(title: "Não foi possível terminar o evento", message: error.localizedDescription)
            return
        }
        do {
            try eventStore.save(updated)
        } catch {
            eventArchive = previous
            alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
            return
        }
        eventArchive = updated
        eventNumbersText = ""
        refreshEventSelection()
        alert = .eventExported(url: url, eventName: finished.name, totalPhotos: finished.totalPhotos)
    }

    func requestEventPrint() {
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("O modo Evento está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        guard activeEvent != nil else {
            alert = .error(title: "Sem evento activo", message: "Inicie um evento na barra lateral antes de imprimir para que as fotografias fiquem registadas.")
            return
        }
        guard !eventHasPendingPhotos else { return }
        let foundCount = eventSelectedCount
        guard foundCount > 0 else {
            alert = .error(title: "Sem fotografias para imprimir", message: "Escolha a pasta das fotografias e introduza números que existam nessa pasta.")
            return
        }
        alert = .confirmEventPrint(count: foundCount)
    }

    /// Imprime as folhas demo 15×20 cm na horizontal (20×15 cm): todas as fotografias
    /// numeradas da pasta, 9 miniaturas por folha (3×3), cada uma com o número da fotografia.
    /// Não conta no evento.
    func requestPrintDemoSheets() {
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("O modo Evento está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        guard let folder = eventFolderURL else {
            alert = .error(
                title: "Sem pasta selecionada",
                message: "Escolha primeiro a pasta das fotografias para imprimir a folha demo."
            )
            return
        }
        let numbered = PhotoNumbering.numberedFiles(inFolder: folder)
        guard !numbered.isEmpty else {
            alert = .error(
                title: "Sem fotografias numeradas",
                message: "A pasta «\(folder.lastPathComponent)» não tem fotografias com nomes numéricos (ex.: 1.jpg, 2.jpg…). Use «Renomear fotos…» primeiro."
            )
            return
        }
        let references = numbered.map { DemoPhotoReference(number: $0.number, url: $0.url) }
        let pages = DemoSheetRenderer.paginate(references)
        let success = PrintController.runDemoSheets(pages: pages, eventName: activeEvent?.name)
        if success {
            let sheetsText = pages.count == 1 ? "1 folha demo 15×20 cm enviada" : "\(pages.count) folhas demo 15×20 cm enviadas"
            showToast("\(sheetsText) para a impressora (9 miniaturas numeradas por folha, 3×3).")
        }
    }

    func confirmEventPrint() {
        let photosToPrint = eventFoundPhotos
        let numbers = eventFoundNumbers
        guard !photosToPrint.isEmpty, let event = activeEvent else { return }
        let currentSheets = SheetBuilder.sheets(photos: photosToPrint, mode: layoutMode, duplicateLast: true)
        let success = PrintController.run(sheets: currentSheets)
        guard success else { return }

        let previous = eventArchive
        var updated = eventArchive
        do {
            _ = try updated.appendPrint(numbers: numbers)
        } catch {
            alert = .error(title: "Não foi possível registar a impressão", message: error.localizedDescription)
            return
        }
        do {
            try eventStore.save(updated)
        } catch {
            eventArchive = previous
            alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
            return
        }
        eventArchive = updated
        eventNumbersText = ""
        refreshEventSelection()
        showToast(numbers.count == 1
                  ? "1 foto registada no evento «\(event.name)»."
                  : "\(numbers.count) fotos registadas no evento «\(event.name)».")
    }

    /// Pede confirmação para registar uma impressão simulada (teste, sem enviar para a impressora).
    func requestSimulatedPrint() {
        guard LicenseManager.shared.isLicensed else {
            showLicenseRequired("O modo Evento está disponível apenas com uma licença activa. Ative a licença nas Definições (⌘,).")
            return
        }
        guard let event = activeEvent else {
            alert = .error(title: "Sem evento activo", message: "Inicie um evento na barra lateral antes de registar a impressão simulada.")
            return
        }
        guard !eventHasPendingPhotos else { return }
        let foundCount = eventSelectedCount
        guard foundCount > 0 else {
            alert = .error(title: "Sem fotografias para simular", message: "Escolha a pasta das fotografias e introduza números que existam nessa pasta.")
            return
        }
        alert = .confirmSimulatedPrint(count: foundCount, eventName: event.name)
    }

    /// Regista no evento as fotografias encontradas como uma impressão simulada (teste).
    /// Não abre o diálogo de impressão nem envia nada para a impressora; o registo fica
    /// marcado como simulado no histórico e na exportação JSON.
    func confirmSimulatedPrint() {
        let numbers = eventFoundNumbers
        guard !numbers.isEmpty, let event = activeEvent else { return }
        let previous = eventArchive
        var updated = eventArchive
        do {
            _ = try updated.appendPrint(numbers: numbers, simulated: true)
        } catch {
            alert = .error(title: "Não foi possível registar a impressão simulada", message: error.localizedDescription)
            return
        }
        do {
            try eventStore.save(updated)
        } catch {
            eventArchive = previous
            alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
            return
        }
        eventArchive = updated
        eventNumbersText = ""
        refreshEventSelection()
        showToast(numbers.count == 1
                  ? "1 foto registada como impressão simulada no evento «\(event.name)»."
                  : "\(numbers.count) fotos registadas como impressão simulada no evento «\(event.name)».")
    }

    func refillEventNumbers(from print: EventPrintRecord) {
        updateEventNumbersText(print.numbers.map(String.init).joined(separator: "\n"))
    }

    func deleteEventPrint(id: UUID) {
        let previous = eventArchive
        var updated = eventArchive
        guard updated.deletePrint(id: id) else { return }
        do {
            try eventStore.save(updated)
        } catch {
            eventArchive = previous
            alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
            return
        }
        eventArchive = updated
    }

    func requestClearEventHistory() {
        guard let event = activeEvent, !event.prints.isEmpty else { return }
        alert = .confirmClearEventHistory(eventName: event.name)
    }

    func clearEventHistory() {
        let previous = eventArchive
        var updated = eventArchive
        guard updated.clearActivePrints() else { return }
        do {
            try eventStore.save(updated)
        } catch {
            eventArchive = previous
            alert = .error(title: "Não foi possível guardar o evento", message: error.localizedDescription)
            return
        }
        eventArchive = updated
        showToast("Registos do evento eliminados.")
    }

    private func showLicenseRequired(_ message: String) {
        alert = .licenseRequired(message: message)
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

/// Acessório do painel de gravação do evento: escolhe entre CSV e JSON e actualiza
/// a extensão do nome do ficheiro.
final class EventExportAccessory: NSObject {
    let view: NSView
    private let popup: NSPopUpButton
    var onChange: ((EventExportFormat) -> Void)?

    init(initialFormat: EventExportFormat) {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 40))
        let label = NSTextField(labelWithString: "Formato:")
        label.font = .systemFont(ofSize: 12)
        label.frame = NSRect(x: 0, y: 12, width: 58, height: 18)
        let popup = NSPopUpButton(frame: NSRect(x: 62, y: 7, width: 248, height: 26), pullsDown: false)
        popup.addItems(withTitles: EventExportFormat.allCases.map(\.title))
        if let index = EventExportFormat.allCases.firstIndex(of: initialFormat) {
            popup.selectItem(at: index)
        }
        container.addSubview(label)
        container.addSubview(popup)
        self.view = container
        self.popup = popup
        super.init()
        popup.target = self
        popup.action = #selector(formatChanged)
    }

    @objc private func formatChanged() {
        let index = popup.indexOfSelectedItem
        guard index >= 0, index < EventExportFormat.allCases.count else { return }
        onChange?(EventExportFormat.allCases[index])
    }
}
