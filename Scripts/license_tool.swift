import Foundation
import CryptoKit
import IOKit

@main
struct LicenseTool {
    static let defaultKeyPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/citizenprint/license_ed25519_key")

    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let command = args.first else {
            printHelp()
            exit(1)
        }
        do {
            switch command {
            case "keygen":
                try keygen(args: Array(args.dropFirst()))
            case "issue":
                try issue(args: Array(args.dropFirst()))
            case "inspect":
                try inspect(args: Array(args.dropFirst()))
            case "help", "--help", "-h":
                printHelp()
            default:
                FileHandle.standardError.write(Data("Comando desconhecido: \(command)\n".utf8))
                printHelp()
                exit(1)
            }
        } catch {
            FileHandle.standardError.write(Data("Erro: \(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }

    static func printHelp() {
        print("""
        Utilitário de licenças do CitizenPrint (Ed25519, bloqueadas ao número de série do Mac)

        Uso:
          Scripts/license.sh keygen [--force]
              Gera um par de chaves; guarda a chave privada em ~/.config/citizenprint/license_ed25519_key

          Scripts/license.sh issue --name "Titular" (--mac "SERIAL" | --this-mac)
                                   [--serial CP-2026-0001] [--days 365] [--key caminho] [--token-only]
              Emite um código de licença assinado para um Mac

          Scripts/license.sh inspect "<codigo>"
              Mostra o conteúdo de um código de licença e verifica a assinatura

        Notas:
          - A chave privada NUNCA deve ser colocada no repositório nem partilhada.
          - A chave pública correspondente está em CitizenPrint/Sources/LicenseCore.swift.
          - Sem --days a licença é permanente.
        """)
    }

    static func keygen(args: [String]) throws {
        let force = args.contains("--force")
        let keyPath = defaultKeyURL()
        if FileManager.default.fileExists(atPath: keyPath.path) && !force {
            throw ToolError("Já existe uma chave privada em \(keyPath.path). Use --force para a substituir.")
        }
        let key = Curve25519.Signing.PrivateKey()
        try FileManager.default.createDirectory(at: keyPath.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoded = key.rawRepresentation.base64EncodedString()
        try encoded.write(to: keyPath, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: keyPath.path)
        print("Chave privada guardada em: \(keyPath.path) (permissões 600)")
        print("Chave pública (para LicenseCore.swift):")
        print(key.publicKey.rawRepresentation.base64EncodedString())
    }

    static func issue(args: [String]) throws {
        var name: String?
        var mac: String?
        var serial: String?
        var days: Int?
        var keyPath = defaultKeyURL()
        var thisMac = false
        var tokenOnly = false

        var index = 0
        while index < args.count {
            let arg = args[index]
            func nextValue() throws -> String {
                index += 1
                guard index < args.count else { throw ToolError("Falta o valor para \(arg).") }
                return args[index]
            }
            switch arg {
            case "--name", "-n": name = try nextValue()
            case "--mac", "--hw": mac = try nextValue()
            case "--serial": serial = try nextValue()
            case "--days": days = Int(try nextValue())
            case "--key": keyPath = URL(fileURLWithPath: try nextValue())
            case "--this-mac": thisMac = true
            case "--token-only": tokenOnly = true
            default: throw ToolError("Opção desconhecida: \(arg)")
            }
            index += 1
        }

        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
            throw ToolError("Indique o titular com --name.")
        }
        if thisMac && mac == nil {
            mac = hardwareSerial()
        }
        guard let mac = mac?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(), !mac.isEmpty else {
            throw ToolError("Indique o número de série do Mac com --mac \"SERIAL\" ou use --this-mac.")
        }

        let keyText = try String(contentsOf: keyPath, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let keyData = Data(base64Encoded: keyText),
              let privateKey = try? Curve25519.Signing.PrivateKey(rawRepresentation: keyData) else {
            throw ToolError("Chave privada inválida em \(keyPath.path).")
        }

        let now = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy"
        let year = formatter.string(from: now)
        let serialValue = serial?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? serial!.trimmingCharacters(in: .whitespacesAndNewlines)
            : "CP-\(year)-\(UUID().uuidString.prefix(6).uppercased())"
        let expiresAt = days.flatMap { $0 > 0 ? now.addingTimeInterval(Double($0) * 86400) : nil }

        let payload = LicensePayload(
            v: LicenseToken.currentVersion,
            serial: serialValue,
            holder: name,
            hardware: mac,
            issuedAt: now,
            expiresAt: expiresAt
        )
        let token = try LicenseToken.encode(payload: payload, privateKey: privateKey)

        if !tokenOnly {
            let isoTool = ISO8601DateFormatter()
            print("Titular: \(name)")
            print("Licença: \(serialValue)")
            print("Mac: \(mac)")
            print("Emitida: \(isoTool.string(from: now))")
            print("Validade: \(expiresAt.map { isoTool.string(from: $0) } ?? "permanente")")
            print("")
            print("Código de licença:")
        }
        print(token)
    }

    static func inspect(args: [String]) throws {
        var token = args.first ?? ""
        if token.isEmpty {
            token = String(data: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? ""
        }
        let payload = try LicenseToken.decodePayload(token)
        // Verifica a assinatura com o bloqueio do próprio payload (sem depender deste Mac).
        _ = try LicenseToken.verify(token, hardwareSerial: payload.hardware, now: Date(), checkExpiry: false)
        let iso = ISO8601DateFormatter()
        print("Assinatura: válida")
        print("Versão: \(payload.v)")
        print("Titular: \(payload.holder)")
        print("Licença: \(payload.serial)")
        print("Mac: \(payload.hardware)")
        print("Emitida: \(iso.string(from: payload.issuedAt))")
        if let expiresAt = payload.expiresAt {
            let expired = expiresAt < Date()
            print("Validade: \(iso.string(from: expiresAt))\(expired ? " (expirada)" : "")")
        } else {
            print("Validade: permanente")
        }
        let current = hardwareSerial()
        print("Este Mac: \(current.isEmpty ? "desconhecido" : current)\(current == payload.hardware ? " (corresponde)" : " (não corresponde)")")
    }

    static func defaultKeyURL() -> URL {
        if let custom = ProcessInfo.processInfo.environment["CITIZENPRINT_LICENSE_KEY"], !custom.isEmpty {
            return URL(fileURLWithPath: custom)
        }
        return defaultKeyPath
    }

    static func hardwareSerial() -> String {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        guard service != 0 else { return "" }
        defer { IOObjectRelease(service) }
        guard let value = IORegistryEntryCreateCFProperty(
            service,
            kIOPlatformSerialNumberKey as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String else { return "" }
        return value.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }
}

struct ToolError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
