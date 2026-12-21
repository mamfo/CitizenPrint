import Foundation
import AppKit
import CryptoKit
import SwiftUI

// MARK: - Registo de licenças geradas

struct ManagedLicense: Codable, Identifiable, Equatable {
    var serial: String
    var token: String
    var holder: String
    var hardware: String
    var issuedAt: Date
    var expiresAt: Date?
    var cancelledAt: Date?

    var id: String { serial }
    var isCancelled: Bool { cancelledAt != nil }
    var isExpired: Bool {
        guard let expiresAt else { return false }
        return expiresAt < Date()
    }
    var statusText: String {
        if isCancelled { return "Cancelada" }
        if isExpired { return "Expirada" }
        return "Ativa"
    }
}

struct LicenseRegistryFile: Codable {
    var licenses: [ManagedLicense] = []
}

enum LicenseAdminError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let text): return text }
    }
}

func formatAdminDate(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "pt_PT")
    formatter.dateStyle = .short
    formatter.timeStyle = .none
    return formatter.string(from: date)
}

// MARK: - Modelo

@MainActor
final class LicenseAdminModel: ObservableObject {
    static let shared = LicenseAdminModel()

    @Published private(set) var licenses: [ManagedLicense] = []
    @Published var selectedSerial: String?
    @Published var holder: String = ""
    @Published var hardware: String = ""
    @Published var serial: String = ""
    @Published var isPermanent: Bool = true
    @Published var daysText: String = "365"
    @Published var errorMessage: String?
    @Published var statusMessage: String = ""
    @Published var isPublishing: Bool = false
    @Published var cancelTarget: ManagedLicense?
    @Published var editTarget: ManagedLicense?
    @Published var editHolder: String = ""
    @Published var editHardware: String = ""
    @Published var editIsPermanent: Bool = true
    @Published var editExpiryDate: Date = Date().addingTimeInterval(365 * 86400)
    @Published var editErrorMessage: String?
    @Published private(set) var lastPublishedAt: Date?

    private let registryURL: URL
    private let exportedRevocationsURL: URL
    private let keyURL: URL
    private let repoOwner = "mamfo"
    private let repoName = "CitizenPrint"
    private let revocationsPath = "licencas-revogadas.txt"

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        let folder = support.appendingPathComponent("FotoPrintLicencas", isDirectory: true)
        registryURL = folder.appendingPathComponent("registro.json")
        exportedRevocationsURL = folder.appendingPathComponent("revogadas.txt")
        keyURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/citizenprint/license_ed25519_key")
        load()
        serial = suggestedSerial()
        statusMessage = keyExists
            ? "Chave privada carregada. Preencha os dados e gere uma licença."
            : "Chave privada não encontrada em \(keyURL.path)."
    }

    var keyExists: Bool {
        FileManager.default.isReadableFile(atPath: keyURL.path)
    }

    var selectedLicense: ManagedLicense? {
        guard let selectedSerial else { return nil }
        return licenses.first { $0.serial == selectedSerial }
    }

    var activeCount: Int { licenses.filter { !$0.isCancelled && !$0.isExpired }.count }
    var cancelledCount: Int { licenses.filter(\.isCancelled).count }

    // MARK: Persistência

    private func load() {
        guard let data = try? Data(contentsOf: registryURL),
              let decoded = try? Self.makeDecoder().decode(LicenseRegistryFile.self, from: data) else {
            return
        }
        licenses = decoded.licenses
        if selectedSerial == nil { selectedSerial = licenses.first?.serial }
    }

    private func save() throws {
        let folder = registryURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try Self.makeEncoder().encode(LicenseRegistryFile(licenses: licenses))
        try data.write(to: registryURL, options: .atomic)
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

    // MARK: Chave privada

    private func loadPrivateKey() throws -> Curve25519.Signing.PrivateKey {
        guard let text = try? String(contentsOf: keyURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
              let data = Data(base64Encoded: text),
              let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: data) else {
            throw LicenseAdminError.message("Chave privada inválida ou em falta em \(keyURL.path). Use Scripts/license.sh keygen ou copie a chave para esse caminho.")
        }
        return key
    }

    // MARK: Numeração automática

    private func suggestedSerial() -> String {
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        let prefix = "CP-\(year)-"
        let maxNumber = licenses.compactMap { record -> Int? in
            guard record.serial.hasPrefix(prefix) else { return nil }
            return Int(record.serial.dropFirst(prefix.count))
        }.max() ?? 0
        return String(format: "%@%04d", prefix, maxNumber + 1)
    }

    // MARK: Gerar

    func generateLicense() {
        errorMessage = nil
        let name = holder.trimmingCharacters(in: .whitespacesAndNewlines)
        let machine = hardware.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let number = serial.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !name.isEmpty else {
            errorMessage = "Indique o nome do titular."
            return
        }
        guard !machine.isEmpty else {
            errorMessage = "Indique o número de série do Mac."
            return
        }
        guard !number.isEmpty else {
            errorMessage = "Indique o número de licença."
            return
        }
        guard !licenses.contains(where: { $0.serial.caseInsensitiveCompare(number) == .orderedSame }) else {
            errorMessage = "Já existe uma licença registada com o número \(number)."
            return
        }
        var expiresAt: Date?
        if !isPermanent {
            let daysText = daysText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let days = Int(daysText), days > 0, String(days) == daysText else {
                errorMessage = "A validade em dias tem de ser um número inteiro positivo (ex.: 365)."
                return
            }
            expiresAt = Date().addingTimeInterval(Double(days) * 86400)
        }

        do {
            let key = try loadPrivateKey()
            let issuedAt = Date()
            let payload = LicensePayload(
                v: LicenseToken.currentVersion,
                serial: number,
                holder: name,
                hardware: machine,
                issuedAt: issuedAt,
                expiresAt: expiresAt
            )
            let token = try LicenseToken.encode(payload: payload, privateKey: key)
            let record = ManagedLicense(
                serial: number,
                token: token,
                holder: name,
                hardware: machine,
                issuedAt: issuedAt,
                expiresAt: expiresAt,
                cancelledAt: nil
            )
            licenses.insert(record, at: 0)
            try save()
            selectedSerial = record.serial
            holder = ""
            hardware = ""
            serial = suggestedSerial()
            statusMessage = "Licença \(number) gerada para \(machine). Copie o código e envie ao cliente."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Editar / reemitir com os mesmos dados alterados

    func beginEditing(_ record: ManagedLicense) {
        editErrorMessage = nil
        editHolder = record.holder
        editHardware = record.hardware
        editIsPermanent = record.expiresAt == nil
        editExpiryDate = record.expiresAt ?? Date().addingTimeInterval(365 * 86400)
        editTarget = record
    }

    func cancelEditing() {
        editTarget = nil
        editErrorMessage = nil
    }

    func saveEdit() {
        guard let target = editTarget,
              let index = licenses.firstIndex(where: { $0.serial == target.serial }) else { return }
        editErrorMessage = nil
        let name = editHolder.trimmingCharacters(in: .whitespacesAndNewlines)
        let machine = editHardware.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !name.isEmpty else {
            editErrorMessage = "Indique o nome do titular."
            return
        }
        guard !machine.isEmpty else {
            editErrorMessage = "Indique o número de série do Mac."
            return
        }
        let expiry: Date? = editIsPermanent
            ? nil
            : (Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: editExpiryDate) ?? editExpiryDate)
        do {
            let key = try loadPrivateKey()
            let payload = LicensePayload(
                v: LicenseToken.currentVersion,
                serial: target.serial,
                holder: name,
                hardware: machine,
                issuedAt: target.issuedAt,
                expiresAt: expiry
            )
            let token = try LicenseToken.encode(payload: payload, privateKey: key)
            licenses[index].token = token
            licenses[index].holder = name
            licenses[index].hardware = machine
            licenses[index].expiresAt = expiry
            try save()
            selectedSerial = target.serial
            editTarget = nil
            statusMessage = "Licença \(target.serial) reemitida com os dados alterados. Copie o novo código e envie ao cliente; o código anterior continua tecnicamente válido até expirar."
        } catch {
            editErrorMessage = error.localizedDescription
        }
    }

    // MARK: Copiar / Cancelar / Reativar

    func copyToken(_ record: ManagedLicense) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(record.token, forType: .string)
        statusMessage = "Código da licença \(record.serial) copiado para a área de transferência."
    }

    func requestCancel(_ record: ManagedLicense) {
        cancelTarget = record
    }

    func cancelLicense(_ record: ManagedLicense) {
        guard let index = licenses.firstIndex(where: { $0.serial == record.serial }) else { return }
        licenses[index].cancelledAt = Date()
        do { try save() } catch { errorMessage = "Não foi possível guardar o registo: \(error.localizedDescription)" }
        statusMessage = "Licença \(record.serial) cancelada. A publicar lista de revogações…"
        Task { await publishRevocations() }
    }

    func reactivateLicense(_ record: ManagedLicense) {
        guard let index = licenses.firstIndex(where: { $0.serial == record.serial }) else { return }
        licenses[index].cancelledAt = nil
        do { try save() } catch { errorMessage = "Não foi possível guardar o registo: \(error.localizedDescription)" }
        statusMessage = "Licença \(record.serial) reativada. A publicar lista de revogações…"
        Task { await publishRevocations() }
    }

    // MARK: Publicar lista assinada de revogações no GitHub

    func publishRevocations() async {
        guard !isPublishing else { return }
        isPublishing = true
        defer { isPublishing = false }

        do {
            let key = try loadPrivateKey()
            let revoked = licenses.filter(\.isCancelled).map(\.serial).sorted()
            let payload = LicenseRevocations(revogadas: revoked, atualizado: Date())
            let token = try LicenseRevocationToken.encode(payload, privateKey: key)
            try FileManager.default.createDirectory(at: exportedRevocationsURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try token.write(to: exportedRevocationsURL, atomically: true, encoding: .utf8)

            guard let ghPath = Self.findGHExecutable() else {
                throw LicenseAdminError.message("não encontrei o GitHub CLI (gh) neste Mac. O ficheiro assinado ficou em \(exportedRevocationsURL.path); copie-o para \(revocationsPath) no repositório.")
            }
            let owner = repoOwner
            let repo = repoName
            let path = revocationsPath
            try await Task.detached(priority: .userInitiated) {
                try Self.publishToGitHub(token: token, ghPath: ghPath, owner: owner, repo: repo, path: path)
            }.value
            lastPublishedAt = Date()
            statusMessage = revoked.isEmpty
                ? "Lista de revogações publicada no GitHub (nenhuma licença cancelada)."
                : "Revogações publicadas no GitHub: \(revoked.count) licença(s) cancelada(s)."
        } catch {
            statusMessage = "Guardado localmente (\(exportedRevocationsURL.path)), mas não foi possível publicar no GitHub: \(error.localizedDescription)"
        }
    }

    private static func findGHExecutable() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidates = [
            home.appendingPathComponent(".local/bin/gh").path,
            "/opt/homebrew/bin/gh",
            "/usr/local/bin/gh",
            "/usr/bin/gh"
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private nonisolated static func publishToGitHub(token: String, ghPath: String, owner: String, repo: String, path: String) throws {
        var sha: String?
        if let output = try? runGH(ghPath, ["api", "repos/\(owner)/\(repo)/contents/\(path)", "--jq", ".sha"]) {
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && trimmed != "null" { sha = trimmed }
        }
        let content = Data(token.utf8).base64EncodedString()
        var arguments = [
            "api", "-X", "PUT", "repos/\(owner)/\(repo)/contents/\(path)",
            "-f", "message=Atualizar licenças canceladas",
            "-f", "content=\(content)",
            "-f", "branch=main"
        ]
        if let sha { arguments += ["-f", "sha=\(sha)"] }
        _ = try runGH(ghPath, arguments)
    }

    private nonisolated static func runGH(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let output = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = output
        process.standardError = errorPipe
        do {
            try process.run()
        } catch {
            throw LicenseAdminError.message("Não foi possível executar gh: \(error.localizedDescription)")
        }
        process.waitUntilExit()
        let outData = output.fileHandleForReading.readDataToEndOfFile()
        let errData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        guard process.terminationStatus == 0 else {
            let message = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw LicenseAdminError.message(message.isEmpty ? "gh terminou com código \(process.terminationStatus)." : message)
        }
        return String(data: outData, encoding: .utf8) ?? ""
    }
}
