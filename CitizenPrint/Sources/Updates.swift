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

/// Estado do item de menu "Verificar Actualizações…": fica desactivado enquanto o Sparkle
/// está ocupado (a verificar, a descarregar ou a instalar).
final class CheckForUpdatesViewModel: ObservableObject {
    @Published var canCheckForUpdates = false

    init(updater: SPUUpdater) {
        updater.publisher(for: \.canCheckForUpdates)
            .receive(on: RunLoop.main)
            .assign(to: &$canCheckForUpdates)
    }
}

struct CheckForUpdatesView: View {
    @ObservedObject private var viewModel: CheckForUpdatesViewModel
    private let updater: SPUUpdater

    init(updater: SPUUpdater) {
        self.updater = updater
        _viewModel = ObservedObject(wrappedValue: CheckForUpdatesViewModel(updater: updater))
    }

    var body: some View {
        Button("Verificar Actualizações…") {
            updater.checkForUpdates()
        }
        .disabled(!viewModel.canCheckForUpdates)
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

/// Janela de Definições (⌘,): controla as actualizações automáticas do Sparkle.
/// As propriedades do updater são guardadas pelo próprio Sparkle em NSUserDefaults.
struct UpdateSettingsView: View {
    private let updater: SPUUpdater
    @StateObject private var model: UpdaterSettingsModel

    init(updater: SPUUpdater) {
        self.updater = updater
        _model = StateObject(wrappedValue: UpdaterSettingsModel(updater: updater))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("CitizenPrint")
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

            Divider()

            Text("ACTUALIZAÇÕES AUTOMÁTICAS")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.tertiary)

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
                CheckForUpdatesView(updater: updater)
                Spacer()
                Link("Página do projecto", destination: AppInfo.projectURL)
                    .font(.system(size: 12, weight: .medium))
            }

            Text(lastCheckText)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)

            Divider()

            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "checkmark.shield")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.top, 1)
                Text("As actualizações são publicadas nas releases do GitHub e verificadas com assinatura digital EdDSA antes de serem instaladas.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                BrandCredit()
                Spacer(minLength: 0)
                Link("mamfo.net", destination: AppInfo.websiteURL)
                    .font(.system(size: 11, weight: .semibold))
            }
        }
        .padding(22)
        .frame(width: 480)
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
