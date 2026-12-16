import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var drop = LocalState(false)

    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
            Rectangle()
                .fill(Color.primary.opacity(0.10))
                .frame(width: 1)
                .ignoresSafeArea()
            MainPreviewView()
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
        case .pdfExported(let url, let sheetCount):
            let sheetsText = sheetCount == 1 ? "1 folha de 15×20 cm" : "\(sheetCount) folhas de 15×20 cm"
            return Alert(
                title: Text("PDF exportado"),
                message: Text("\(sheetsText) guardadas em «\(url.lastPathComponent)»."),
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

/// Applies a few window settings that SwiftUI does not expose directly.
struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.title = "CitizenPrint"
            window.tabbingMode = .disallowed
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
