import Foundation

/// Uma entrada da grelha de fotografias por número: o número pedido e o ficheiro
/// encontrado (ou `nil` quando não existe).
struct EventNumberEntry: Identifiable {
    let number: Int
    let url: URL?
    var photo: Photo?
    var failed: Bool = false

    var id: Int { number }
}

/// Parsing dos números e resolução para ficheiros da pasta.
///
/// Regras (como no PhotoPrint, sem zeros à esquerda):
/// - um número inteiro positivo por linha, sem espaços no meio nem prefixos/zeros à esquerda;
///   linhas vazias ou inválidas são ignoradas e os repetidos são colapsados mantendo a ordem;
/// - um ficheiro só corresponde se o nome (sem extensão) for exactamente a representação
///   decimal do número (`101.jpg`, `101.JPG`; `0101.jpg` ou `IMG_0101.jpg` nunca correspondem);
/// - procura apenas na raiz da pasta escolhida, nas extensões suportadas pelo PhotoLoader.
enum PhotoNumbering {

    /// Ordem de preferência quando existem vários ficheiros para o mesmo número
    /// (por exemplo `101.jpg` e `101.jpeg`).
    static let extensionPriority: [String] = [
        "jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "bmp", "gif", "webp", "jp2"
    ]

    /// Devolve os números únicos pedidos, pela ordem em que aparecem no texto.
    /// Rejeita zeros à esquerda (`0105`), zeros, negativos, espaços internos e texto.
    static func parseNumbers(_ text: String) -> [Int] {
        var seen = Set<Int>()
        var result: [Int] = []
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            guard line.allSatisfy({ $0.isASCII && $0.isNumber }) else { continue }
            guard line.first != "0" else { continue }
            guard let value = Int(line), value > 0 else { continue }
            if seen.insert(value).inserted {
                result.append(value)
            }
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

    /// Resolve os números pedidos a partir de uma lista de ficheiros candidatos.
    static func resolve(numbers: [Int], availableFiles: [URL]) -> [Int: URL] {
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
        for number in numbers {
            if let hit = best[number] { result[number] = hit.url }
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
}
