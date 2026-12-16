import SwiftUI
import CoreGraphics

// MARK: - Main preview area

struct MainPreviewView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var help = LocalState(false)

    private let columns = [
        GridItem(.adaptive(minimum: 300, maximum: 470), spacing: 28, alignment: .top)
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.canvasTop(colorScheme), Theme.canvasBottom(colorScheme)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if model.photos.isEmpty {
                EmptyStateView()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        LazyVGrid(columns: columns, spacing: 30) {
                            ForEach(model.sheets) { sheet in
                                SheetCard(sheet: sheet)
                            }
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 22)
                    .padding(.bottom, 36)
                }
            }

            if model.isImporting {
                importingOverlay
            }
        }
        .overlay(alignment: .top) {
            if let message = model.toastMessage {
                ToastView(message: message)
                    .padding(.top, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pré-visualização da impressão")
                    .font(.system(size: 21, weight: .bold))
                Text(headerSubtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if !model.isFullSheetMode {
                HStack(spacing: 6) {
                    Image(systemName: "scissors")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                    Text("Corte automático pela impressora")
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.055)))
                .help("Cada fotografia segue numa página 4×6″ (10×15 cm) e a CY-02 corta o rolo depois de cada foto. A linha tracejada na pré-visualização separa as duas fotos e não é impressa.")
            }
            Button {
                help.value.toggle()
            } label: {
                Label("Como imprimir", systemImage: "questionmark.circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.brand.opacity(0.11)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $help.value, arrowEdge: .bottom) {
                HelpPopover()
            }
        }
    }

    private var headerSubtitle: String {
        let photos = model.photos.count
        let sheets = model.sheets.count
        let photoText = photos == 1 ? "1 fotografia" : "\(photos) fotografias"
        let sheetText = sheets == 1 ? "1 folha de 15×20 cm" : "\(sheets) folhas de 15×20 cm"
        if model.isFullSheetMode {
            return "\(photoText) · \(sheetText) · 1 foto 15×20 cm por folha, sem margens"
        }
        return "\(photoText) · \(sheetText) · 2 fotos por folha, corte automático pela impressora"
    }

    private var importingOverlay: some View {
        VStack(spacing: 10) {
            ProgressView()
                .controlSize(.regular)
            Text("A preparar as fotografias…")
                .font(.system(size: 12.5, weight: .medium))
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 18, x: 0, y: 8)
    }
}

// MARK: - Sheet card

struct SheetCard: View {
    @EnvironmentObject private var model: AppModel
    let sheet: Sheet

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            SheetPaperView(sheet: sheet)

            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Folha \(sheet.index)")
                        .font(.system(size: 13.5, weight: .semibold))
                    Text(sheet.layout.localizedSummary)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Text(detailLine)
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: 4)
                if sheet.isDuplicate {
                    SheetBadge(text: "2.ª cópia", systemImage: "doc.on.doc")
                } else if sheet.hasBlankCell {
                    SheetBadge(text: "metade em branco", systemImage: "rectangle.dashed")
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var detailLine: String {
        if sheet.isDuplicate, let photo = sheet.cells.first ?? nil {
            return "\(photo.name) (repetida)"
        }
        return sheet.cells.map { $0?.name ?? "em branco" }.joined(separator: "  +  ")
    }
}

struct SheetBadge: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Color.brand)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.brand.opacity(0.13)))
            .fixedSize()
    }
}

/// Renders and displays one virtual 15×20 cm strip. The image is produced off the main thread
/// and refreshed whenever the sheet content changes. Photos always fill their cells edge to
/// edge (borderless). Two-up strips get a dashed divider between the two individual photos
/// (on-screen only; the printer cuts each photo).
struct SheetPaperView: View {
    let sheet: Sheet

    @StateObject private var state = SheetPreviewState()

    private var renderKey: String {
        sheet.id
    }

    private var aspectRatio: CGFloat {
        let size = sheet.layout.uprightSizeInches
        return size.width / size.height
    }

    var body: some View {
        ZStack {
            Color.white
            if let image = state.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
            } else {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .strokeBorder(Color.black.opacity(0.10), lineWidth: 0.8)
        )
        .shadow(color: Color.black.opacity(0.24), radius: 10, x: 0, y: 6)
        .task(id: renderKey) {
            let sheet = self.sheet
            let key = renderKey
            let rendered: CGImage? = await Task.detached(priority: .userInitiated) {
                SheetRenderer.render(
                    sheet: sheet,
                    dpi: PaperMetrics.previewDPI,
                    showDivider: sheet.layout.isTwoUp,
                    imageFor: { $0.preview }
                )
            }.value
            guard !Task.isCancelled, key == self.renderKey else { return }
            state.image = rendered
            state.renderedKey = key
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 16) {
            illustration
                .padding(.bottom, 6)

            Text("Arraste fotografias para aqui")
                .font(.system(size: 23, weight: .bold))
            Text("Duas fotos 10×15 cm por cada 15×20 cm de rolo, cortadas automaticamente pela impressora — ou uma fotografia 15×20 cm inteira, quando preferir.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 430)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                model.presentOpenPanel()
            } label: {
                Label("Adicionar fotografias…", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(height: 38)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(LinearGradient.brandButton))
                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            .padding(.top, 2)

            HStack(spacing: 6) {
                Text("Um produto")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                BrandLockup(markSize: 17, showSoftware: false)
            }
            .padding(.top, 2)

            HStack(alignment: .top, spacing: 18) {
                step(number: 1, title: "Adicione as fotos", detail: "JPEG, PNG, HEIC, TIFF…")
                step(number: 2, title: "Confirme a disposição", detail: "lado a lado, empilhadas ou 15×20")
                step(number: 3, title: "Imprima em 15×20 cm", detail: "2 fotos 10×15 ou 1 foto 15×20, com corte automático")
            }
            .padding(.top, 14)
        }
        .padding(36)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var illustration: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.white)
                .frame(width: 226, height: 170)
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.5 : 0.22), radius: 20, x: 0, y: 11)
                .overlay(
                    HStack(spacing: 9) {
                        placeholderTile(
                            colors: [Color(red: 1.00, green: 0.64, blue: 0.30), Color(red: 0.93, green: 0.30, blue: 0.42)],
                            symbol: "sun.max.fill"
                        )
                        placeholderTile(
                            colors: [Color(red: 0.22, green: 0.60, blue: 0.98), Color(red: 0.44, green: 0.33, blue: 0.90)],
                            symbol: "mountain.2.fill"
                        )
                    }
                    .padding(12)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 1.5)
                )
                .rotationEffect(.degrees(-3))
        }
        .frame(height: 182)
    }

    private func placeholderTile(colors: [Color], symbol: String) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
            )
    }

    private func step(number: Int, title: String, detail: String) -> some View {
        VStack(spacing: 5) {
            Text("\(number)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.brand)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.brand.opacity(0.13)))
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .multilineTextAlignment(.center)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 132)
    }
}

// MARK: - Help popover

struct HelpPopover: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Como imprimir na Citizen CY-02")
                .font(.system(size: 15, weight: .bold))
            Text("A app ajusta cada fotografia ao formato 10×15 cm (sem margens) e envia-as em pares para a Citizen CY-02 no formato múltiplo do próprio driver: PR (4x6)x2 nas fotos verticais ou (6x4)x2 nas horizontais. A CY-02 imprime as duas na mesma folha 15×20 cm e corta a folha em duas fotografias individuais de 10×15 cm. No modo 15×20 usa o papel (6x8): uma fotografia 15×20 cm por folha, cortada pela impressora.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 9) {
                helpRow("printer.fill", "Escolha a impressora Citizen CY-02 (a app já a pré-seleciona se o driver estiver instalado).")
                helpRow("rectangle.dashed", "Confirme o papel indicado no lembrete: PR (4x6)x2 ou (6x4)x2 nos modos de duas fotos, ou (6x8) no modo 15×20. Sempre sem margens, a 100 % e sem «ajustar ao papel».")
                helpRow("scissors", "A CY-02 faz o corte por fotografia: imprime as duas fotos 10×15 cm na folha 15×20 cm e corta-a em duas fotografias individuais. Não é preciso cortar à mão; a linha tracejada na pré-visualização só separa as duas fotos e nunca é impressa.")
                helpRow("crop", "Impressão sempre sem margens: cada foto é ajustada para encher a sua área 10×15 cm de bordo a bordo. Se a proporção da foto for diferente da do formato (2:3 nas fotos 10×15 cm; 3:4 nas fotos 15×20 cm), o excesso é recortado ao centro.")
                helpRow("slider.horizontal.3", "Qualidade (High Speed / High Quality), acabamento (Glossy / Matte) e cor definem-se nas opções do driver, dentro do diálogo de impressão.")
                helpRow("leaf.fill", "Com duas fotos por cada folha 15×20 cm poupa metade do papel e da fita de sublimação; se o número de fotos for ímpar, a última é repetida para completar o par.")
            }

            Divider()

            Text("As definições escolhidas no diálogo de impressão (impressora, qualidade, acabamento) ficam guardadas para a próxima vez.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                BrandCredit()
                Spacer(minLength: 0)
                Link("mamfo.net", destination: AppInfo.websiteURL)
                    .font(.system(size: 11, weight: .semibold))
            }
        }
        .padding(18)
        .frame(width: 372)
    }

    private func helpRow(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(width: 18)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Toast

struct ToastView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(red: 0.18, green: 0.68, blue: 0.38))
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 6)
    }
}
