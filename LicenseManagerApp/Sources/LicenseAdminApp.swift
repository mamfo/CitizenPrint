import SwiftUI
import AppKit

// MARK: - Cores

private enum AdminTheme {
    static let gold = Color(red: 0.906, green: 0.722, blue: 0.416)   // #E7B86A
    static let goldDark = Color(red: 0.71, green: 0.48, blue: 0.17)  // para texto em fundo claro
    static let dark = Color(red: 0.11, green: 0.098, blue: 0.09)     // #1C1917
    static let green = Color(red: 0.16, green: 0.62, blue: 0.34)
    static let red = Color(red: 0.82, green: 0.24, blue: 0.20)
    static let orange = Color(red: 0.86, green: 0.51, blue: 0.10)

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? gold : goldDark
    }
}

@main
struct FotoPrintLicencasApp: App {
    @StateObject private var model = LicenseAdminModel.shared

    var body: some Scene {
        Window("FotoPrint Licenças", id: "main") {
            LicenseAdminView()
                .environmentObject(model)
        }
        .defaultSize(width: 1180, height: 820)
        .windowResizability(.contentMinSize)
    }
}

// MARK: - Vista principal

struct LicenseAdminView: View {
    @EnvironmentObject private var model: LicenseAdminModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            generatorCard
            licensesSection
            detailPanel
            statusBar
        }
        .padding(20)
        .frame(minWidth: 1080, minHeight: 720, alignment: .topLeading)
        .background(Color(nsColor: .windowBackgroundColor))
        .alert(item: $model.cancelTarget) { record in
            Alert(
                title: Text("Cancelar licença \(record.serial)?"),
                message: Text("A licença de \(record.holder) para o Mac \(record.hardware) fica marcada como cancelada e será incluída na lista de revogações publicada no GitHub; o FotoPrint deixa de a aceitar."),
                primaryButton: .destructive(Text("Cancelar licença")) {
                    model.cancelLicense(record)
                },
                secondaryButton: .cancel(Text("Voltar"))
            )
        }
        .sheet(item: $model.editTarget) { record in
            EditLicenseSheet(record: record)
                .environmentObject(model)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("FotoPrint Licenças")
                    .font(.system(size: 20, weight: .bold))
                Text("Gerador e registo de licenças bloqueadas ao número de série do Mac")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: model.keyExists ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(model.keyExists ? AdminTheme.green : AdminTheme.orange)
                Text(model.keyExists ? "Chave privada carregada" : "Chave privada em falta")
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.primary.opacity(0.055)))
        }
    }

    // MARK: Gerador

    private var generatorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GERAR NOVA LICENÇA")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.tertiary)

            HStack(alignment: .bottom, spacing: 12) {
                field("Titular", text: $model.holder, placeholder: "Nome do cliente")
                field("Número de série do Mac", text: $model.hardware, placeholder: "Ex.: GK9DC2QM4H", width: 200)
                field("Número de licença", text: $model.serial, placeholder: "CP-2026-0006", width: 160)
            }

            HStack(alignment: .center, spacing: 10) {
                Text("Validade")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Picker("Validade", selection: $model.isPermanent) {
                    Text("Permanente").tag(true)
                    Text("Dias").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
                .frame(width: 190)

                if !model.isPermanent {
                    TextField("365", text: $model.daysText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 64)
                        .font(.system(size: 12.5))
                    Text("dias")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if let error = model.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(AdminTheme.red)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    model.generateLicense()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("Gerar licença")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(AdminTheme.dark)
                    .padding(.horizontal, 16)
                    .frame(height: 32)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(AdminTheme.gold))
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!model.keyExists)
                .opacity(model.keyExists ? 1 : 0.45)
            }

            Text("Chave privada: ~/.config/citizenprint/license_ed25519_key · Registo: ~/Library/Application Support/FotoPrintLicencas/registro.json")
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(colorScheme == .dark ? 0.07 : 0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        )
    }

    private func field(_ label: String, text: Binding<String>, placeholder: String, width: CGFloat? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12.5))
                .frame(width: width)
                .frame(maxWidth: width == nil ? .infinity : nil)
        }
    }

    // MARK: Lista

    private var licensesSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("Licenças geradas")
                    .font(.system(size: 14, weight: .bold))
                Text("\(model.licenses.count)")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                Text("\(model.activeCount) ativas · \(model.cancelledCount) canceladas")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                Spacer()
                if model.isPublishing {
                    HStack(spacing: 5) {
                        ProgressView().controlSize(.mini)
                        Text("A publicar…")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                Button {
                    Task { await model.publishRevocations() }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.circle")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Publicar revogações")
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundStyle(AdminTheme.accent(colorScheme))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AdminTheme.accent(colorScheme).opacity(0.12)))
                    .overlay(Capsule().strokeBorder(AdminTheme.accent(colorScheme).opacity(0.22), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(model.isPublishing || !model.keyExists)
                .help("Publica no GitHub a lista assinada das licenças canceladas; o FotoPrint consulta-a para rejeitar essas licenças.")
            }
            .padding(.bottom, 8)

            HStack(spacing: 8) {
                Text("Número").frame(width: 112, alignment: .leading)
                Text("Titular").frame(maxWidth: .infinity, alignment: .leading)
                Text("Mac").frame(width: 110, alignment: .leading)
                Text("Emitida").frame(width: 72, alignment: .leading)
                Text("Validade").frame(width: 92, alignment: .leading)
                Text("Estado").frame(width: 82, alignment: .leading)
                Text("Ações").frame(width: 186, alignment: .leading)
            }
            .font(.system(size: 10.5, weight: .bold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            if model.licenses.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "key")
                        .font(.system(size: 22))
                        .foregroundStyle(.tertiary)
                    Text("Ainda não há licenças geradas.")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.licenses) { record in
                            licenseRow(record)
                            Divider().opacity(0.6)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(colorScheme == .dark ? 0.35 : 0.70))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func licenseRow(_ record: ManagedLicense) -> some View {
        let selected = model.selectedSerial == record.serial
        return HStack(spacing: 8) {
            Text(record.serial)
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .frame(width: 112, alignment: .leading)
            Text(record.holder)
                .font(.system(size: 12))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(record.hardware)
                .font(.system(size: 11, design: .monospaced))
                .lineLimit(1)
                .frame(width: 110, alignment: .leading)
            Text(formatAdminDate(record.issuedAt))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            Text(record.expiresAt.map(formatAdminDate) ?? "Permanente")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 92, alignment: .leading)
            statusBadge(record)
                .frame(width: 82, alignment: .leading)
            HStack(spacing: 6) {
                Button {
                    model.copyToken(record)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.primary.opacity(0.06)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Copiar código de licença")

                Button {
                    model.beginEditing(record)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text("Editar")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Alterar titular, Mac ou validade e reemitir o código (mesmo número de licença)")

                if record.isCancelled {
                    Button {
                        model.reactivateLicense(record)
                    } label: {
                        Text("Reativar")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(AdminTheme.green)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AdminTheme.green.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .help("Reativar esta licença e retirá-la da lista de revogações")
                } else {
                    Button {
                        model.requestCancel(record)
                    } label: {
                        Text("Cancelar")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(AdminTheme.red)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AdminTheme.red.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .help("Cancelar esta licença e publicar a lista de revogações")
                }
            }
            .frame(width: 186, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(selected ? AdminTheme.accent(colorScheme).opacity(colorScheme == .dark ? 0.16 : 0.11) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            model.selectedSerial = record.serial
        }
    }

    private func statusBadge(_ record: ManagedLicense) -> some View {
        let color: Color = record.isCancelled ? AdminTheme.red : (record.isExpired ? AdminTheme.orange : AdminTheme.green)
        let text: String = record.statusText
        return Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.13)))
    }

    // MARK: Código da licença selecionada

    private var detailPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let record = model.selectedLicense {
                HStack(spacing: 8) {
                    Text("Código de licença · \(record.serial)")
                        .font(.system(size: 12.5, weight: .semibold))
                    statusBadge(record)
                    Spacer()
                    Button {
                        model.beginEditing(record)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Editar licença…")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Alterar titular, Mac ou validade e reemitir a licença com o mesmo número")

                    Button {
                        model.copyToken(record)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Copiar código")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(AdminTheme.accent(colorScheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AdminTheme.accent(colorScheme).opacity(0.12)))
                        .overlay(Capsule().strokeBorder(AdminTheme.accent(colorScheme).opacity(0.22), lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }

                ScrollView {
                    Text(record.token)
                        .font(.system(size: 11, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
                .frame(height: 58)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(nsColor: .textBackgroundColor).opacity(colorScheme == .dark ? 0.55 : 0.92))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                )

                Text(detailNote(record))
                    .font(.system(size: 11))
                    .foregroundStyle(record.isCancelled ? AdminTheme.orange : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Selecione uma licença na lista para ver e copiar o código.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 18)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(colorScheme == .dark ? 0.07 : 0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        )
    }

    private func detailNote(_ record: ManagedLicense) -> String {
        if record.isCancelled {
            let date = record.cancelledAt.map(formatAdminDate) ?? "—"
            return "Cancelada em \(date). Para invalidar no FotoPrint, publique as revogações no GitHub: o FotoPrint consulta a lista assinada na próxima verificação (ou ao abrir)."
        }
        let validity = record.expiresAt.map { "Válida até \(formatAdminDate($0))." } ?? "Licença permanente."
        return "\(validity) Para ativar no Mac \(record.hardware): FotoPrint → Definições (⌘,) → Licença → colar o código → Ativar licença."
    }

    // MARK: Barra de estado

    private var statusBar: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(model.statusMessage)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            if let published = model.lastPublishedAt {
                Text("Última publicação: \(formatAdminDate(published))")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}


// MARK: - Folha de edição / reemissão

struct EditLicenseSheet: View {
    @EnvironmentObject private var model: LicenseAdminModel
    let record: ManagedLicense
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Editar licença \(record.serial)")
                    .font(.system(size: 17, weight: .bold))
                Text("O código é reassinado com os dados alterados, mantendo o mesmo número de licença. O código anterior continua tecnicamente válido até expirar; para o invalidar, cancele a licença e emita uma nova com outro número.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Titular")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                    TextField("Nome do cliente", text: $model.editHolder)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12.5))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Número de série do Mac")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                    TextField("Ex.: GK9DC2QM4H", text: $model.editHardware)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12.5))
                }
                Toggle("Licença permanente", isOn: $model.editIsPermanent)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12.5))
                if !model.editIsPermanent {
                    DatePicker("Válida até", selection: $model.editExpiryDate, displayedComponents: .date)
                        .datePickerStyle(.field)
                        .font(.system(size: 12.5))
                }
            }

            if let error = model.editErrorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(AdminTheme.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                Spacer()
                Button {
                    model.cancelEditing()
                } label: {
                    Text("Cancelar")
                        .font(.system(size: 12.5, weight: .semibold))
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.07)))
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    model.saveEdit()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("Guardar e reemitir")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(AdminTheme.dark)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(AdminTheme.gold))
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!model.keyExists)
                .opacity(model.keyExists ? 1 : 0.45)
            }
        }
        .padding(22)
        .frame(width: 500)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
