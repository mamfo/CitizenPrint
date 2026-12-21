import Foundation
import CryptoKit

// MARK: - Dados da licença

/// Conteúdo assinado de uma licença. O código de licença é uma assinatura Ed25519
/// deste JSON, bloqueado ao número de série de um Mac.
struct LicensePayload: Codable, Equatable {
    var v: Int
    var serial: String
    var holder: String
    var hardware: String
    var issuedAt: Date
    var expiresAt: Date?

    init(
        v: Int = 1,
        serial: String,
        holder: String,
        hardware: String,
        issuedAt: Date = Date(),
        expiresAt: Date? = nil
    ) {
        self.v = v
        self.serial = serial
        self.holder = holder
        self.hardware = hardware
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
    }
}

enum LicenseValidationError: LocalizedError, Equatable {
    case empty
    case malformed
    case invalidSignature
    case unsupportedVersion
    case otherMachine(licensed: String, current: String)
    case missingMachineSerial
    case expired(Date)
    case revoked

    var errorDescription: String? {
        switch self {
        case .empty:
            return "Introduza um código de licença."
        case .malformed:
            return "O código de licença não é válido."
        case .invalidSignature:
            return "A assinatura da licença não é válida."
        case .unsupportedVersion:
            return "Esta licença foi criada para uma versão mais recente da app."
        case .otherMachine(let licensed, let current):
            if current.isEmpty {
                return "Não foi possível ler o número de série deste Mac."
            }
            return "Esta licença está bloqueada ao Mac \(licensed), mas este Mac é \(current)."
        case .missingMachineSerial:
            return "Não foi possível ler o número de série deste Mac para validar a licença."
        case .expired(let date):
            return "A licença expirou em \(LicenseToken.displayDate(date))."
        case .revoked:
            return "Esta licença foi cancelada."
        }
    }
}

// MARK: - Código de licença (Ed25519)

enum LicenseToken {
    static let prefix = "CP1"
    static let currentVersion = 1

    /// Chave pública Ed25519 da app (a chave privada fica fora do repositório,
    /// em `~/.config/citizenprint/license_ed25519_key`).
    static let defaultPublicKeyBase64 = "4QIa/z0pc+n3QQPLIb1Ge52uk0qywPJBPm+4IJxnn/w="

    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func base64URLDecode(_ string: String) -> Data? {
        var value = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = value.count % 4
        if remainder != 0 { value += String(repeating: "=", count: 4 - remainder) }
        return Data(base64Encoded: value)
    }

    /// Cria o código assinado `CP1.<payload>.<assinatura>`.
    static func encode(payload: LicensePayload, privateKey: Curve25519.Signing.PrivateKey) throws -> String {
        let payloadData = try makeEncoder().encode(payload)
        let signature = try privateKey.signature(for: payloadData)
        return "\(prefix).\(base64URLEncode(payloadData)).\(base64URLEncode(signature))"
    }

    private static func parts(of token: String) -> (payload: Data, signature: Data)? {
        let compact = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let components = compact.components(separatedBy: ".")
        guard components.count == 3, components[0] == prefix else { return nil }
        guard let payload = base64URLDecode(components[1]),
              !payload.isEmpty,
              let signature = base64URLDecode(components[2]),
              signature.count == 64 else { return nil }
        return (payload, signature)
    }

    /// Decodifica o conteúdo sem verificar a assinatura (útil para inspeccionar/emitir).
    static func decodePayload(_ token: String) throws -> LicensePayload {
        let compact = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !compact.isEmpty else { throw LicenseValidationError.empty }
        guard let partsData = parts(of: compact) else { throw LicenseValidationError.malformed }
        guard let payload = try? makeDecoder().decode(LicensePayload.self, from: partsData.payload) else {
            throw LicenseValidationError.malformed
        }
        return payload
    }

    /// Verifica assinatura Ed25519, versão, bloqueio ao número de série do Mac e validade.
    static func verify(
        _ token: String,
        hardwareSerial: String,
        publicKeyBase64: String = defaultPublicKeyBase64,
        now: Date = Date(),
        checkExpiry: Bool = true
    ) throws -> LicensePayload {
        let compact = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !compact.isEmpty else { throw LicenseValidationError.empty }
        guard let tokenParts = parts(of: compact) else { throw LicenseValidationError.malformed }
        guard let keyData = Data(base64Encoded: publicKeyBase64),
              let publicKey = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData) else {
            throw LicenseValidationError.invalidSignature
        }
        guard publicKey.isValidSignature(tokenParts.signature, for: tokenParts.payload) else {
            throw LicenseValidationError.invalidSignature
        }
        guard let payload = try? makeDecoder().decode(LicensePayload.self, from: tokenParts.payload) else {
            throw LicenseValidationError.malformed
        }
        guard payload.v == currentVersion else { throw LicenseValidationError.unsupportedVersion }

        let current = hardwareSerial.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !current.isEmpty else { throw LicenseValidationError.missingMachineSerial }
        let licensed = payload.hardware.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard current == licensed else {
            throw LicenseValidationError.otherMachine(licensed: licensed, current: current)
        }
        if checkExpiry, let expiry = payload.expiresAt, expiry < now {
            throw LicenseValidationError.expired(expiry)
        }
        return payload
    }

    static func displayDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_PT")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

// MARK: - Lista de licenças canceladas (revogadas)

/// Lista assinada das licenças canceladas no gestor de licenças. É publicada no
/// repositório (`licencas-revogadas.txt`) e consultada pelo FotoPrint para invalidar
/// licenças canceladas.
struct LicenseRevocations: Codable, Equatable {
    var v: Int
    var revogadas: [String]
    var atualizado: Date

    init(v: Int = 1, revogadas: [String], atualizado: Date = Date()) {
        self.v = v
        self.revogadas = revogadas
        self.atualizado = atualizado
    }

    func contains(_ serial: String) -> Bool {
        let needle = serial.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return revogadas.contains { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == needle }
    }
}

enum LicenseRevocationToken {
    static let prefix = "CPR1"
    static let currentVersion = 1

    static func encode(_ payload: LicenseRevocations, privateKey: Curve25519.Signing.PrivateKey) throws -> String {
        let data = try LicenseToken.makeEncoder().encode(payload)
        let signature = try privateKey.signature(for: data)
        return "\(prefix).\(LicenseToken.base64URLEncode(data)).\(LicenseToken.base64URLEncode(signature))"
    }

    static func verify(_ token: String, publicKeyBase64: String = LicenseToken.defaultPublicKeyBase64) throws -> LicenseRevocations {
        let compact = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !compact.isEmpty else { throw LicenseValidationError.empty }
        let components = compact.components(separatedBy: ".")
        guard components.count == 3, components[0] == prefix,
              let payloadData = LicenseToken.base64URLDecode(components[1]), !payloadData.isEmpty,
              let signature = LicenseToken.base64URLDecode(components[2]), signature.count == 64,
              let keyData = Data(base64Encoded: publicKeyBase64),
              let publicKey = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              publicKey.isValidSignature(signature, for: payloadData) else {
            throw LicenseValidationError.invalidSignature
        }
        guard let payload = try? LicenseToken.makeDecoder().decode(LicenseRevocations.self, from: payloadData) else {
            throw LicenseValidationError.malformed
        }
        guard payload.v == currentVersion else { throw LicenseValidationError.unsupportedVersion }
        return payload
    }
}

// MARK: - Estado da licença

struct LicenseStatus: Equatable {
    enum State: Equatable {
        case unlicensed
        case active(LicensePayload)
        case invalid(String)
    }

    var state: State

    static let unlicensed = LicenseStatus(state: .unlicensed)

    var payload: LicensePayload? {
        if case .active(let payload) = state { return payload }
        return nil
    }

    var isActive: Bool { payload != nil }

    var holder: String? { payload?.holder }
    var serial: String? { payload?.serial }
    var expiresAt: Date? { payload?.expiresAt }

    var invalidMessage: String? {
        if case .invalid(let message) = state { return message }
        return nil
    }
}

/// Sinal seguro entre threads para o Sparkle/updater: só há actualizações com licença activa.
final class LicenseGate {
    static let shared = LicenseGate()
    private let lock = NSLock()
    private var active = false

    var isActive: Bool {
        lock.lock()
        defer { lock.unlock() }
        return active
    }

    func setActive(_ value: Bool) {
        lock.lock()
        active = value
        lock.unlock()
    }
}

// MARK: - Modo limitado

enum LicensePolicy {
    /// Sem licença a app instala-se e funciona em modo limitado: no máximo 2 fotografias por trabalho.
    static let maxUnlicensedPhotosPerJob = 2

    static func allowsPrinting(photoCount: Int, licensed: Bool) -> Bool {
        licensed || (photoCount > 0 && photoCount <= maxUnlicensedPhotosPerJob)
    }

    static let limitedModeDescription = "Modo limitado: sem licença pode imprimir até \(maxUnlicensedPhotosPerJob) fotografias por trabalho. O modo Evento, a exportação PDF e as actualizações automáticas requerem uma licença activa."
}
