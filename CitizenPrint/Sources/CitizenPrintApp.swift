import SwiftUI
import AppKit
import Sparkle

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Handles images opened from Finder ("Abrir com") or dropped on the Dock icon.
    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in
            AppModel.shared.addPhotos(urls: urls)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct CitizenPrintApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel.shared

    /// Sparkle: verifica, descarrega e instala actualizações a partir do feed configurado
    /// em SUFeedURL (releases do GitHub). O comportamento por omissão vem do Info.plist.
    private let updaterController: SPUStandardUpdaterController

    init() {
        updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }

    var body: some Scene {
        Window("CitizenPrint", id: "main") {
            ContentView()
                .environmentObject(model)
                .tint(Color.brand)
        }
        .defaultSize(width: 1220, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                CheckForUpdatesView(updater: updaterController.updater)
            }
            CommandGroup(replacing: .newItem) {
                Button("Adicionar Fotografias…") {
                    model.presentOpenPanel()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandGroup(replacing: .printItem) {
                Button("Imprimir…") {
                    model.printSheets()
                }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(model.photos.isEmpty)

                Button("Exportar PDF…") {
                    model.exportPDF()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(model.photos.isEmpty || model.isExporting)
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
            UpdateSettingsView(updater: updaterController.updater)
        }
    }
}
