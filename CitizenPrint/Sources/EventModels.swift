import Foundation

// MARK: - Caminhos da app

enum AppPaths {
    private static var applicationSupportBase: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
    }

    /// Pasta de dados da app: `~/Library/Application Support/FotoPrint`.
    static var supportDirectory: URL {
        applicationSupportBase.appendingPathComponent("FotoPrint", isDirectory: true)
    }

    /// Pasta antiga (versão CitizenPrint), migrada automaticamente na primeira execução do FotoPrint.
    static var legacySupportDirectory: URL {
        applicationSupportBase.appendingPathComponent("CitizenPrint", isDirectory: true)
    }

    /// Move os dados da versão CitizenPrint (licença, eventos, preferências de ficheiros) para
    /// a pasta FotoPrint uma única vez. Se a pasta nova já existir, junta apenas o que faltar e
    /// remove a antiga para não ressuscitar licenças/eventos apagados.
    static func migrateLegacyDataIfNeeded() {
        migrateLegacyData(from: legacySupportDirectory, to: supportDirectory)
    }

    static func migrateLegacyData(from old: URL, to new: URL) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: old.path) else { return }
        let parent = new.deletingLastPathComponent()
        try? fm.createDirectory(at: parent, withIntermediateDirectories: true)

        if !fm.fileExists(atPath: new.path) {
            do {
                try fm.moveItem(at: old, to: new)
                return
            } catch {
                try? fm.createDirectory(at: new, withIntermediateDirectories: true)
            }
        }

        var allMoved = true
        let items = (try? fm.contentsOfDirectory(at: old, includingPropertiesForKeys: nil)) ?? []
        for item in items {
            let destination = new.appendingPathComponent(item.lastPathComponent)
            if fm.fileExists(atPath: destination.path) { continue }
            do {
                try fm.moveItem(at: item, to: destination)
            } catch {
                allMoved = false
            }
        }
        if allMoved {
            try? fm.removeItem(at: old)
        }
    }

    @discardableResult
    static func ensureSupportDirectory() throws -> URL {
        migrateLegacyDataIfNeeded()
        let dir = supportDirectory
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var eventsFileURL: URL {
        supportDirectory.appendingPathComponent("eventos.json")
    }

    static var licenseFileURL: URL {
        supportDirectory.appendingPathComponent("licenca.txt")
    }

    static var revocationsCacheURL: URL {
        supportDirectory.appendingPathComponent("revogadas.txt")
    }
}

// MARK: - Eventos

/// Um lote de fotografias impressas com sucesso durante um evento.
struct EventPrintRecord: Codable, Identifiable, Equatable {
    let id: UUID
    var date: Date
    var numbers: [Int]
    /// `true` quando o registo foi criado pelo modo de teste «impressão simulada»
    /// (não foi enviado nada para a impressora). `nil`/`false` = impressão real.
    var simulated: Bool?

    init(id: UUID = UUID(), date: Date = Date(), numbers: [Int], simulated: Bool = false) {
        self.id = id
        self.date = date
        self.numbers = numbers
        self.simulated = simulated ? true : nil
    }

    var total: Int { numbers.count }
    var isSimulated: Bool { simulated == true }
}

/// Sessão de um evento: nome, início, fim (quando terminado) e registos de impressão.
struct EventRecord: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var startedAt: Date
    var endedAt: Date?
    var prints: [EventPrintRecord]

    init(id: UUID = UUID(), name: String, startedAt: Date = Date(), endedAt: Date? = nil, prints: [EventPrintRecord] = []) {
        self.id = id
        self.name = name
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.prints = prints
    }

    var isActive: Bool { endedAt == nil }
    var totalPhotos: Int { prints.reduce(0) { $0 + $1.total } }
    var totalPrintSessions: Int { prints.count }

    func finished(at date: Date) -> EventRecord {
        var copy = self
        copy.endedAt = date
        return copy
    }
}

enum EventArchiveError: LocalizedError, Equatable {
    case alreadyActive
    case noActiveEvent
    case emptyName

    var errorDescription: String? {
        switch self {
        case .alreadyActive: return "Já existe um evento activo. Termine-o antes de iniciar outro."
        case .noActiveEvent: return "Não há nenhum evento activo."
        case .emptyName: return "Indique um nome para o evento."
        }
    }
}

/// Arquivo persistente de eventos (activo e terminados).
struct EventArchive: Codable, Equatable {
    var events: [EventRecord] = []

    init(events: [EventRecord] = []) {
        self.events = events
    }

    var activeEvent: EventRecord? {
        events.last(where: { $0.endedAt == nil })
    }

    var finishedEvents: [EventRecord] {
        events.filter { $0.endedAt != nil }
    }

    private var activeIndex: Int? {
        events.lastIndex(where: { $0.endedAt == nil })
    }

    @discardableResult
    mutating func startEvent(name: String, at date: Date = Date()) throws -> EventRecord {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw EventArchiveError.emptyName }
        guard activeEvent == nil else { throw EventArchiveError.alreadyActive }
        let event = EventRecord(name: trimmed, startedAt: date)
        events.append(event)
        return event
    }

    @discardableResult
    mutating func appendPrint(numbers: [Int], at date: Date = Date(), simulated: Bool = false) throws -> EventPrintRecord {
        guard let index = activeIndex else { throw EventArchiveError.noActiveEvent }
        let record = EventPrintRecord(date: date, numbers: numbers, simulated: simulated)
        events[index].prints.append(record)
        return record
    }

    @discardableResult
    mutating func deletePrint(id: UUID) -> Bool {
        guard let index = activeIndex,
              let printIndex = events[index].prints.firstIndex(where: { $0.id == id }) else { return false }
        events[index].prints.remove(at: printIndex)
        return true
    }

    @discardableResult
    mutating func clearActivePrints() -> Bool {
        guard let index = activeIndex, !events[index].prints.isEmpty else { return false }
        events[index].prints.removeAll()
        return true
    }

    @discardableResult
    mutating func finishActiveEvent(at date: Date = Date()) throws -> EventRecord {
        guard let index = activeIndex else { throw EventArchiveError.noActiveEvent }
        events[index].endedAt = date
        return events[index]
    }
}

/// Leitura/gravação do arquivo de eventos em JSON.
struct EventStore {
    let fileURL: URL

    init(fileURL: URL = AppPaths.eventsFileURL) {
        self.fileURL = fileURL
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    func load() -> EventArchive {
        guard let data = try? Data(contentsOf: fileURL) else { return EventArchive() }
        guard let archive = try? Self.makeDecoder().decode(EventArchive.self, from: data) else {
            return EventArchive()
        }
        return archive
    }

    func save(_ archive: EventArchive) throws {
        let dir = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let data = try Self.makeEncoder().encode(archive)
        try data.write(to: fileURL, options: .atomic)
    }

    static func encodeArchive(_ archive: EventArchive) throws -> Data {
        try makeEncoder().encode(archive)
    }

    static func decodeArchive(_ data: Data) throws -> EventArchive {
        try makeDecoder().decode(EventArchive.self, from: data)
    }
}

// MARK: - Exportação dos totais do evento

enum EventExportFormat: String, CaseIterable, Identifiable {
    case csv
    case json

    var id: String { rawValue }

    var title: String {
        switch self {
        case .csv: return "CSV (folha de cálculo)"
        case .json: return "JSON (integração CRM)"
        }
    }

    var fileExtension: String { rawValue }
}

enum EventExporter {

    private static func isoString(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    /// Documento JSON estruturado, pensado para integração futura com um CRM.
    struct JSONDocument: Codable, Equatable {
        struct Print: Codable, Equatable {
            var id: String
            var data: String
            var numeros: [Int]
            var simulada: Bool?
        }

        var schema: String
        var id: String
        var nome: String
        var inicio: String
        var fim: String?
        var total_fotos: Int
        var total_impressoes: Int
        var impressoes: [Print]
    }

    static func jsonDocument(for event: EventRecord) -> JSONDocument {
        JSONDocument(
            schema: "citizenprint.evento.v1",
            id: event.id.uuidString,
            nome: event.name,
            inicio: isoString(event.startedAt),
            fim: event.endedAt.map(isoString),
            total_fotos: event.totalPhotos,
            total_impressoes: event.totalPrintSessions,
            impressoes: event.prints.map {
                .init(
                    id: $0.id.uuidString,
                    data: isoString($0.date),
                    numeros: $0.numbers,
                    simulada: $0.isSimulated ? true : nil
                )
            }
        )
    }

    private static func csvField(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r") {
            return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return value
    }

    /// CSV com uma linha de totais por evento (pronto para folha de cálculo/CRM).
    static func csv(for event: EventRecord) -> String {
        let header = "evento_id,evento,inicio,fim,total_fotos,total_impressoes"
        let row = [
            event.id.uuidString,
            csvField(event.name),
            isoString(event.startedAt),
            event.endedAt.map(isoString) ?? "",
            String(event.totalPhotos),
            String(event.totalPrintSessions)
        ].joined(separator: ",")
        return header + "\n" + row + "\n"
    }

    static func jsonData(for event: EventRecord) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(jsonDocument(for: event))
    }

    static func data(for event: EventRecord, format: EventExportFormat) throws -> Data {
        switch format {
        case .csv:
            return Data(csv(for: event).utf8)
        case .json:
            return try jsonData(for: event)
        }
    }

    static func suggestedFileName(for event: EventRecord, format: EventExportFormat) -> String {
        let lowered = event.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_PT"))
        let allowed = CharacterSet.alphanumerics
        var slug = ""
        var lastWasDash = false
        for scalar in lowered.unicodeScalars {
            if allowed.contains(scalar) {
                slug.unicodeScalars.append(scalar)
                lastWasDash = false
            } else if !lastWasDash {
                slug.append("-")
                lastWasDash = true
            }
        }
        slug = slug.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        if slug.isEmpty { slug = "evento" }
        if slug.count > 40 { slug = String(slug.prefix(40)).trimmingCharacters(in: CharacterSet(charactersIn: "-")) }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let dateText = formatter.string(from: event.startedAt)
        return "evento-\(slug)-\(dateText).\(format.fileExtension)"
    }
}
