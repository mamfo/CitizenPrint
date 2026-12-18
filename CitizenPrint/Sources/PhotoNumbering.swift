import Foundation

/// Uma entrada da grelha de fotografias por número: o número pedido e o ficheiro
/// encontrado (ou `nil` quando não existe). Cada linha escrita gera uma entrada própria,
/// pelo que números repetidos representam cópias adicionais da mesma fotografia.
struct EventNumberEntry: Identifiable {
    let id: UUID
    let number: Int
    let url: URL?
    var photo: Photo?
    var failed: Bool

    init(id: UUID = UUID(), number: Int, url: URL?, photo: Photo? = nil, failed: Bool = false) {
        self.id = id
        self.number = number
        self.url = url
        self.photo = photo
        self.failed = failed
    }
}

/// Parsing dos números e resolução para ficheiros da pasta.
///
/// Regras (como no PhotoPrint, sem zeros à esquerda):
/// - um número inteiro positivo por linha, sem espaços no meio nem prefixos/zeros à esquerda;
///   linhas vazias ou inválidas são ignoradas;
/// - números repetidos são preservados: cada ocorrência é uma cópia adicional
///   (ex.: `101`, `101`, `102` imprime duas cópias da foto 101 e uma da 102);
/// - um ficheiro só corresponde se o nome (sem extensão) for exactamente a representação
///   decimal do número (`101.jpg`, `101.JPG`; `0101.jpg` ou `IMG_0101.jpg` nunca correspondem);
/// - procura apenas na raiz da pasta escolhida, nas extensões suportadas pelo PhotoLoader.
enum PhotoNumbering {

    /// Ordem de preferência quando existem vários ficheiros para o mesmo número
    /// (por exemplo `101.jpg` e `101.jpeg`).
    static let extensionPriority: [String] = [
        "jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "bmp", "gif", "webp", "jp2"
    ]

    /// Devolve os números pedidos pela ordem em que aparecem no texto, incluindo repetidos
    /// (cada repetição é uma cópia adicional). Rejeita zeros à esquerda (`0105`), zeros,
    /// negativos, espaços internos e texto.
    static func parseNumbers(_ text: String) -> [Int] {
        var result: [Int] = []
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            guard line.allSatisfy({ $0.isASCII && $0.isNumber }) else { continue }
            guard line.first != "0" else { continue }
            guard let value = Int(line), value > 0 else { continue }
            result.append(value)
        }
        return result
    }

    /// Número canónico de um ficheiro: só nomes sem zeros à esquerda nem prefixos,
    /// com uma extensão de imagem suportada. Devolve `nil` caso contrário.
    static func canonicalNumber(for url: URL) -> Int? {
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.lowercased()
        guard !ext.isEmpty, extensionPriority.contains(ext) else { return nil }
        guard !base.isEmpty, base.allSatisfy({ $0.isASCII && $0.isNumber }), base.first != "0" else { return nil }
        guard let value = Int(base), value > 0, String(value) == base else { return nil }
        return value
    }

    /// Índice número → ficheiro, aplicando a prioridade de extensões quando há vários candidatos.
    static func index(availableFiles: [URL]) -> [Int: URL] {
        let rank = Dictionary(uniqueKeysWithValues: extensionPriority.enumerated().map { ($1, $0) })
        var best: [Int: (rank: Int, url: URL)] = [:]
        for url in availableFiles {
            guard let number = canonicalNumber(for: url) else { continue }
            let ext = url.pathExtension.lowercased()
            guard let r = rank[ext] else { continue }
            if let existing = best[number], existing.rank <= r { continue }
            best[number] = (r, url)
        }
        var result: [Int: URL] = [:]
        for (number, hit) in best {
            result[number] = hit.url
        }
        return result
    }

    /// Resolve os números pedidos a partir de uma lista de ficheiros candidatos.
    static func resolve(numbers: [Int], availableFiles: [URL]) -> [Int: URL] {
        let indexMap = index(availableFiles: availableFiles)
        var result: [Int: URL] = [:]
        for number in numbers {
            if let hit = indexMap[number] { result[number] = hit }
        }
        return result
    }

    /// Lê a pasta (apenas o primeiro nível) e resolve os números pedidos.
    static func resolve(numbers: [Int], inFolder folder: URL) -> [Int: URL] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )) ?? []
        return resolve(numbers: numbers, availableFiles: files)
    }

    /// Todas as fotografias numeradas da raiz da pasta, ordenadas pelo número (para a folha demo).
    static func numberedFiles(inFolder folder: URL) -> [(number: Int, url: URL)] {
        let fm = FileManager.default
        let files = (try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )) ?? []
        let regularFiles = files.filter { url in
            var isDirectory: ObjCBool = false
            return fm.fileExists(atPath: url.path, isDirectory: &isDirectory) && !isDirectory.boolValue
        }
        let indexed = index(availableFiles: regularFiles)
        return indexed.keys.sorted().compactMap { number in
            guard let url = indexed[number] else { return nil }
            return (number: number, url: url)
        }
    }
}

// MARK: - Renomear fotografias para números

enum PhotoRenameError: LocalizedError, Equatable {
    case noImages
    case invalidStart
    case differentFolders
    case targetConflict(String)
    case fileSystem(String)

    var errorDescription: String? {
        switch self {
        case .noImages:
            return "Não foram encontradas fotografias suportadas nesta pasta."
        case .invalidStart:
            return "O número inicial tem de ser um inteiro positivo, sem zeros à esquerda."
        case .differentFolders:
            return "Todas as fotografias a renomear têm de estar na mesma pasta."
        case .targetConflict(let name):
            return "Já existe um ficheiro ou pasta chamado «\(name)» que não faz parte das fotografias a renomear."
        case .fileSystem(let message):
            return "Não foi possível renomear as fotografias: \(message)"
        }
    }
}

struct PhotoRenameResult: Equatable {
    let files: [URL]
    let firstNumber: Int
    let lastNumber: Int
    let renamedCount: Int
}

/// Renomeia as fotografias de uma pasta, por ordem natural do nome, para números
/// sequenciais sem zeros à esquerda (`1.jpg`, `2.jpg`, …; a extensão original é mantida).
/// Usa uma renomeação em duas fases para evitar colisões entre nomes antigos e novos.
enum PhotoRenamer {

    /// Fotografias suportadas na raiz da pasta, por ordem natural do nome.
    static func imageFiles(in folder: URL) -> [URL] {
        let fm = FileManager.default
        let contents = (try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )) ?? []
        return contents
            .filter { url in
                guard PhotoLoader.isSupported(url) else { return false }
                var isDirectory: ObjCBool = false
                return fm.fileExists(atPath: url.path, isDirectory: &isDirectory) && !isDirectory.boolValue
            }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    /// Nome de destino para um ficheiro: `<número>.<extensão original>`.
    static func targetURL(for source: URL, number: Int) -> URL {
        let ext = source.pathExtension
        let name = ext.isEmpty ? "\(number)" : "\(number).\(ext)"
        return source.deletingLastPathComponent().appendingPathComponent(name)
    }

    /// Renomeia `files` (na mesma pasta) para `start`, `start + 1`, … mantendo as extensões.
    static func rename(files: [URL], start: Int) throws -> PhotoRenameResult {
        guard start >= 1 else { throw PhotoRenameError.invalidStart }
        guard !files.isEmpty else { throw PhotoRenameError.noImages }

        let fm = FileManager.default
        let folder = files[0].deletingLastPathComponent().standardizedFileURL
        guard files.allSatisfy({ $0.deletingLastPathComponent().standardizedFileURL == folder }) else {
            throw PhotoRenameError.differentFolders
        }
        let sourcePaths = Set(files.map { $0.standardizedFileURL.path })
        var plan: [(source: URL, target: URL)] = []
        var targetPaths = Set<String>()

        for (index, source) in files.enumerated() {
            let target = targetURL(for: source, number: start + index)
            let targetPath = target.standardizedFileURL.path
            guard targetPaths.insert(targetPath).inserted else {
                throw PhotoRenameError.targetConflict(target.lastPathComponent)
            }
            if fm.fileExists(atPath: target.path), !sourcePaths.contains(targetPath) {
                throw PhotoRenameError.targetConflict(target.lastPathComponent)
            }
            plan.append((source: source, target: target))
        }

        // Fase 1: mover todos os originais para nomes temporários únicos na mesma pasta.
        var staged: [(source: URL, temp: URL, target: URL)] = []
        do {
            for item in plan {
                let temp = item.source.deletingLastPathComponent()
                    .appendingPathComponent(".citizenprint-rename-\(UUID().uuidString).tmp")
                try fm.moveItem(at: item.source, to: temp)
                staged.append((source: item.source, temp: temp, target: item.target))
            }
        } catch {
            for item in staged.reversed() where fm.fileExists(atPath: item.temp.path) && !fm.fileExists(atPath: item.source.path) {
                try? fm.moveItem(at: item.temp, to: item.source)
            }
            throw PhotoRenameError.fileSystem(error.localizedDescription)
        }

        // Fase 2: passar dos nomes temporários para os números finais.
        var completed: [(temp: URL, target: URL, source: URL)] = []
        do {
            for item in staged {
                if fm.fileExists(atPath: item.target.path) {
                    throw PhotoRenameError.targetConflict(item.target.lastPathComponent)
                }
                try fm.moveItem(at: item.temp, to: item.target)
                completed.append((item.temp, item.target, item.source))
            }
        } catch {
            for item in completed.reversed() where fm.fileExists(atPath: item.target.path) {
                try? fm.moveItem(at: item.target, to: item.source)
            }
            for item in staged where fm.fileExists(atPath: item.temp.path) && !fm.fileExists(atPath: item.source.path) {
                try? fm.moveItem(at: item.temp, to: item.source)
            }
            if let renameError = error as? PhotoRenameError { throw renameError }
            throw PhotoRenameError.fileSystem(error.localizedDescription)
        }

        let targets = plan.map(\.target)
        return PhotoRenameResult(
            files: targets,
            firstNumber: start,
            lastNumber: start + files.count - 1,
            renamedCount: targets.count
        )
    }
}
