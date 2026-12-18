import SwiftUI
import AppKit

// MARK: - Formatação de horas

enum EventTimeFormat {
    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

// MARK: - Área principal do evento

struct EventMainView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var license: LicenseManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openSettings) private var openSettings

    private let columns = [
        GridItem(.adaptive(minimum: 118, maximum: 146), spacing: 16, alignment: .top)
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.canvasTop(colorScheme), Theme.canvasBottom(colorScheme)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if !license.isLicensed {
                lockedView
            } else {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                        if model.eventEntries.isEmpty {
                            eventEmptyState
                        } else {
                            eventGrid
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 1)

                    EventHistoryPanel()
                        .frame(width: 296)
                }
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

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(headerTitle)
                    .font(.system(size: 21, weight: .bold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(headerSubtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if model.activeEvent != nil {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(red: 0.18, green: 0.68, blue: 0.38))
                        .frame(width: 7, height: 7)
                    Text("Evento activo")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.055)))
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 22)
        .padding(.bottom, 16)
    }

    private var headerTitle: String {
        if let event = model.activeEvent {
            return "Evento · \(event.name)"
        }
        return "Fotografias por número"
    }

    private var headerSubtitle: String {
        var parts: [String] = []
        if let event = model.activeEvent {
            parts.append("Início às \(EventTimeFormat.shortTime.string(from: event.startedAt))")
            let total = event.totalPhotos
            parts.append(total == 1 ? "1 foto impressa" : "\(total) fotos impressas")
        } else {
            parts.append("Inicie um evento na barra lateral para registar as fotografias impressas")
        }
        if model.eventRequestedCount > 0 {
            parts.append("\(model.eventSelectedCount) de \(model.eventRequestedCount) seleccionadas")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Grelha

    private var eventGrid: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                LazyVGrid(columns: columns, spacing: 18) {
                    ForEach(model.eventEntries) { entry in
                        EventNumberTile(entry: entry)
                    }
                }

                HStack(spacing: 12) {
                    Text(selectionSummary)
                        .font(.system(size: 12.5, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Spacer()
                    if !model.eventMissingNumbers.isEmpty {
                        Text("Não encontradas: \(missingList)")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.red)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help("Não encontradas: \(missingList)")
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 24)
        }
    }

    private var selectionSummary: String {
        let found = model.eventSelectedCount
        let requested = model.eventRequestedCount
        return "\(found) de \(requested) fotografia(s) seleccionadas"
    }

    private var missingList: String {
        model.eventMissingNumbers.map(String.init).joined(separator: ", ")
    }

    // MARK: Estado vazio

    private var eventEmptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: model.activeEvent == nil ? "calendar.badge.plus" : (model.eventFolderURL == nil ? "folder" : "number.circle"))
                .font(.system(size: 38, weight: .regular))
                .foregroundStyle(Color.brand.opacity(0.75))
                .padding(.bottom, 2)
            Text(emptyTitle)
                .font(.system(size: 18, weight: .bold))
                .multilineTextAlignment(.center)
            Text(emptyDetail)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
                .fixedSize(horizontal: false, vertical: true)
            if model.activeEvent == nil {
                Text("Passo 1 na barra lateral: dê um nome ao evento e clique «Iniciar evento».")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyTitle: String {
        if model.activeEvent == nil { return "Comece por marcar o evento" }
        if model.eventFolderURL == nil { return "Escolha a pasta das fotografias" }
        return "Introduza os números das fotografias"
    }

    private var emptyDetail: String {
        if model.activeEvent == nil {
            return "Cada evento guarda o total de fotografias impressas. No fim, os totais são gravados num ficheiro CSV ou JSON para exportar."
        }
        if model.eventFolderURL == nil {
            return "Seleccione a pasta onde estão as fotografias numeradas (por exemplo 101.jpg, 102.jpg, 103.png)."
        }
        return "Escreva um número por linha na barra lateral. As fotografias encontradas aparecem aqui; as que faltam ficam assinaladas a vermelho."
    }

    // MARK: Modo limitado (sem licença)

    private var lockedView: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.12))
                    .frame(width: 74, height: 74)
                Image(systemName: "lock.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.brandOrange)
            }
            Text("Modo Evento disponível com licença")
                .font(.system(size: 22, weight: .bold))
            Text("O CitizenPrint instala-se e funciona em modo limitado. Com uma licença activa desbloqueia o modo Evento, as fotografias por número, o histórico de impressões e a exportação de totais para CSV ou JSON.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 480)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 9) {
                lockedFeature("calendar.badge.clock", "Iniciar e terminar eventos, com contagem de fotografias impressas")
                lockedFeature("number.circle", "Imprimir fotografias por número, uma grelha com as encontradas e as que faltam")
                lockedFeature("doc.badge.arrow.up", "Exportar os totais do evento em CSV ou JSON (pronto para CRM)")
                lockedFeature("arrow.triangle.2.circlepath", "Actualizações automáticas (só com licença activa)")
            }
            .padding(.top, 4)

            Button {
                openSettings()
            } label: {
                Label("Activar licença…", systemImage: "key.fill")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .frame(height: 38)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(LinearGradient.brandButton))
                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            .padding(.top, 4)

            Text("Sem licença pode imprimir até \(LicensePolicy.maxUnlicensedPhotosPerJob) fotografias por trabalho no modo Fotografias.")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .padding(34)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func lockedFeature(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(width: 18)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Célula da grelha

struct EventNumberTile: View {
    let entry: EventNumberEntry

    private var isLoading: Bool {
        entry.url != nil && entry.photo == nil && !entry.failed
    }

    private var isMissing: Bool {
        entry.url == nil || entry.failed
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isMissing ? Color.red.opacity(0.08) : Color.primary.opacity(0.06))
                if let photo = entry.photo {
                    Image(decorative: photo.thumbnail, scale: 1)
                        .resizable()
                        .interpolation(.medium)
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .padding(8)
                } else if isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 27, weight: .semibold))
                        .foregroundStyle(.red)
                }
            }
            .frame(width: 110, height: 110)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isMissing ? Color.red.opacity(0.28) : Color.primary.opacity(0.10), lineWidth: 1)
            )

            Text(String(entry.number))
                .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(isMissing ? Color.red : (isLoading ? Color.secondary : Color.primary))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .help(entry.url?.lastPathComponent ?? "Fotografia \(entry.number) não encontrada")
    }
}

// MARK: - Histórico de impressões do evento

struct EventHistoryPanel: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            columnHeaders
            Divider()
            if model.eventPrintsNewestFirst.isEmpty {
                emptyHistory
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.eventPrintsNewestFirst) { record in
                            historyRow(record)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            Divider()
            footer
        }
        .background(Theme.sidebarBackground(colorScheme).opacity(0.94))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Fotos Impressas")
                .font(.system(size: 14, weight: .bold))
            if let event = model.activeEvent {
                Text("Evento: \(event.name)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("Sem evento activo")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var columnHeaders: some View {
        HStack(spacing: 6) {
            Text("Fotos").frame(maxWidth: .infinity, alignment: .leading)
            Text("Hora").frame(width: 56, alignment: .leading)
            Text("Total").frame(width: 30, alignment: .trailing)
            Color.clear.frame(width: 20, height: 12)
        }
        .font(.system(size: 10.5, weight: .bold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }

    private var emptyHistory: some View {
        VStack {
            Spacer()
            Text(model.activeEvent == nil
                 ? "Inicie um evento para começar a registar fotografias."
                 : "Ainda não foi impressa nenhuma foto.")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 22)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func historyRow(_ record: EventPrintRecord) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Text(record.numbers.map(String.init).joined(separator: ","))
                    .font(.system(size: 11.5, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(record.numbers.map(String.init).joined(separator: ", "))
                if record.isSimulated {
                    Text("simulada")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.brandOrange.opacity(0.13)))
                        .fixedSize(horizontal: true, vertical: false)
                        .help("Registo de teste (impressão simulada, não enviada para a impressora)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(EventTimeFormat.time.string(from: record.date))
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 56, alignment: .leading)
            Text(String(record.total))
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
                .frame(width: 30, alignment: .trailing)
            Button {
                model.deleteEventPrint(id: record.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Eliminar este registo")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            model.refillEventNumbers(from: record)
        }
        .help("Duplo clique para repor estes números no editor")
    }

    private var footer: some View {
        VStack(spacing: 9) {
            HStack {
                Text("Total impresso")
                    .font(.system(size: 12.5, weight: .semibold))
                Spacer()
                Text(String(model.activeEvent?.totalPhotos ?? 0))
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
            }

            Button {
                model.requestClearEventHistory()
            } label: {
                Text("Eliminar registos")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06)))
                    .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(model.activeEvent == nil || (model.activeEvent?.prints.isEmpty ?? true))
            .opacity((model.activeEvent == nil || (model.activeEvent?.prints.isEmpty ?? true)) ? 0.4 : 1)
            .help("Eliminar todos os registos do evento actual (pede confirmação)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

// MARK: - Barra lateral do evento

struct EventSidebarView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var license: LicenseManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openSettings) private var openSettings
    @StateObject private var draftName = LocalState("")

    var body: some View {
        if license.isLicensed {
            licensedSidebar
        } else {
            lockedSidebar
        }
    }

    // MARK: Modo limitado

    private var lockedSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("Evento")
                    .font(.system(size: 18, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .padding(.bottom, 10)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                    Text("Disponível com licença activa")
                        .font(.system(size: 13, weight: .semibold))
                }
                Text("O modo Evento permite marcar o evento, imprimir fotografias por número e guardar os totais num ficheiro CSV ou JSON no fim. Sem licença, a app instala-se e funciona em modo limitado.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    openSettings()
                } label: {
                    Label("Activar licença…", systemImage: "key.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(LinearGradient.brandButton))
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.brandOrange.opacity(colorScheme == .dark ? 0.14 : 0.09))
            )
            .padding(.horizontal, 16)

            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Licenciado

    private var licensedSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            eventSection
            Divider().padding(.horizontal, 16)
            folderSection
            numbersSection
            Divider().padding(.horizontal, 16)
            optionsSection
            Divider().padding(.horizontal, 16)
            footerSection
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text("Evento")
                .font(.system(size: 18, weight: .bold))
            if let event = model.activeEvent {
                Text(event.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.brand.opacity(0.11)))
                    .help("Evento activo: \(event.name)")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 2)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var eventSection: some View {
        if let event = model.activeEvent {
            VStack(alignment: .leading, spacing: 7) {
                sectionLabel("EVENTO EM CURSO")
                HStack(spacing: 10) {
                    Label("Início \(EventTimeFormat.shortTime.string(from: event.startedAt))", systemImage: "clock")
                    Spacer()
                    Text(event.totalPhotos == 1 ? "1 foto impressa" : "\(event.totalPhotos) fotos impressas")
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)

                Button {
                    model.requestFinishEvent()
                } label: {
                    Label("Terminar evento…", systemImage: "checkmark.seal")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.brandOrange.opacity(colorScheme == .dark ? 0.16 : 0.11)))
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("Termina o evento e guarda os totais num ficheiro CSV ou JSON para exportar")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        } else {
            VStack(alignment: .leading, spacing: 7) {
                sectionLabel("INICIAR EVENTO")
                TextField("Nome do evento", text: Binding(
                    get: { draftName.value },
                    set: { draftName.value = $0 }
                ))
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .font(.system(size: 12.5))
                .onSubmit { startDraftEvent() }

                Button {
                    startDraftEvent()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Iniciar evento")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 30)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(LinearGradient.brandButton).opacity(canStartEvent ? 1 : 0.4))
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!canStartEvent)

                Text("Marque o evento antes de imprimir para registar a quantidade de fotografias.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }

    private var canStartEvent: Bool {
        !draftName.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func startDraftEvent() {
        guard canStartEvent else { return }
        model.startEvent(named: draftName.value)
        if model.activeEvent?.name == draftName.value.trimmingCharacters(in: .whitespacesAndNewlines) {
            draftName.value = ""
        }
    }

    private var folderSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionLabel("PASTA DAS FOTOGRAFIAS")
            Text(model.eventFolderURL?.path ?? "Nenhuma pasta seleccionada")
                .font(.system(size: 11))
                .foregroundStyle(model.eventFolderURL == nil ? Color.secondary : Color.primary)
                .lineLimit(2)
                .truncationMode(.middle)
                .help(model.eventFolderURL?.path ?? "Escolha a pasta com as fotografias numeradas")
            HStack(spacing: 6) {
                Button {
                    model.chooseEventFolder()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "folder")
                        Text("Selecionar pasta…")
                            .lineLimit(1)
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.brand.opacity(0.11)))
                    .overlay(Capsule().strokeBorder(Color.brand.opacity(0.20), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Escolhe a pasta com as fotografias numeradas (ex.: 101.jpg)")

                Button {
                    model.requestRenameEventPhotos()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "number")
                        Text("Renomear fotos…")
                            .lineLimit(1)
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.brand.opacity(0.11)))
                    .overlay(Capsule().strokeBorder(Color.brand.opacity(0.20), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Renomeia as fotografias da pasta, por ordem de nome, para 1.jpg, 2.jpg… (sem zeros à esquerda)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 9)
        .padding(.bottom, 8)
    }

    private var numbersSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionLabel("NÚMEROS DAS FOTOS")
            Text("Um número por linha · repita para cópias")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .help("Cada linha é uma fotografia/cópia: escreva o mesmo número duas vezes para imprimir duas cópias dessa fotografia.")

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .textBackgroundColor).opacity(colorScheme == .dark ? 0.55 : 0.92))
                TextEditor(text: Binding(
                    get: { model.eventNumbersText },
                    set: { model.updateEventNumbersText($0) }
                ))
                .font(.system(size: 13, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
            }
            .frame(minHeight: 50, maxHeight: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
            )

            if model.eventHasPendingPhotos {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    Text("A carregar fotografias…")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
            }

            if !model.eventMissingNumbers.isEmpty {
                Text("Não encontradas: \(model.eventMissingNumbers.map(String.init).joined(separator: ", "))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .help("Não encontradas: \(model.eventMissingNumbers.map(String.init).joined(separator: ", "))")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 1) {
            sectionLabel("DISPOSIÇÃO")
            Picker("Disposição", selection: $model.layoutMode) {
                ForEach(LayoutMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
            // No modo evento o seletor fica compacto para caber na largura útil da barra lateral.
            .padding(.top, 4)
            .padding(.bottom, 2)

            Text(model.layoutMode.explanation)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .help(model.layoutMode.explanation + (model.isFullSheetMode ? "" : " Cada folha 15×20 cm leva 2 fotos 10×15 cm; a CY-02 corta-as automaticamente."))
        }
        .padding(.horizontal, 16)
        .padding(.top, 9)
        .padding(.bottom, 8)
    }

    private var footerSection: some View {
        let found = model.eventSelectedCount
        let requested = model.eventRequestedCount
        let canPrint = license.isLicensed && model.activeEvent != nil && found > 0 && !model.eventHasPendingPhotos
        let canSimulate = license.isLicensed && model.activeEvent != nil && found > 0 && !model.eventHasPendingPhotos
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                if requested > 0 {
                    Text("\(found) de \(requested) fotografia(s) seleccionadas")
                        .font(.system(size: 11.5, weight: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    Text(model.activeEvent == nil ? "Sem evento activo" : "Sem fotografias seleccionadas")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Button {
                    model.requestSimulatedPrint()
                } label: {
                    Text("Simular impressão")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.brandOrange.opacity(0.12)))
                        .overlay(Capsule().strokeBorder(Color.brandOrange.opacity(0.22), lineWidth: 1))
                        .contentShape(Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.plain)
                .disabled(!canSimulate)
                .opacity(canSimulate ? 1 : 0.4)
                .help("Impressão simulada para teste: regista as fotos actuais no evento e no histórico sem enviar nada para a impressora")
            }

            Button {
                model.requestPrintDemoSheets()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("Folha demo 15×20 · 9 miniaturas")
                        .lineLimit(1)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.brand.opacity(0.10)))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.brand.opacity(0.18), lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(model.eventFolderURL == nil)
            .opacity(model.eventFolderURL == nil ? 0.45 : 1)
            .help("Imprime todas as fotografias numeradas da pasta em folhas 15×20 cm na horizontal (20×15 cm), 9 miniaturas por folha (3×3), cada uma com o número da foto. Não conta como fotografia impressa no evento.")

            Button {
                model.requestEventPrint()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "printer.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(model.eventPrintButtonTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient.brandButton)
                        .opacity(canPrint ? 1 : 0.4)
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(!canPrint)
            .help(eventPrintHelp(canPrint: canPrint))

            Text(eventFooterHint(found: found, canPrint: canPrint))
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 9)
        .padding(.bottom, 10)
    }

    private func eventPrintHelp(canPrint: Bool) -> String {
        if canPrint {
            return "Confirma e abre o diálogo de impressão. As fotografias impressas ficam registadas no evento «\(model.activeEvent?.name ?? "")» (⌘P)."
        }
        if model.activeEvent == nil {
            return "Inicie um evento na barra lateral para poder imprimir."
        }
        if model.eventHasPendingPhotos {
            return "A carregar as fotografias…"
        }
        return "Escolha a pasta e introduza números de fotografias existentes."
    }

    private func eventFooterHint(found: Int, canPrint: Bool) -> String {
        if model.activeEvent == nil {
            return "Inicie um evento antes de imprimir: as fotografias impressas são contadas no total do evento."
        }
        if found == 0 {
            return "As fotografias são procuradas na pasta pelo número (101.jpg; sem zeros à esquerda)."
        }
        if !canPrint { return "A carregar fotografias…" }
        return model.printPaperHint
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .bold))
            .tracking(0.8)
            .foregroundStyle(.tertiary)
    }
}
