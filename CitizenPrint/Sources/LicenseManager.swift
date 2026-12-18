import Foundation
import IOKit
import Combine

enum LicenseActivationError: LocalizedError {
    case validation(LicenseValidationError)
    case storage(String)

    var errorDescription: String? {
        switch self {
        case .validation(let error): return error.localizedDescription
        case .storage(let message): return message
        }
    }
}

/// Lê e valida a licença guardada em `~/Library/Application Support/FotoPrint/licenca.txt`
/// (migrando automaticamente a pasta antiga CitizenPrint, se existir).
/// A licença é um código assinado (Ed25519) bloqueado ao número de série deste Mac.
@MainActor
final class LicenseManager: ObservableObject {
    static let shared = LicenseManager()

    @Published private(set) var status: LicenseStatus = .unlicensed

    /// Número de série do hardware deste Mac (usado para bloquear a licença).
    let hardwareSerial: String

    private let storageURL = AppPaths.licenseFileURL

    private init() {
        AppPaths.migrateLegacyDataIfNeeded()
        hardwareSerial = Self.readHardwareSerial()
        loadStoredLicense()
    }

    var isLicensed: Bool { status.isActive }
    var holder: String? { status.holder }
    var licenseSerial: String? { status.serial }
    var expiresAt: Date? { status.expiresAt }

    var statusTitle: String {
        switch status.state {
        case .unlicensed: return "Sem licença (modo limitado)"
        case .active: return "Licença activa"
        case .invalid: return "Licença inválida"
        }
    }

    var statusDetail: String {
        switch status.state {
        case .unlicensed:
            return LicensePolicy.limitedModeDescription
        case .active(let payload):
            var parts = ["Titular: \(payload.holder)", "Licença: \(payload.serial)"]
            if let expiresAt = payload.expiresAt {
                parts.append("Válida até \(LicenseToken.displayDate(expiresAt))")
            } else {
                parts.append("Licença permanente")
            }
            return parts.joined(separator: " · ")
        case .invalid(let message):
            return message
        }
    }

    @discardableResult
    func activate(token: String) -> Result<LicensePayload, LicenseActivationError> {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let payload = try LicenseToken.verify(trimmed, hardwareSerial: hardwareSerial, now: Date())
            do {
                try AppPaths.ensureSupportDirectory()
                try trimmed.write(to: storageURL, atomically: true, encoding: .utf8)
            } catch {
                return .failure(.storage("Não foi possível guardar a licença: \(error.localizedDescription)"))
            }
            setStatus(.init(state: .active(payload)))
            return .success(payload)
        } catch let error as LicenseValidationError {
            return .failure(.validation(error))
        } catch {
            return .failure(.validation(.malformed))
        }
    }

    func deactivate() {
        try? FileManager.default.removeItem(at: storageURL)
        setStatus(.unlicensed)
    }

    private func loadStoredLicense() {
        guard let token = try? String(contentsOf: storageURL, encoding: .utf8) else {
            setStatus(.unlicensed)
            return
        }
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            setStatus(.unlicensed)
            return
        }
        do {
            let payload = try LicenseToken.verify(trimmed, hardwareSerial: hardwareSerial, now: Date())
            setStatus(.init(state: .active(payload)))
        } catch let error as LicenseValidationError {
            setStatus(.init(state: .invalid(error.localizedDescription)))
        } catch {
            setStatus(.init(state: .invalid(LicenseValidationError.malformed.localizedDescription)))
        }
    }

    private func setStatus(_ newStatus: LicenseStatus) {
        status = newStatus
        LicenseGate.shared.setActive(newStatus.isActive)
    }

    /// Número de série do hardware via IOKit (`IOPlatformExpertDevice`).
    private static func readHardwareSerial() -> String {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )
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
