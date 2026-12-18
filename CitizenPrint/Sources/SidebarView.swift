import SwiftUI
import AppKit

// MARK: - Theme

extension Color {
    /// Accent used for text, icons and highlights. Adapts to light / dark appearance.
    static let brand = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark
            ? NSColor(red: 0.40, green: 0.67, blue: 1.00, alpha: 1)
            : NSColor(red: 0.03, green: 0.38, blue: 0.85, alpha: 1)
    })

}

enum Theme {
    static func sidebarBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.135, green: 0.14, blue: 0.155)
            : Color(red: 0.972, green: 0.974, blue: 0.98)
    }

    static func canvasTop(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.095, green: 0.10, blue: 0.115)
            : Color(red: 0.905, green: 0.915, blue: 0.935)
    }

    static func canvasBottom(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.075, green: 0.08, blue: 0.095)
            : Color(red: 0.865, green: 0.88, blue: 0.91)
    }
}

// MARK: - Sidebar

struct SidebarView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var license: LicenseManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brandBar
            modePicker
            if model.workspaceMode == .event {
                EventSidebarView()
            } else {
                header
                addButtonRow
                photoList
                Divider().padding(.horizontal, 16)
                optionsSection
                Divider().padding(.horizontal, 16)
                footerSection
            }
        }
        // Largura fixa da barra lateral; o alinhamento à esquerda e o recorte garantem que
        // nenhum controlo mais largo desloca ou corta o conteúdo (margens de 16 px dos dois lados).
        .frame(width: 344, alignment: .topLeading)
        .clipped()
        .background(Theme.sidebarBackground(colorScheme))
    }

    // MARK: Brand

    private var brandBar: some View {
        HStack(alignment: .center, spacing: 8) {
            BrandLockup(markSize: 26)
            Spacer(minLength: 4)
            if !license.isLicensed {
                Button {
                    openSettings()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("Limitado")
                            .font(.system(size: 9.5, weight: .semibold))
                    }
                    .foregroundStyle(Color.brandOrange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.brandOrange.opacity(0.14)))
                }
                .buttonStyle(.plain)
                .help("Modo limitado — abra as Definições para activar a licença")
            }
            Text("v\(AppInfo.version)")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.primary.opacity(0.05)))
                .help("CitizenPrint \(AppInfo.version) (build \(AppInfo.build)) · um produto mamfo.net Software")
        }
        .padding(.horizontal, 16)
        .padding(.top, 13)
        .padding(.bottom, 9)
    }

    // MARK: Mode picker

    private var modePicker: some View {
        Picker("Modo", selection: $model.workspaceMode) {
            Text("Fotografias").tag(WorkspaceMode.photos)
            Text("Eventos").tag(WorkspaceMode.event)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text("Fotografias")
                .font(.system(size: 18, weight: .bold))
            Text("\(model.photos.count)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
            Spacer()
            if !model.photos.isEmpty {
                Button {
                    model.clearAll()
                } label: {
                    Label("Limpar", systemImage: "trash")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .help("Remover todas as fotografias da lista")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 2)
        .padding(.bottom, 9)
    }

    private var addButtonRow: some View {
        Button {
            model.presentOpenPanel()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                Text("Adicionar fotografias")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("⌘O")
                    .font(.system(size: 11, weight: .medium))
                    .opacity(0.55)
            }
            .foregroundStyle(Color.brand)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.brand.opacity(0.11)))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.brand.opacity(0.22), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    // MARK: Photo list

    @ViewBuilder
    private var photoList: some View {
        if model.photos.isEmpty {
            VStack(spacing: 7) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(.tertiary)
                Text("Ainda não há fotografias")
                    .font(.system(size: 13, weight: .semibold))
                Text("Arraste imagens para a janela ou use o botão acima. Pode largar uma pasta inteira.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 26)
            .frame(maxWidth: .infinity, minHeight: 136, maxHeight: .infinity)
        } else {
            List {
                ForEach(Array(model.photos.enumerated()), id: \.element.id) { index, photo in
                    PhotoRow(photo: photo, index: index, count: model.photos.count)
                        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .onMove { source, destination in
                    model.movePhotos(from: source, to: destination)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.bottom, 12, for: .scrollContent)
            .environment(\.defaultMinListRowHeight, 44)
            .frame(maxHeight: .infinity)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [Theme.sidebarBackground(colorScheme).opacity(0), Theme.sidebarBackground(colorScheme)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 14)
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: Options

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionLabel("DISPOSIÇÃO")
            Picker("Disposição", selection: $model.layoutMode) {
                ForEach(LayoutMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            // O seletor segmentado tem de caber nos 312 px úteis da barra lateral; sem isto
            // o seu tamanho mínimo empurrava todo o conteúdo para a esquerda (cortado).
            .controlSize(.small)

            Text(model.layoutMode.explanation)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !model.isFullSheetMode {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: "scissors")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.top, 1)
                    Text("Cada folha 15×20 cm leva 2 fotos 10×15 cm: a CY-02 imprime as duas e corta-as automaticamente, uma a uma.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .help("As fotografias são ajustadas (sem margens, com recorte central se for preciso) ao formato 10×15 cm. A app envia-as em pares no formato múltiplo do driver Citizen CY: PR (4x6)x2 para fotos verticais ou (6x4)x2 para fotos horizontais — a CY-02 imprime as duas na mesma folha 15×20 cm e corta a folha em duas fotografias de 10×15 cm. Se o número de fotos for ímpar, a última é repetida para completar o par.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 11)
        .padding(.bottom, 10)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .bold))
            .tracking(0.8)
            .foregroundStyle(.tertiary)
    }

    // MARK: Footer

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !license.isLicensed {
                Button {
                    openSettings()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("Modo limitado · activar licença…")
                            .font(.system(size: 10.5, weight: .semibold))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(Color.brandOrange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.brandOrange.opacity(0.10)))
                    .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .help(LicensePolicy.limitedModeDescription)
            }

            if !model.photos.isEmpty {
                savingsSummary
            }

            Button {
                model.printSheets()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "printer.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(model.photos.isEmpty ? "Imprimir" : model.printButtonTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient.brandButton)
                        .opacity(model.photos.isEmpty ? 0.4 : 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(model.photos.isEmpty)
            .help("Abre o diálogo de impressão do macOS com o papel 15×20 cm (6×8″) já configurado (⌘P)")

            HStack(spacing: 10) {
                Button {
                    model.exportPDF()
                } label: {
                    HStack(spacing: 6) {
                        if model.isExporting {
                            ProgressView().controlSize(.mini)
                        } else {
                            Image(systemName: license.isLicensed ? "doc.richtext" : "lock.fill")
                        }
                        Text(model.isExporting ? "A exportar…" : "Exportar PDF…")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(model.photos.isEmpty ? Color.secondary.opacity(0.6) : Color.brand)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.primary.opacity(model.photos.isEmpty ? 0.03 : 0.06)))
                }
                .buttonStyle(.plain)
                .disabled(model.photos.isEmpty || model.isExporting)
                .help(license.isLicensed ? model.exportHelpText : "A exportação PDF requer licença activa (⌘,)")

                Spacer()

                Text(model.isFullSheetMode ? "1 folha = 1 foto" : "Corte automático")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .help(model.isFullSheetMode ? "Uma fotografia 15×20 cm por folha." : "A impressora corta cada fotografia individualmente.")
            }

            Text(model.printPaperHint)
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 11)
        .padding(.bottom, 12)
    }

    private var savingsSummary: some View {
        let tint: Color = model.isFullSheetMode ? .brand : Color(red: 0.16, green: 0.62, blue: 0.34)
        return HStack(alignment: .top, spacing: 9) {
            Image(systemName: model.isFullSheetMode ? "photo.fill" : "leaf.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(summaryTitle)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(summaryDetail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint.opacity(colorScheme == .dark ? 0.16 : 0.10))
        )
    }

    private var summaryTitle: String {
        let photos = model.photos.count
        let sheets = model.sheets.count
        let photoText = photos == 1 ? "1 fotografia" : "\(photos) fotografias"
        let sheetText = sheets == 1 ? "1 folha 15×20 cm" : "\(sheets) folhas 15×20 cm"
        return "\(photoText) → \(sheetText)"
    }

    private var summaryDetail: String {
        if model.isFullSheetMode {
            return "Cada fotografia é impressa em 15×20 cm, uma por folha; a impressora corta no fim de cada uma."
        }
        let saved = model.sheetsSaved
        var parts: [String] = []
        if saved > 0 {
            parts.append(saved == 1 ? "Poupa 1 folha face a imprimir uma foto por folha." : "Poupa \(saved) folhas face a imprimir uma foto por folha.")
        } else if model.photos.count == 1 {
            parts.append("A mesma foto sai duas vezes nesta folha.")
        }
        if model.photos.count % 2 == 1 && model.photos.count > 1 {
            parts.append("A última foto é repetida para completar a folha.")
        }
        if parts.isEmpty { parts.append("Duas fotos em cada folha: menos papel e menos fita.") }
        return parts.joined(separator: " ")
    }
}

// MARK: - Photo row

struct PhotoRow: View {
    @EnvironmentObject private var model: AppModel
    let photo: Photo
    let index: Int
    let count: Int
    @StateObject private var hover = LocalState(false)
    private var isHovering: Bool { hover.value }

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                Image(decorative: photo.thumbnail, scale: 1)
                    .resizable()
                    .interpolation(.medium)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .frame(width: 44, height: 44)
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.8))

            VStack(alignment: .leading, spacing: 2) {
                Text(photo.name)
                    .font(.system(size: 12.5, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(detailText)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 2)

            Button {
                model.rotatePhoto(id: photo.id, by: 90)
            } label: {
                Image(systemName: "rotate.right")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(RowIconButtonStyle())
            .help("Rodar 90° para a direita")

            Button {
                model.removePhoto(id: photo.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9.5, weight: .bold))
            }
            .buttonStyle(RowIconButtonStyle())
            .help("Remover fotografia")
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovering ? Color.primary.opacity(0.055) : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { hover.value = $0 }
        .contextMenu {
            Button("Rodar 90° para a direita") { model.rotatePhoto(id: photo.id, by: 90) }
            Button("Rodar 90° para a esquerda") { model.rotatePhoto(id: photo.id, by: -90) }
            Divider()
            Button("Mover para cima") { model.movePhoto(id: photo.id, offset: -1) }
                .disabled(index == 0)
            Button("Mover para baixo") { model.movePhoto(id: photo.id, offset: 1) }
                .disabled(index >= count - 1)
            Divider()
            Button("Remover fotografia", role: .destructive) { model.removePhoto(id: photo.id) }
        }
    }

    private var detailText: String {
        var parts = ["\(index + 1)", photo.dimensionsText]
        if photo.effectiveAspect < 1 { parts.append("vertical") }
        else if photo.effectiveAspect > 1 { parts.append("horizontal") }
        if photo.isRotated { parts.append("rodada \(photo.rotation)°") }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Button styles

struct RowIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 23, height: 23)
            .foregroundStyle(configuration.isPressed ? Color.primary : Color.secondary)
            .background(Circle().fill(Color.primary.opacity(configuration.isPressed ? 0.15 : 0.06)))
            .contentShape(Circle())
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
