import SwiftUI
import Combine
import AppKit
import Sparkle

/// Informação da versão da app a partir do Info.plist.
enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }

    static let websiteURL = URL(string: "https://mamfo.net")!
    static let projectURL = URL(string: "https://github.com/mamfo/CitizenPrint")!
    static let releasesURL = URL(string: "https://github.com/mamfo/CitizenPrint/releases")!
    static let feedURL = URL(string: "https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml")!
}

// MARK: - Sparkle condicionado à licença

/// O Sparkle só recebe o feed de actualizações quando existe uma licença activa.
final class LicenseAwareUpdaterDelegate: NSObject, SPUUpdaterDelegate {
    func feedURLString(for updater: SPUUpdater) -> String? {
        LicenseGate.shared.isActive ? AppInfo.feedURL.absoluteString : nil
    }
}

/// Gere o updater do Sparkle: só o inicia quando a licença está activa.
/// Sem licença, o updater nunca é iniciado e as verificações ficam desactivadas.
@MainActor
final class UpdaterHost: ObservableObject {
    @Published private(set) var isStarted = false
    @Published private(set) var isAvailable = false
    @Published private(set) var canCheckForUpdates = false

    private var controller: SPUStandardUpdaterController?
    private let delegate = LicenseAwareUpdaterDelegate()
    private var cancellables = Set<AnyCancellable>()
    private var savedAutomaticallyChecks: Bool?

    init() {
        LicenseManager.shared.$status
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                self?.licenseStatusChanged(status)
            }
            .store(in: &cancellables)
        if LicenseManager.shared.isLicensed {
            licenseStatusChanged(LicenseManager.shared.status)
        }
    }

    /// O updater só é exposto à interface enquanto a licença estiver activa.
    var updater: SPUUpdater? {
        isAvailable ? controller?.updater : nil
    }

    private func startIfNeeded() {
        guard controller == nil else { return }
        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: delegate,
            userDriverDelegate: nil
        )
        self.controller = controller
        controller.startUpdater()
        isStarted = true
        let updater = controller.updater
        updater.publisher(for: \.canCheckForUpdates)
            .receive(on: RunLoop.main)
            .sink { [weak self] value in self?.canCheckForUpdates = value }
            .store(in: &cancellables)
    }

    private func licenseStatusChanged(_ status: LicenseStatus) {
        if status.isActive {
            startIfNeeded()
            if let saved = savedAutomaticallyChecks, let updater = controller?.updater {
                updater.automaticallyChecksForUpdates = saved
                savedAutomaticallyChecks = nil
            }
            isAvailable = true
        } else {
            if let updater = controller?.updater {
                if savedAutomaticallyChecks == nil {
                    savedAutomaticallyChecks = updater.automaticallyChecksForUpdates
                }
                updater.automaticallyChecksForUpdates = false
                updater.automaticallyDownloadsUpdates = false
            }
            isAvailable = false
            canCheckForUpdates = false
        }
    }
}

struct CheckForUpdatesView: View {
    @ObservedObject var host: UpdaterHost

    var body: some View {
        Button("Verificar Actualizações…") {
            host.updater?.checkForUpdates()
        }
        .disabled(!host.isAvailable || !host.canCheckForUpdates)
    }
}

/// Observa o estado real do Sparkle para a janela de Definições: os interruptores
/// mantêm-se sincronizados mesmo que o utilizador mude as opções no diálogo de actualização.
final class UpdaterSettingsModel: ObservableObject {
    @Published var automaticallyChecksForUpdates: Bool
    @Published var automaticallyDownloadsUpdates: Bool
    @Published var lastUpdateCheckDate: Date?

    private let updater: SPUUpdater
    private var cancellables = Set<AnyCancellable>()

    init(updater: SPUUpdater) {
        self.updater = updater
        automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
        automaticallyDownloadsUpdates = updater.automaticallyDownloadsUpdates
        lastUpdateCheckDate = updater.lastUpdateCheckDate

        updater.publisher(for: \.automaticallyChecksForUpdates)
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.automaticallyChecksForUpdates = $0 }
            .store(in: &cancellables)
        updater.publisher(for: \.automaticallyDownloadsUpdates)
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.automaticallyDownloadsUpdates = $0 }
            .store(in: &cancellables)
        updater.publisher(for: \.lastUpdateCheckDate)
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.lastUpdateCheckDate = $0 }
            .store(in: &cancellables)
    }

    func setAutomaticallyChecksForUpdates(_ value: Bool) {
        updater.automaticallyChecksForUpdates = value
    }

    func setAutomaticallyDownloadsUpdates(_ value: Bool) {
        updater.automaticallyDownloadsUpdates = value
    }
}

/// Controlos de actualização (só apresentados com licença activa).
struct UpdaterControls: View {
    @ObservedObject var host: UpdaterHost
    private let updater: SPUUpdater
    @StateObject private var model: UpdaterSettingsModel

    init(host: UpdaterHost, updater: SPUUpdater) {
        self.host = host
        self.updater = updater
        _model = StateObject(wrappedValue: UpdaterSettingsModel(updater: updater))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Toggle("Verificar actualizações automaticamente", isOn: Binding(
                    get: { model.automaticallyChecksForUpdates },
                    set: { model.setAutomaticallyChecksForUpdates($0) }
                ))
                Text("A app procura novas versões no GitHub uma vez por dia.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 20)

                Toggle("Descarregar e instalar automaticamente", isOn: Binding(
                    get: { model.automaticallyDownloadsUpdates },
                    set: { model.setAutomaticallyDownloadsUpdates($0) }
                ))
                .disabled(!model.automaticallyChecksForUpdates)
                .padding(.top, 4)
                Text("As actualizações são descarregadas em segundo plano e instaladas quando fechar a app.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 20)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .toggleStyle(.checkbox)
            .font(.system(size: 12.5))

            HStack(spacing: 12) {
                CheckForUpdatesView(host: host)
                Spacer()
            }

            Text(lastCheckText)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
    }

    private var lastCheckText: String {
        guard let date = model.lastUpdateCheckDate else {
            return "Ainda não foi feita nenhuma verificação de actualizações."
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return "Última verificação de actualizações: \(formatter.string(from: date))."
    }
}

// MARK: - Definições (licença + actualizações)

struct SettingsView: View {
    @EnvironmentObject private var license: LicenseManager
    @ObservedObject var host: UpdaterHost
    @StateObject private var token = LocalState("")
    @StateObject private var activationError = LocalState("")
    @StateObject private var copied = LocalState(false)
    @StateObject private var replacing = LocalState(false)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            Divider()

            Text("LICENÇA")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.tertiary)

            licenseSection

            Divider()

            Text("ACTUALIZAÇÕES AUTOMÁTICAS")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.tertiary)

            updatesSection

            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "checkmark.shield")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.top, 1)
                Text("As actualizações são publicadas nas releases do GitHub e verificadas com assinatura digital EdDSA antes de serem instaladas. Só são verificadas ou instaladas com a licença activa.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                BrandCredit()
                Spacer(minLength: 0)
                Link("Página do projecto", destination: AppInfo.projectURL)
                    .font(.system(size: 11.5, weight: .semibold))
                Link("mamfo.net", destination: AppInfo.websiteURL)
                    .font(.system(size: 11.5, weight: .semibold))
            }
        }
        .padding(22)
        .frame(width: 540)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("FotoPrint")
                        .font(.system(size: 17, weight: .bold))
                    Spacer(minLength: 4)
                    BrandLockup(markSize: 17, showSoftware: false)
                }
                Text("Versão \(AppInfo.version) (build \(AppInfo.build))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("Fotos 10×15 cm e 15×20 cm para a Citizen CY-02.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Licença

    @ViewBuilder
    private var licenseSection: some View {
        if let payload = license.status.payload, !replacing.value {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color(red: 0.18, green: 0.68, blue: 0.38))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Licença activa")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("Titular: \(payload.holder)")
                            .font(.system(size: 12))
                        Text("Licença \(payload.serial) · Mac \(payload.hardware)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Text(payload.expiresAt.map { "Válida até \(LicenseToken.displayDate($0))" } ?? "Licença permanente")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 12) {
                    Text("Actualizações automáticas disponíveis.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Trocar licença…") {
                        token.value = ""
                        activationError.value = ""
                        replacing.value = true
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .help("Substituir a licença activa por um novo código, por exemplo uma licença reemitida com o titular alterado")

                    Button("Remover licença") {
                        license.deactivate()
                        activationError.value = ""
                        token.value = ""
                        replacing.value = false
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(red: 0.18, green: 0.68, blue: 0.38).opacity(0.09))
            )
        } else {
            licenseForm(isReplacing: license.status.payload != nil)
        }
    }

    private func licenseForm(isReplacing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if isReplacing {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Trocar licença")
                        .font(.system(size: 13.5, weight: .semibold))
                    Text("Cole o novo código de licença (por exemplo, uma licença reemitida com o titular ou validade alterados). A licença actual mantém-se activa enquanto o novo código não for aceite.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                if let invalid = license.status.invalidMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.orange)
                        Text("A licença guardada não é válida: \(invalid)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.orange.opacity(0.10)))
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("Número de série deste Mac")
                        .font(.system(size: 11.5, weight: .semibold))
                    HStack(spacing: 8) {
                        Text(license.hardwareSerial.isEmpty ? "Indisponível" : license.hardwareSerial)
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .textSelection(.enabled)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.primary.opacity(0.055)))
                        Button(copied.value ? "Copiado ✓" : "Copiar") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(license.hardwareSerial, forType: .string)
                            copied.value = true
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .disabled(license.hardwareSerial.isEmpty)
                        Spacer(minLength: 0)
                    }
                    Text("A licença é assinada e bloqueada a este número de série. Envie-o a quem emitiu a licença para receber o código.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Código de licença")
                    .font(.system(size: 11.5, weight: .semibold))
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(nsColor: .textBackgroundColor).opacity(0.9))
                    if token.value.isEmpty {
                        Text("Cole aqui o código de licença (CP1.…)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 8)
                    }
                    TextEditor(text: Binding(
                        get: { token.value },
                        set: { token.value = $0; activationError.value = "" }
                    ))
                    .font(.system(size: 11, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(4)
                }
                .frame(height: 70)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(0.14), lineWidth: 1))

                if !activationError.value.isEmpty {
                    Text(activationError.value)
                        .font(.system(size: 11))
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 12) {
                    Button(isReplacing ? "Ativar nova licença" : "Ativar licença") {
                        activate()
                    }
                    .font(.system(size: 12.5, weight: .semibold))
                    .buttonStyle(.borderedProminent)
                    .tint(Color.brand)
                    .disabled(token.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if isReplacing {
                        Button("Cancelar") {
                            replacing.value = false
                            token.value = ""
                            activationError.value = ""
                        }
                        .font(.system(size: 12.5, weight: .semibold))
                    }

                    Text(isReplacing ? "A nova licença só substitui a actual depois de validada." : LicensePolicy.limitedModeDescription)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func activate() {
        let trimmed = token.value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        switch license.activate(token: trimmed) {
        case .success:
            token.value = ""
            activationError.value = ""
            copied.value = false
            replacing.value = false
        case .failure(let error):
            activationError.value = error.localizedDescription
        }
    }

    // MARK: Actualizações

    @ViewBuilder
    private var updatesSection: some View {
        if let updater = host.updater {
            UpdaterControls(host: host, updater: updater)
        } else {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.top, 1)
                    Text("As verificações e actualizações automáticas só funcionam com uma licença activa.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                CheckForUpdatesView(host: host)
            }
        }
    }
}
