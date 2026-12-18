import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openSettings) private var openSettings
    @StateObject private var drop = LocalState(false)

    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
            Rectangle()
                .fill(Color.primary.opacity(0.10))
                .frame(width: 1)
                .ignoresSafeArea()
            if model.workspaceMode == .event {
                EventMainView()
            } else {
                MainPreviewView()
            }
        }
        .frame(minWidth: 1040, minHeight: 680)
        .background(WindowConfigurator())
        .overlay {
            if drop.value {
                dropOverlay
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: drop.value)
        .onDrop(of: [UTType.fileURL.identifier], isTargeted: $drop.value) { providers in
            handleDrop(providers)
        }
        .alert(item: $model.alert) { alert in
            makeAlert(alert)
        }
    }

    // MARK: Alerts

    private func makeAlert(_ alert: AppAlert) -> Alert {
        switch alert {
        case .error(let title, let message):
            return Alert(
                title: Text(title),
                message: Text(message),
                dismissButton: .default(Text("OK"))
            )
        case .pdfExported(let url, let pagesDescription):
            return Alert(
                title: Text("PDF exportado"),
                message: Text("PDF com \(pagesDescription) guardado em «\(url.lastPathComponent)»."),
                primaryButton: .default(Text("Mostrar no Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                },
                secondaryButton: .cancel(Text("OK"))
            )
        case .licenseRequired(let message):
            return Alert(
                title: Text("Licença necessária"),
                message: Text(message),
                primaryButton: .default(Text("Abrir Definições…")) {
                    openSettings()
                },
                secondaryButton: .cancel(Text("Agora não"))
            )
        case .confirmEventPrint(let count):
            let noun = count == 1 ? "1 foto" : "\(count) fotos"
            return Alert(
                title: Text("Confirmar impressão"),
                message: Text("Tem a certeza que quer imprimir \(noun)?"),
                primaryButton: .default(Text("Imprimir")) {
                    model.confirmEventPrint()
                },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        case .confirmSimulatedPrint(let count, let eventName):
            let noun = count == 1 ? "1 foto" : "\(count) fotos"
            return Alert(
                title: Text("Impressão simulada (teste)"),
                message: Text("Registar \(noun) no evento «\(eventName)» como impressão simulada? Nada é enviado para a impressora; o registo fica no histórico e conta para os totais, marcado como simulado."),
                primaryButton: .default(Text("Registar")) {
                    model.confirmSimulatedPrint()
                },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        case .confirmFinishEvent(let name, let totalPhotos):
            let noun = totalPhotos == 1 ? "1 fotografia impressa" : "\(totalPhotos) fotografias impressas"
            return Alert(
                title: Text("Terminar evento"),
                message: Text("Tem a certeza que quer terminar o evento «\(name)»? Foram registadas \(noun). Os totais serão guardados num ficheiro para exportar."),
                primaryButton: .default(Text("Escolher ficheiro…")) {
                    model.confirmFinishEventExport()
                },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        case .confirmClearEventHistory(let eventName):
            return Alert(
                title: Text("Eliminar registos"),
                message: Text("Tem mesmo a certeza que pretende eliminar os registos do evento «\(eventName)»? O total do evento fica a zero."),
                primaryButton: .default(Text("Eliminar")) {
                    model.clearEventHistory()
                },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        case .eventExported(let url, let eventName, let totalPhotos):
            let noun = totalPhotos == 1 ? "1 fotografia impressa" : "\(totalPhotos) fotografias impressas"
            return Alert(
                title: Text("Evento terminado"),
                message: Text("Evento «\(eventName)» terminado com \(noun). Totais guardados em «\(url.lastPathComponent)»."),
                primaryButton: .default(Text("Mostrar no Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                },
                secondaryButton: .cancel(Text("OK"))
            )
        }
    }

    // MARK: Drag & drop

    private var dropOverlay: some View {
        ZStack {
            Color.brand.opacity(0.06).ignoresSafeArea()
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.brand, style: StrokeStyle(lineWidth: 3, dash: [11, 8]))
                .padding(12)
            VStack(spacing: 9) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Color.brand)
                Text("Largue para adicionar fotografias")
                    .font(.system(size: 19, weight: .bold))
                Text("As fotos são emparelhadas duas a duas, duas por cada folha 15×20 cm.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
            .shadow(color: .black.opacity(0.22), radius: 20, x: 0, y: 10)
        }
        .allowsHitTesting(false)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let fileProviders = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !fileProviders.isEmpty else { return false }

        Task { @MainActor in
            var urls: [URL] = []
            for provider in fileProviders {
                if let url = await Self.fileURL(from: provider) {
                    urls.append(url)
                }
            }
            model.addPhotos(urls: urls)
        }
        return true
    }

    private static func fileURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                var url: URL?
                if let data = item as? Data {
                    url = URL(dataRepresentation: data, relativeTo: nil)
                } else if let direct = item as? URL {
                    url = direct
                } else if let string = item as? String {
                    url = URL(string: string)
                }
                continuation.resume(returning: url)
            }
        }
    }
}

/// Applies window settings that SwiftUI does not expose directly and centers the window on the
/// primary display (the one with the menu bar) when it is created, so the app never opens on a
/// secondary display or partially off-screen with the left sidebar cut off.
struct WindowConfigurator: NSViewRepresentable {
    final class CenteringView: NSView {
        private weak var configuredWindow: NSWindow?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window, window !== configuredWindow else { return }
            configuredWindow = window
            window.title = "CitizenPrint"
            window.tabbingMode = .disallowed
            // Center now and again after AppKit/SwiftUI finishes applying the default or
            // restored frame (the second pass makes sure the final position sticks).
            DispatchQueue.main.async { [weak self] in self?.center() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in self?.center() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in self?.center() }
        }

        private func center() {
            guard let window = configuredWindow else { return }
            Self.centerOnPrimaryScreen(window)
        }

        /// Centers the window on the primary display, keeping its size when it fits and shrinking
        /// it (with a small margin) if the display is smaller than the window.
        static func centerOnPrimaryScreen(_ window: NSWindow) {
            guard let screen = NSScreen.screens.first ?? window.screen else { return }
            let visible = screen.visibleFrame
            let margin: CGFloat = 12
            var frame = window.frame
            frame.size.width = min(frame.width, max(visible.width - margin * 2, 320))
            frame.size.height = min(frame.height, max(visible.height - margin * 2, 240))
            frame.origin.x = (visible.midX - frame.width / 2).rounded()
            frame.origin.y = (visible.midY - frame.height / 2).rounded()
            window.setFrame(frame, display: true)
        }
    }

    func makeNSView(context: Context) -> NSView {
        CenteringView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
