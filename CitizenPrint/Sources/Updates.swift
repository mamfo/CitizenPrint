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

/// Janela de Definições (⌘,): controla as actualizações automáticas do Sparkle.
/// As propriedades do updater são guardadas pelo próprio Sparkle em NSUserDefaults.
struct UpdateSettingsView: View {
    private let updater: SPUUpdater
    @StateObject private var autoChecks: LocalState<Bool>
    @StateObject private var autoDownloads: LocalState<Bool>

    init(updater: SPUUpdater) {
        self.updater = updater
        _autoChecks = StateObject(wrappedValue: LocalState(updater.automaticallyChecksForUpdates))
        _autoDownloads = StateObject(wrappedValue: LocalState(updater.automaticallyDownloadsUpdates))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text("CitizenPrint")
                        .font(.system(size: 17, weight: .bold))
                    Text("Versão \(AppInfo.version) (build \(AppInfo.build))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("Duas fotografias 10×15 cm por folha 15×20 cm para a Citizen CY-02.")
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
                Toggle("Verificar actualizações automaticamente", isOn: $autoChecks.value)
                    .onChange(of: autoChecks.value) { _, newValue in
                        updater.automaticallyChecksForUpdates = newValue
                    }
                Text("A app procura novas versões no GitHub uma vez por dia.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 20)

                Toggle("Descarregar e instalar automaticamente", isOn: $autoDownloads.value)
                    .disabled(!autoChecks.value)
                    .onChange(of: autoDownloads.value) { _, newValue in
                        updater.automaticallyDownloadsUpdates = newValue
                    }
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
        }
        .padding(22)
        .frame(width: 480)
    }
}
