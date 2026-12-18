import SwiftUI
import AppKit
import Sparkle

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.relocateLegacyBundleNameIfNeeded()
    }

    /// Handles images opened from Finder ("Abrir com") or dropped on the Dock icon.
    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in
            AppModel.shared.addPhotos(urls: urls)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    /// O Sparkle actualiza a app no próprio sítio e mantém o nome antigo da pasta
    /// (`CitizenPrint.app`) em instalações anteriores à mudança de nome. Se a app estiver
    /// em /Applications (ou ~/Applications) com o nome antigo, renomeia a pasta para
    /// FotoPrint.app, relança a nova instância e termina esta.
    private static func relocateLegacyBundleNameIfNeeded() {
        let bundleURL = Bundle.main.bundleURL.standardizedFileURL
        guard bundleURL.lastPathComponent == "CitizenPrint.app" else { return }
        let parent = bundleURL.deletingLastPathComponent()
        let homeApplications = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications", isDirectory: true)
            .standardizedFileURL
        let allowedParents: Set<String> = [
            URL(fileURLWithPath: "/Applications", isDirectory: true).standardizedFileURL.path,
            homeApplications.path
        ]
        guard allowedParents.contains(parent.path) else { return }
        let fileManager = FileManager.default
        let target = parent.appendingPathComponent("FotoPrint.app")
        guard !fileManager.fileExists(atPath: target.path) else { return }
        guard fileManager.isWritableFile(atPath: parent.path) else { return }

        do {
            try fileManager.moveItem(at: bundleURL, to: target)
        } catch {
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: target, configuration: configuration) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }
}

@main
struct FotoPrintApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel.shared
    @StateObject private var license = LicenseManager.shared
    @StateObject private var updaterHost = UpdaterHost()

    var body: some Scene {
        Window("FotoPrint", id: "main") {
            ContentView()
                .environmentObject(model)
                .environmentObject(license)
                .tint(Color.brand)
        }
        .defaultSize(width: 1220, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                CheckForUpdatesView(host: updaterHost)
            }
            CommandGroup(replacing: .newItem) {
                Button("Adicionar Fotografias…") {
                    model.presentOpenPanel()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandGroup(replacing: .printItem) {
                Button("Imprimir…") {
                    model.printCurrentJob()
                }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(model.workspaceMode == .photos && model.photos.isEmpty)

                Button("Exportar PDF…") {
                    model.exportPDF()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(
                    (model.workspaceMode == .photos ? model.photos.isEmpty : model.eventSelectedCount == 0)
                    || model.isExporting
                )

                Divider()

                Button("Simular Impressão (teste)…") {
                    model.requestSimulatedPrint()
                }
                .disabled(
                    model.workspaceMode != .event
                    || model.activeEvent == nil
                    || model.eventSelectedCount == 0
                    || model.eventHasPendingPhotos
                )
            }
            CommandGroup(after: .toolbar) {
                Divider()
                Button("Limpar Lista de Fotografias") {
                    model.clearAll()
                }
                .disabled(model.photos.isEmpty)
            }
            CommandGroup(replacing: .help) {
                Button("Website mamfo.net") {
                    NSWorkspace.shared.open(AppInfo.websiteURL)
                }
                Divider()
                Button("Página do Projecto no GitHub") {
                    NSWorkspace.shared.open(AppInfo.projectURL)
                }
                Button("Novidades e Versões Anteriores") {
                    NSWorkspace.shared.open(AppInfo.releasesURL)
                }
            }
        }

        Settings {
            SettingsView(host: updaterHost)
                .environmentObject(license)
        }
    }
}
