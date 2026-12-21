import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import AppKit
import CryptoKit

// Testes automáticos do motor de composição (sem interface gráfica).
// Compilar e correr com Tests/run_tests.sh

let outputDir: URL = {
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let dir = root.appendingPathComponent("build/test-output", isDirectory: true)
    try? FileManager.default.removeItem(at: dir)
    try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}()

var failures = 0
var checks = 0

func check(_ condition: @autoclosure () -> Bool, _ message: String, file: StaticString = #file, line: UInt = #line) {
    checks += 1
    if !condition() {
        failures += 1
        print("✘ FALHOU: \(message) (linha \(line))")
    }
}

func section(_ title: String) {
    print("\n── \(title)")
}

// MARK: - Helpers

func makeRGBA(_ width: Int, _ height: Int) -> CGContext {
    CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
}

func savePNG(_ image: CGImage, _ name: String) {
    let url = outputDir.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

/// Returns (r, g, b) of the pixel at column `x`, row `y` counted from the top-left corner.
func pixel(_ image: CGImage, _ x: Int, _ yFromTop: Int) -> (r: Int, g: Int, b: Int) {
    let ctx = makeRGBA(1, 1)
    ctx.interpolationQuality = .none
    let h = CGFloat(image.height)
    ctx.translateBy(x: CGFloat(-x), y: CGFloat(yFromTop) - h + 1)
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let data = ctx.data!.assumingMemoryBound(to: UInt8.self)
    return (Int(data[0]), Int(data[1]), Int(data[2]))
}

func isRed(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.r > 180 && p.g < 80 && p.b < 80 }
func isGreen(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.g > 120 && p.r < 80 && p.b < 80 }
func isBlue(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.b > 180 && p.r < 80 && p.g < 110 }
func isYellow(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.r > 200 && p.g > 180 && p.b < 80 }
func isOrange(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.r > 190 && p.g > 110 && p.g < 190 && p.b < 80 }
func isWhite(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.r > 235 && p.g > 235 && p.b > 235 }
func isSpec(_ p: (r: Int, g: Int, b: Int), _ e: (r: Int, g: Int, b: Int), tolerance: Int = 28) -> Bool {
    abs(p.r - e.r) <= tolerance && abs(p.g - e.g) <= tolerance && abs(p.b - e.b) <= tolerance
}
func describe(_ p: (r: Int, g: Int, b: Int)) -> String { "(\(p.r), \(p.g), \(p.b))" }
/// O sistema de impressão guarda as dimensões do papel em vírgula flutuante de precisão simples.
func sizesMatch(_ a: CGSize, _ b: CGSize, tolerance: CGFloat = 0.01) -> Bool {
    abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
}

// MARK: - Synthetic photos

let red = (r: 220, g: 30, b: 30)
let green = (r: 30, g: 170, b: 50)
let blue = (r: 30, g: 70, b: 220)
let orange = (r: 240, g: 150, b: 20)
let marker = (r: 250, g: 230, b: 20)

/// Draws a solid photo with a white band on the top edge and a yellow marker in the top-left corner.
func makePhotoImage(width: Int, height: Int, color: (r: Int, g: Int, b: Int), bandOnLeft: Bool = false, bandOnBottom: Bool = false) -> CGImage {
    let ctx = makeRGBA(width, height)
    ctx.setFillColor(CGColor(red: CGFloat(color.r) / 255, green: CGFloat(color.g) / 255, blue: CGFloat(color.b) / 255, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let w = CGFloat(width), h = CGFloat(height)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    if bandOnLeft {
        ctx.fill(CGRect(x: 0, y: 0, width: w * 0.12, height: h))
        ctx.setFillColor(CGColor(red: 1, green: 0.9, blue: 0.08, alpha: 1))
        ctx.fill(CGRect(x: w * 0.13, y: h * 0.86, width: w * 0.10, height: h * 0.10))
    } else if bandOnBottom {
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h * 0.12))
        ctx.setFillColor(CGColor(red: 1, green: 0.9, blue: 0.08, alpha: 1))
        ctx.fill(CGRect(x: w * 0.04, y: h * 0.14, width: w * 0.10, height: h * 0.10))
    } else {
        ctx.fill(CGRect(x: 0, y: h * 0.88, width: w, height: h * 0.12))
        ctx.setFillColor(CGColor(red: 1, green: 0.9, blue: 0.08, alpha: 1))
        ctx.fill(CGRect(x: w * 0.04, y: h * 0.74, width: w * 0.10, height: h * 0.10))
    }
    return ctx.makeImage()!
}

func writeImage(_ image: CGImage, _ name: String, type: UTType = .png, properties: [CFString: Any]? = nil) -> URL {
    let url = outputDir.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, properties as CFDictionary?)
    CGImageDestinationFinalize(dest)
    return url
}

func renderPDFPage(_ doc: CGPDFDocument, _ index: Int, scale: CGFloat = 2) -> CGImage {
    let page = doc.page(at: index)!
    let box = page.getBoxRect(.mediaBox)
    let ctx = makeRGBA(Int(box.width * scale), Int(box.height * scale))
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: box.width * scale, height: box.height * scale))
    ctx.scaleBy(x: scale, y: scale)
    ctx.drawPDFPage(page)
    return ctx.makeImage()!
}

// MARK: - Tests

@main
enum RenderTests {
    @MainActor
    static func main() async throws {
        // 1. Synthetic files ---------------------------------------------------------
        section("1. Carregamento e orientação EXIF")
        let redURL = writeImage(makePhotoImage(width: 1200, height: 1800, color: red), "01_retrato_vermelho.png")
        let greenURL = writeImage(makePhotoImage(width: 1200, height: 1800, color: green), "02_retrato_verde.png")
        let blueURL = writeImage(makePhotoImage(width: 1800, height: 1200, color: blue), "03_paisagem_azul.png")
        let orangeURL = writeImage(makePhotoImage(width: 1800, height: 1200, color: orange), "04_paisagem_laranja.png")
        // Raw landscape pixels with EXIF orientation 6 (rotate 90° CW to display).
        // White band on the raw LEFT edge → top edge after rotation.
        let exifRaw = makePhotoImage(width: 1800, height: 1200, color: (r: 150, g: 40, b: 190), bandOnLeft: true)
        let exifProps: [CFString: Any] = [kCGImagePropertyOrientation: 6]
        let exifURL = writeImage(exifRaw, "05_exif_rotacao.jpg", type: .jpeg, properties: exifProps)

        guard let pRed = PhotoLoader.makePhoto(url: redURL),
              let pGreen = PhotoLoader.makePhoto(url: greenURL),
              let pBlue = PhotoLoader.makePhoto(url: blueURL),
              let pOrange = PhotoLoader.makePhoto(url: orangeURL),
              let pExif = PhotoLoader.makePhoto(url: exifURL) else {
            print("✘ Não foi possível carregar as fotografias de teste")
            exit(1)
        }

        check(pRed.baseSize == CGSize(width: 1200, height: 1800), "tamanho base da foto retrato")
        check(pBlue.baseSize == CGSize(width: 1800, height: 1200), "tamanho base da foto paisagem")
        check(pExif.baseSize == CGSize(width: 1200, height: 1800), "tamanho base após orientação EXIF (esperado 1200×1800, obtido \(pExif.baseSize))")
        check(pExif.preview.width < pExif.preview.height, "pré-visualização EXIF deve ficar vertical")
        // Check the EXIF-rotated preview actually looks rotated: top band must be white.
        let exifTop = pixel(pExif.preview, pExif.preview.width / 2, 6)
        check(isWhite(exifTop), "topo da foto EXIF deve ser a banda branca, obtido \(describe(exifTop))")
        print("   fotos de teste carregadas: \(pRed.preview.width)×\(pRed.preview.height), EXIF: \(pExif.preview.width)×\(pExif.preview.height)")

        // 2. Sheet pairing & layout ---------------------------------------------------
        section("2. Emparelhamento e disposição")
        let five = [pRed, pGreen, pBlue, pOrange, pRed]
        let side = SheetBuilder.sheets(photos: five, mode: .sideBySide, duplicateLast: true)
        check(side.count == 3, "5 fotos → 3 folhas (obtido \(side.count))")
        check(side.allSatisfy { $0.layout == .sideBySide }, "modo lado a lado em todas as folhas")
        check(side[2].isDuplicate, "última folha duplica a foto ímpar")
        check(side[2].cells[0]?.id == five[4].id && side[2].cells[1]?.id == five[4].id, "célula duplicada é a 5.ª foto")
        check(side[0].index == 1 && side[2].index == 3, "numeração das folhas")

        let sideNoDup = SheetBuilder.sheets(photos: five, mode: .sideBySide, duplicateLast: false)
        check(sideNoDup[2].hasBlankCell && !sideNoDup[2].isDuplicate, "sem duplicação a última folha fica com metade em branco")
        check(sideNoDup[2].cells.count == 2 && sideNoDup[2].cells[1] == nil, "célula em branco é nil")

        let stacked = SheetBuilder.sheets(photos: [pBlue, pOrange], mode: .stacked, duplicateLast: true)
        check(stacked.count == 1 && stacked[0].layout == .stacked, "modo empilhadas")

        let autoPortrait = SheetBuilder.sheets(photos: [pRed, pGreen], mode: .automatic, duplicateLast: true)
        check(autoPortrait[0].layout == .sideBySide, "automático: duas verticais → lado a lado")
        let autoLandscape = SheetBuilder.sheets(photos: [pBlue, pOrange], mode: .automatic, duplicateLast: true)
        check(autoLandscape[0].layout == .stacked, "automático: duas horizontais → empilhadas")
        let autoMixed = SheetBuilder.sheets(photos: [pRed, pBlue], mode: .automatic, duplicateLast: true)
        check(autoMixed[0].layout == .sideBySide, "automático: mista → lado a lado (empate)")
        let autoFour = SheetBuilder.sheets(photos: [pRed, pGreen, pBlue, pOrange], mode: .automatic, duplicateLast: true)
        check(autoFour.map { $0.layout } == [.sideBySide, .stacked], "automático: decisão por folha")
        let autoSingle = SheetBuilder.sheets(photos: [pBlue], mode: .automatic, duplicateLast: true)
        check(autoSingle.count == 1 && autoSingle[0].layout == .stacked && autoSingle[0].isDuplicate, "automático: uma horizontal → empilhada e duplicada")

        // Modo 15×20: uma fotografia por folha, na vertical ou na horizontal conforme a fotografia.
        let fullMixed = SheetBuilder.sheets(photos: [pRed, pBlue, pExif], mode: .fullSheet, duplicateLast: true)
        check(fullMixed.count == 3, "modo 15×20: 3 fotos → 3 folhas (obtido \(fullMixed.count))")
        check(fullMixed.map { $0.layout } == [.fullPortrait, .fullLandscape, .fullPortrait], "modo 15×20: orientação por foto (obtido \(fullMixed.map { $0.layout }))")
        check(fullMixed.allSatisfy { $0.cells.count == 1 && $0.isFullSheet && !$0.isDuplicate && !$0.hasBlankCell }, "modo 15×20: uma célula por folha, sem duplicação nem metade em branco")
        check(fullMixed[1].cells[0]?.id == pBlue.id, "modo 15×20: a folha 2 leva a foto horizontal")
        check(fullMixed.map { $0.index } == [1, 2, 3], "modo 15×20: numeração das folhas")
        check(fullMixed[0].layout.uprightSizeInches == CGSize(width: 6, height: 8), "folha inteira vertical: 6×8″")
        check(fullMixed[1].layout.uprightSizeInches == CGSize(width: 8, height: 6), "folha inteira horizontal: 8×6″")
        let fullSingle = SheetBuilder.sheets(photos: [pBlue], mode: .fullSheet, duplicateLast: true)
        check(fullSingle.count == 1 && fullSingle[0].layout == .fullLandscape, "modo 15×20: uma foto horizontal ocupa a folha na horizontal")
        let fullSinglePortrait = SheetBuilder.sheets(photos: [pRed], mode: .fullSheet, duplicateLast: false)
        check(fullSinglePortrait.count == 1 && fullSinglePortrait[0].layout == .fullPortrait && !fullSinglePortrait[0].isDuplicate, "modo 15×20: uma foto vertical ocupa a folha na vertical, sem duplicar")
        let fullRotated = SheetBuilder.sheets(photos: [pBlue.rotated(by: 90)], mode: .fullSheet, duplicateLast: true)
        check(fullRotated.count == 1 && fullRotated[0].layout == .fullPortrait, "modo 15×20: foto horizontal rodada 90° → folha vertical")
        let fullStackedForced = SheetBuilder.sheets(photos: [pRed, pBlue], mode: .sideBySide, duplicateLast: true)
        check(fullStackedForced.allSatisfy { $0.layout.isTwoUp }, "modos de duas fotos continuam a produzir folhas de duas fotos")

        // 3. Upright sheet rendering ---------------------------------------------------
        section("3. Composição das folhas (lado a lado e empilhadas)")
        let provider: (Photo) -> CGImage? = { $0.preview }

        let sheetSide = side[0] // red | green
        let imgSide = SheetRenderer.render(sheet: sheetSide, dpi: 100, showDivider: false, imageFor: provider)!
        savePNG(imgSide, "folha_lado_a_lado.png")
        check(imgSide.width == 800 && imgSide.height == 600, "folha lado a lado 800×600 px a 100 dpi (obtido \(imgSide.width)×\(imgSide.height))")
        check(isRed(pixel(imgSide, 200, 300)), "centro da célula esquerda é vermelho, obtido \(describe(pixel(imgSide, 200, 300)))")
        check(isGreen(pixel(imgSide, 600, 300)), "centro da célula direita é verde, obtido \(describe(pixel(imgSide, 600, 300)))")
        check(isYellow(pixel(imgSide, 36, 126)), "marcador amarelo no canto superior esquerdo da 1.ª foto, obtido \(describe(pixel(imgSide, 36, 126)))")
        check(isYellow(pixel(imgSide, 436, 126)), "marcador amarelo no canto superior esquerdo da 2.ª foto, obtido \(describe(pixel(imgSide, 436, 126)))")
        check(isWhite(pixel(imgSide, 200, 10)), "banda branca no topo da 1.ª foto, obtido \(describe(pixel(imgSide, 200, 10)))")
        check(isGreen(pixel(imgSide, 600, 590)), "base da 2.ª foto é verde, obtido \(describe(pixel(imgSide, 600, 590)))")

        let sheetStack = stacked[0] // blue / orange
        let imgStack = SheetRenderer.render(sheet: sheetStack, dpi: 100, showDivider: false, imageFor: provider)!
        savePNG(imgStack, "folha_empilhada.png")
        check(imgStack.width == 600 && imgStack.height == 800, "folha empilhada 600×800 px a 100 dpi (obtido \(imgStack.width)×\(imgStack.height))")
        check(isBlue(pixel(imgStack, 300, 200)), "centro da célula de cima é azul, obtido \(describe(pixel(imgStack, 300, 200)))")
        check(isOrange(pixel(imgStack, 300, 600)), "centro da célula de baixo é laranja, obtido \(describe(pixel(imgStack, 300, 600)))")
        check(isYellow(pixel(imgStack, 54, 84)), "marcador no canto superior esquerdo da foto de cima, obtido \(describe(pixel(imgStack, 54, 84)))")
        check(isYellow(pixel(imgStack, 54, 484)), "marcador no canto superior esquerdo da foto de baixo, obtido \(describe(pixel(imgStack, 54, 484)))")
        check(isWhite(pixel(imgStack, 300, 10)), "banda branca no topo da foto de cima, obtido \(describe(pixel(imgStack, 300, 10)))")

        // 4. Rotation & fit modes ------------------------------------------------------
        section("4. Rotação e preenchimento sem bordas (recorte central)")
        let rotatedRed = pRed.rotated(by: 90)
        check(rotatedRed.rotation == 90, "rotação guardada")
        check(rotatedRed.effectiveSize == CGSize(width: 1800, height: 1200), "tamanho efetivo após rodar 90°")
        let rotatedTwice = rotatedRed.rotated(by: 270)
        check(rotatedTwice.rotation == 0, "rotação normalizada para 0–359")
        let rotatedLeft = pRed.rotated(by: -90)
        check(rotatedLeft.rotation == 270, "rotação negativa normalizada para 270")

        // 90° clockwise: a portrait photo rotated right becomes landscape; placed in a landscape
        // cell (stacked strip) it fits without cropping. Its top band moves to the right edge.
        let sheetRot = Sheet(index: 1, layout: .stacked, cells: [rotatedRed, pOrange], isDuplicate: false)
        let imgRot90 = SheetRenderer.render(sheet: sheetRot, dpi: 100, showDivider: false, imageFor: provider)!
        savePNG(imgRot90, "folha_rodada_90.png")
        check(imgRot90.width == 600 && imgRot90.height == 800, "folha empilhada com foto rodada: 600×800 px")
        check(isRed(pixel(imgRot90, 300, 200)), "centro da foto rodada 90° é vermelho, obtido \(describe(pixel(imgRot90, 300, 200)))")
        check(isWhite(pixel(imgRot90, 570, 200)), "banda branca passou para a direita após rodar 90°, obtido \(describe(pixel(imgRot90, 570, 200)))")
        check(isRed(pixel(imgRot90, 30, 200)), "lado esquerdo da foto rodada 90° é vermelho, obtido \(describe(pixel(imgRot90, 30, 200)))")
        let markerRight = pixel(imgRot90, 474, 36)
        check(isYellow(markerRight), "marcador amarelo passou para o canto superior direito, obtido \(describe(markerRight))")
        check(isOrange(pixel(imgRot90, 300, 600)), "foto de baixo intacta na folha empilhada")

        // Filling (borderless): a rotated landscape photo fills a portrait cell, cropped at the
        // sides, covering every edge (no white margins).
        let sheetRotPortrait = Sheet(index: 1, layout: .sideBySide, cells: [rotatedRed, pGreen], isDuplicate: false)
        let imgFill = SheetRenderer.render(sheet: sheetRotPortrait, dpi: 100, showDivider: false, imageFor: provider)!
        savePNG(imgFill, "folha_rodada_preencher.png")
        check(isRed(pixel(imgFill, 200, 300)), "centro da célula preenchida é vermelho, obtido \(describe(pixel(imgFill, 200, 300)))")
        check(isRed(pixel(imgFill, 200, 6)) && isRed(pixel(imgFill, 200, 594)) && isRed(pixel(imgFill, 6, 300)) && isRed(pixel(imgFill, 394, 300)), "preencher sem bordas: a foto cobre a célula até aos quatro bordos")
        check(isGreen(pixel(imgFill, 600, 300)), "célula direita intacta (verde), obtido \(describe(pixel(imgFill, 600, 300)))")

        let rotated180 = pRed.rotated(by: 180)
        let sheet180 = Sheet(index: 1, layout: .sideBySide, cells: [rotated180, pGreen], isDuplicate: false)
        let img180 = SheetRenderer.render(sheet: sheet180, dpi: 100, showDivider: false, imageFor: provider)!
        check(isWhite(pixel(img180, 200, 585)), "rotação 180° coloca a banda branca em baixo, obtido \(describe(pixel(img180, 200, 585)))")
        check(isRed(pixel(img180, 200, 200)), "centro continua vermelho após 180°")
        check(isYellow(pixel(img180, 364, 474)), "marcador amarelo passa para o canto inferior direito após 180°, obtido \(describe(pixel(img180, 364, 474)))")

        // 90° counter-clockwise (rotation 270): in a landscape cell, the white band moves to the left edge.
        let rotated270 = pRed.rotated(by: 270)
        let sheet270 = Sheet(index: 1, layout: .stacked, cells: [rotated270, pOrange], isDuplicate: false)
        let img270 = SheetRenderer.render(sheet: sheet270, dpi: 100, showDivider: false, imageFor: provider)!
        savePNG(img270, "folha_rodada_270.png")
        check(isWhite(pixel(img270, 30, 200)), "rotação 270° coloca a banda branca à esquerda, obtido \(describe(pixel(img270, 30, 200)))")
        check(isRed(pixel(img270, 570, 200)), "lado direito da foto rodada 270° é vermelho, obtido \(describe(pixel(img270, 570, 200)))")
        check(isYellow(pixel(img270, 126, 364)), "marcador amarelo passa para o canto inferior esquerdo após 270°, obtido \(describe(pixel(img270, 126, 364)))")

        // 5. Preview divider --------------------------------------------------------------
        section("5. Divisória da pré-visualização (fotos individuais)")
        let fullDividerSheet = Sheet(index: 1, layout: .fullPortrait, cells: [pRed], isDuplicate: false)
        let imgDivider = SheetRenderer.render(sheet: sheetSide, dpi: 100, showDivider: true, imageFor: provider)!
        savePNG(imgDivider, "folha_com_divisoria.png")
        var dividerDiff = false
        for y in stride(from: 10, to: 590, by: 7) {
            let a = pixel(imgDivider, 400, y), b = pixel(imgSide, 400, y)
            if abs(a.r - b.r) + abs(a.g - b.g) + abs(a.b - b.b) > 60 { dividerDiff = true; break }
        }
        check(dividerDiff, "divisória tracejada visível entre as duas fotos da pré-visualização")
        let imgDivider200 = SheetRenderer.render(sheet: sheetSide, dpi: 200, showDivider: true, imageFor: provider)!
        savePNG(imgDivider200, "folha_previa_200dpi.png")
        check(imgDivider200.width == 1600 && imgDivider200.height == 1200, "pré-visualização a 200 dpi = 1600×1200")

        // Horizontal divider on stacked strips; full-sheet previews never get one.
        let imgStackDiv = SheetRenderer.render(sheet: sheetStack, dpi: 100, showDivider: true, imageFor: provider)!
        savePNG(imgStackDiv, "folha_empilhada_divisoria.png")
        var stackDivDiff = false
        search: for x in stride(from: 10, to: 590, by: 3) {
            for y in 394...406 {
                let a = pixel(imgStackDiv, x, y), b = pixel(imgStack, x, y)
                if abs(a.r - b.r) + abs(a.g - b.g) + abs(a.b - b.b) > 60 { stackDivDiff = true; break search }
            }
        }
        check(stackDivDiff, "divisória horizontal visível na pré-visualização empilhada")
        let imgFullDiv = SheetRenderer.render(sheet: fullDividerSheet, dpi: 100, showDivider: true, imageFor: provider)!
        check(isRed(pixel(imgFullDiv, 300, 400)) && isRed(pixel(imgFullDiv, 298, 380)), "folha inteira não tem divisória na pré-visualização")
        check(pixel(imgSide, 200, 300) == pixel(imgDivider, 200, 300), "fotos intactas com a divisória")

        // 6. Physical print pages --------------------------------------------------------
        section("6. Páginas físicas de impressão (rotação para o papel 6×8″)")
        let pageSideLandscape = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .landscape, dpi: 100, imageFor: provider)!
        savePNG(pageSideLandscape, "pagina_lado_a_lado_horizontal.png")
        check(pageSideLandscape.width == 800 && pageSideLandscape.height == 600, "página horizontal 800×600 px")
        check(isRed(pixel(pageSideLandscape, 200, 300)) && isGreen(pixel(pageSideLandscape, 600, 300)), "página horizontal: vermelho à esquerda, verde à direita")

        let pageSidePortrait = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .portrait, dpi: 100, imageFor: provider)!
        savePNG(pageSidePortrait, "pagina_lado_a_lado_em_papel_vertical.png")
        check(pageSidePortrait.width == 600 && pageSidePortrait.height == 800, "página vertical 600×800 px")
        check(isGreen(pixel(pageSidePortrait, 300, 200)), "folha lado a lado em papel vertical: metade de cima verde, obtido \(describe(pixel(pageSidePortrait, 300, 200)))")
        check(isRed(pixel(pageSidePortrait, 300, 600)), "folha lado a lado em papel vertical: metade de baixo vermelha, obtido \(describe(pixel(pageSidePortrait, 300, 600)))")
        check(isWhite(pixel(pageSidePortrait, 30, 10)), "banda branca da 2.ª foto junto ao bordo superior, obtido \(describe(pixel(pageSidePortrait, 30, 10)))")

        let pageStackPortrait = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .portrait, dpi: 100, imageFor: provider)!
        savePNG(pageStackPortrait, "pagina_empilhada_vertical.png")
        check(pageStackPortrait.width == 600 && pageStackPortrait.height == 800, "página vertical empilhada 600×800 px")
        check(isBlue(pixel(pageStackPortrait, 300, 200)) && isOrange(pixel(pageStackPortrait, 300, 600)), "página vertical: azul em cima, laranja em baixo")

        let pageStackLandscape = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .landscape, dpi: 100, imageFor: provider)!
        savePNG(pageStackLandscape, "pagina_empilhada_em_papel_horizontal.png")
        check(pageStackLandscape.width == 800 && pageStackLandscape.height == 600, "página horizontal 800×600 px")
        check(isBlue(pixel(pageStackLandscape, 600, 300)), "folha empilhada em papel horizontal: azul à direita, obtido \(describe(pixel(pageStackLandscape, 600, 300)))")
        check(isOrange(pixel(pageStackLandscape, 200, 300)), "folha empilhada em papel horizontal: laranja à esquerda, obtido \(describe(pixel(pageStackLandscape, 200, 300)))")
        check(isWhite(pixel(pageStackLandscape, 790, 300)), "banda branca no bordo direito, obtido \(describe(pixel(pageStackLandscape, 790, 300)))")

        // Print resolution: 600 dpi.
        let page600 = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .landscape, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(page600.width == 4800 && page600.height == 3600, "página de impressão a 600 dpi = 4800×3600 px (obtido \(page600.width)×\(page600.height))")
        let page600p = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .portrait, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(page600p.width == 3600 && page600p.height == 4800, "página vertical a 600 dpi = 3600×4800 px (obtido \(page600p.width)×\(page600p.height))")

        // 6b. Full 15×20 cm sheets ---------------------------------------------------------
        section("6b. Folha inteira 15×20 cm (uma fotografia por folha)")
        let fullPortraitSheet = fullMixed[0]   // red portrait photo, full portrait sheet
        let fullLandscapeSheet = fullMixed[1]  // blue landscape photo, full landscape sheet

        // Portrait 2:3 photo filling a 6×8″ (3:4) sheet: centred crop.
        let fullP = SheetRenderer.render(sheet: fullPortraitSheet, dpi: 100, showDivider: true, imageFor: provider)!
        savePNG(fullP, "folha_inteira_15x20_retrato.png")
        check(fullP.width == 600 && fullP.height == 800, "folha inteira vertical 600×800 px a 100 dpi (obtido \(fullP.width)×\(fullP.height))")
        check(isRed(pixel(fullP, 300, 400)), "centro da folha inteira é vermelho, obtido \(describe(pixel(fullP, 300, 400)))")
        check(isWhite(pixel(fullP, 300, 20)), "banda branca no topo da folha inteira (recorte central), obtido \(describe(pixel(fullP, 300, 20)))")
        check(isRed(pixel(fullP, 300, 790)), "base da folha inteira é vermelha, obtido \(describe(pixel(fullP, 300, 790)))")
        check(isYellow(pixel(fullP, 54, 140)), "marcador amarelo visível na folha inteira, obtido \(describe(pixel(fullP, 54, 140)))")
        // No divider or other line may be drawn on a full-sheet photo.
        var fullHasDivider = false
        for y in stride(from: 80, to: 720, by: 5) where !isRed(pixel(fullP, 300, y)) && !isYellow(pixel(fullP, 300, y)) { fullHasDivider = true; break }
        check(!fullHasDivider, "folha inteira não tem divisória no centro")

        // Landscape 3:2 photo filling an 8×6″ (4:3) sheet: centred crop, no cut line.
        let fullL = SheetRenderer.render(sheet: fullLandscapeSheet, dpi: 100, showDivider: true, imageFor: provider)!
        savePNG(fullL, "folha_inteira_20x15_paisagem.png")
        check(fullL.width == 800 && fullL.height == 600, "folha inteira horizontal 800×600 px a 100 dpi (obtido \(fullL.width)×\(fullL.height))")
        check(isBlue(pixel(fullL, 400, 300)), "centro da folha inteira horizontal é azul, obtido \(describe(pixel(fullL, 400, 300)))")
        check(isBlue(pixel(fullL, 400, 590)), "base da folha inteira horizontal é azul, obtido \(describe(pixel(fullL, 400, 590)))")
        check(isWhite(pixel(fullL, 400, 20)), "banda branca no topo da folha inteira horizontal, obtido \(describe(pixel(fullL, 400, 20)))")
        // A landscape photo is cropped on the sides only: left/right edges show the blue photo, not white margins.
        check(!isWhite(pixel(fullL, 3, 300)) && !isWhite(pixel(fullL, 796, 300)), "folha inteira horizontal preenchida até aos bordos laterais")

        // Physical print page for full sheets (600 dpi and rotated into the other paper orientation).
        let fullPage600P = SheetRenderer.renderPage(sheet: fullPortraitSheet, pageOrientation: .portrait, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(fullPage600P.width == 3600 && fullPage600P.height == 4800, "página de impressão 15×20 vertical a 600 dpi = 3600×4800 px (obtido \(fullPage600P.width)×\(fullPage600P.height))")
        let fullPage600L = SheetRenderer.renderPage(sheet: fullLandscapeSheet, pageOrientation: .landscape, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(fullPage600L.width == 4800 && fullPage600L.height == 3600, "página de impressão 20×15 horizontal a 600 dpi = 4800×3600 px (obtido \(fullPage600L.width)×\(fullPage600L.height))")
        let fullRotPortrait = SheetRenderer.renderPage(sheet: fullLandscapeSheet, pageOrientation: .portrait, dpi: 100, imageFor: provider)!
        savePNG(fullRotPortrait, "pagina_folha_inteira_horizontal_em_papel_vertical.png")
        check(fullRotPortrait.width == 600 && fullRotPortrait.height == 800, "folha inteira horizontal em página vertical: 600×800 px")
        check(isBlue(pixel(fullRotPortrait, 300, 400)), "folha inteira horizontal rodada na página vertical: centro azul, obtido \(describe(pixel(fullRotPortrait, 300, 400)))")
        let fullRotLandscape = SheetRenderer.renderPage(sheet: fullPortraitSheet, pageOrientation: .landscape, dpi: 100, imageFor: provider)!
        savePNG(fullRotLandscape, "pagina_folha_inteira_vertical_em_papel_horizontal.png")
        check(fullRotLandscape.width == 800 && fullRotLandscape.height == 600, "folha inteira vertical em página horizontal: 800×600 px")
        check(isRed(pixel(fullRotLandscape, 400, 300)), "folha inteira vertical rodada na página horizontal: centro vermelho, obtido \(describe(pixel(fullRotLandscape, 400, 300)))")

        // 6c. Individual print pages (printer-side cutting) ------------------------------------
        section("6c. Fotos individuais 10×15 cm (a impressora corta cada página)")
        let sidePages = PrintPageBuilder.pages(from: side)   // 3 pairs, last duplicated → 6 pages
        check(sidePages.count == 6, "3 folhas de duas fotos → 6 páginas individuais 4×6″ (obtido \(sidePages.count))")
        check(sidePages.allSatisfy { $0.layout == .photoPortrait }, "lado a lado → cada foto segue numa página 4×6″ vertical")
        check(sidePages.map { $0.photo.id } == [pRed.id, pGreen.id, pBlue.id, pOrange.id, five[4].id, five[4].id], "ordem das páginas: esquerda, direita, esquerda, direita…")
        check(sidePages.map { $0.sheetIndex } == [1, 1, 2, 2, 3, 3], "páginas agrupadas aos pares por folha 15×20 cm")
        check(Set(sidePages.map { $0.id }).count == 6, "cada página individual tem identificador próprio")

        let noDupPages = PrintPageBuilder.pages(from: sideNoDup)
        check(noDupPages.count == 5, "metade em branco não gera página (5 fotos → 5 páginas, obtido \(noDupPages.count))")
        check(noDupPages.map { $0.sheetIndex } == [1, 1, 2, 2, 3], "última página pertence à folha 3")

        let stackedPages = PrintPageBuilder.pages(from: stacked)
        check(stackedPages.count == 2, "folha empilhada → 2 páginas individuais")
        check(stackedPages.allSatisfy { $0.layout == .photoLandscape }, "empilhadas → cada foto segue numa página 6×4″ horizontal")
        check(stackedPages.map { $0.photo.id } == [pBlue.id, pOrange.id], "ordem das páginas empilhadas: cima, baixo")

        let fullPages = PrintPageBuilder.pages(from: fullMixed)
        check(fullPages.count == 3, "modo 15×20: 3 páginas (uma por folha)")
        check(fullPages.map { $0.layout } == [.fullPortrait, .fullLandscape, .fullPortrait], "modo 15×20: páginas 6×8″, 8×6″, 6×8″")
        check(PrintPageBuilder.pages(from: autoFour).map { $0.layout } == [.photoPortrait, .photoPortrait, .photoLandscape, .photoLandscape], "automático: páginas 4×6″ para o par vertical e 6×4″ para o par horizontal")
        check(PrintPageBuilder.pages(from: []).isEmpty, "sem folhas → sem páginas")

        let redPage = sidePages[0]      // red portrait photo, 4×6″ portrait page
        let greenPage = sidePages[1]
        let bluePage = stackedPages[0]  // blue landscape photo, 6×4″ landscape page
        let orangePage = stackedPages[1]

        let imgRedPage = SheetRenderer.renderPrintPage(redPage, dpi: 100, imageFor: provider)!
        savePNG(imgRedPage, "foto_individual_10x15_vermelha.png")
        check(imgRedPage.width == 400 && imgRedPage.height == 600, "página individual 4×6″ = 400×600 px a 100 dpi (obtido \(imgRedPage.width)×\(imgRedPage.height))")
        check(isRed(pixel(imgRedPage, 200, 300)), "centro da foto individual vermelha, obtido \(describe(pixel(imgRedPage, 200, 300)))")
        check(isWhite(pixel(imgRedPage, 200, 10)), "banda branca no topo da foto individual, obtido \(describe(pixel(imgRedPage, 200, 10)))")
        check(isYellow(pixel(imgRedPage, 36, 126)), "marcador amarelo no canto superior esquerdo da foto individual, obtido \(describe(pixel(imgRedPage, 36, 126)))")
        check(isRed(pixel(imgRedPage, 200, 590)), "base da foto individual vermelha, obtido \(describe(pixel(imgRedPage, 200, 590)))")

        let imgGreenPage = SheetRenderer.renderPrintPage(greenPage, dpi: 100, imageFor: provider)!
        check(imgGreenPage.width == 400 && imgGreenPage.height == 600, "página individual 4×6″ da segunda foto: 400×600 px")
        check(isGreen(pixel(imgGreenPage, 200, 300)) && isWhite(pixel(imgGreenPage, 200, 10)), "página individual verde com banda branca no topo, obtido \(describe(pixel(imgGreenPage, 200, 300)))")

        let imgBluePage = SheetRenderer.renderPrintPage(bluePage, dpi: 100, imageFor: provider)!
        savePNG(imgBluePage, "foto_individual_15x10_azul.png")
        check(imgBluePage.width == 600 && imgBluePage.height == 400, "página individual 6×4″ = 600×400 px a 100 dpi (obtido \(imgBluePage.width)×\(imgBluePage.height))")
        check(isBlue(pixel(imgBluePage, 300, 200)), "centro da foto individual horizontal é azul, obtido \(describe(pixel(imgBluePage, 300, 200)))")
        check(isWhite(pixel(imgBluePage, 300, 20)), "banda branca no topo da foto individual horizontal, obtido \(describe(pixel(imgBluePage, 300, 20)))")
        check(isYellow(pixel(imgBluePage, 54, 84)), "marcador amarelo na foto individual horizontal, obtido \(describe(pixel(imgBluePage, 54, 84)))")

        let imgOrangePage = SheetRenderer.renderPrintPage(orangePage, dpi: 100, imageFor: provider)!
        check(imgOrangePage.width == 600 && imgOrangePage.height == 400, "página individual 6×4″ da quarta foto: 600×400 px")
        check(isOrange(pixel(imgOrangePage, 300, 200)), "centro da página individual laranja, obtido \(describe(pixel(imgOrangePage, 300, 200)))")

        // Forced layouts: a portrait photo on a 6×4″ page ("Empilhadas") and a landscape photo on a 4×6″ page ("Lado a lado").
        let portraitOnLandscape = PrintPage(id: "forced-landscape", sheetIndex: 1, layout: .photoLandscape, photo: pRed)
        let pOnLFill = SheetRenderer.renderPrintPage(portraitOnLandscape, dpi: 100, imageFor: provider)!
        check(pOnLFill.width == 600 && pOnLFill.height == 400, "foto vertical forçada em página horizontal: 600×400 px")
        check(isRed(pixel(pOnLFill, 300, 200)) && isRed(pixel(pOnLFill, 300, 5)), "preencher: foto vertical cobre toda a página horizontal (recorte central), obtido \(describe(pixel(pOnLFill, 300, 5)))")
        check(isRed(pixel(pOnLFill, 5, 200)) && isRed(pixel(pOnLFill, 595, 200)), "preencher: página horizontal preenchida até aos bordos laterais")
        let landscapeOnPortrait = PrintPage(id: "forced-portrait", sheetIndex: 1, layout: .photoPortrait, photo: pBlue)
        let lOnPFill = SheetRenderer.renderPrintPage(landscapeOnPortrait, dpi: 100, imageFor: provider)!
        check(lOnPFill.width == 400 && lOnPFill.height == 600, "foto horizontal forçada em página vertical: 400×600 px")
        check(isBlue(pixel(lOnPFill, 200, 300)) && isBlue(pixel(lOnPFill, 200, 595)), "preencher: foto horizontal cobre toda a página vertical (recorte central), obtido \(describe(pixel(lOnPFill, 200, 595)))")
        // 600 dpi page sizes and rotation into the job's physical page.
        let redPage600 = SheetRenderer.renderPrintPage(redPage, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(redPage600.width == 2400 && redPage600.height == 3600, "página individual 4×6″ a 600 dpi = 2400×3600 px (obtido \(redPage600.width)×\(redPage600.height))")
        let bluePage600 = SheetRenderer.renderPrintPage(bluePage, dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(bluePage600.width == 3600 && bluePage600.height == 2400, "página individual 6×4″ a 600 dpi = 3600×2400 px (obtido \(bluePage600.width)×\(bluePage600.height))")
        let fullPageRed600 = SheetRenderer.renderPrintPage(fullPages[0], dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(fullPageRed600.width == 3600 && fullPageRed600.height == 4800, "página 15×20 cm vertical a 600 dpi = 3600×4800 px")
        let fullPageBlue600 = SheetRenderer.renderPrintPage(fullPages[1], dpi: PaperMetrics.printDPI, imageFor: provider)!
        check(fullPageBlue600.width == 4800 && fullPageBlue600.height == 3600, "página 20×15 cm horizontal a 600 dpi = 4800×3600 px")

        let blueOnPortraitJob = SheetRenderer.renderPrintPage(bluePage, pageOrientation: .portrait, dpi: 100, imageFor: provider)!
        savePNG(blueOnPortraitJob, "foto_individual_6x4_em_pagina_vertical.png")
        check(blueOnPortraitJob.width == 400 && blueOnPortraitJob.height == 600, "página 6×4″ rodada em trabalho vertical: 400×600 px (4×6″)")
        check(isBlue(pixel(blueOnPortraitJob, 200, 300)), "página 6×4″ rodada: centro azul, obtido \(describe(pixel(blueOnPortraitJob, 200, 300)))")
        let redOnLandscapeJob = SheetRenderer.renderPrintPage(redPage, pageOrientation: .landscape, dpi: 100, imageFor: provider)!
        savePNG(redOnLandscapeJob, "foto_individual_4x6_em_pagina_horizontal.png")
        check(redOnLandscapeJob.width == 600 && redOnLandscapeJob.height == 400, "página 4×6″ rodada em trabalho horizontal: 600×400 px (6×4″)")
        check(isRed(pixel(redOnLandscapeJob, 300, 200)), "página 4×6″ rodada: centro vermelho, obtido \(describe(pixel(redOnLandscapeJob, 300, 200)))")

        // 7. PDF export -------------------------------------------------------------------
        section("7. Exportação PDF (uma página por fotografia impressa)")
        let exportSheets = [
            sheetSide, sheetStack,
            Sheet(index: 3, layout: .sideBySide, cells: [pExif, pRed], isDuplicate: false),
            Sheet(index: 4, layout: .fullPortrait, cells: [pRed], isDuplicate: false),
            Sheet(index: 5, layout: .fullLandscape, cells: [pBlue], isDuplicate: false)
        ]
        let exportPages = PrintPageBuilder.pages(from: exportSheets)
        check(exportPages.count == 8, "5 folhas → 8 páginas (6 fotos 10×15 cm + 1 foto 15×20 vertical + 1 foto 20×15 horizontal), obtido \(exportPages.count)")
        let pdfURL = outputDir.appendingPathComponent("fotografias_15x20.pdf")
        try PDFExporter.export(pages: exportPages, to: pdfURL, dpi: 150, imageFor: provider)
        guard let doc = CGPDFDocument(pdfURL as CFURL) else {
            print("✘ PDF não foi criado")
            exit(1)
        }
        check(doc.numberOfPages == 8, "PDF com 8 páginas (obtido \(doc.numberOfPages))")
        let expectedBoxes: [CGSize] = [
            CGSize(width: 288, height: 432), CGSize(width: 288, height: 432),  // red, green: 4×6″
            CGSize(width: 432, height: 288), CGSize(width: 432, height: 288),  // blue, orange: 6×4″
            CGSize(width: 288, height: 432), CGSize(width: 288, height: 432),  // exif (purple), red: 4×6″
            CGSize(width: 432, height: 576),                                   // full 15×20 vertical
            CGSize(width: 576, height: 432)                                    // full 20×15 horizontal
        ]
        for (i, expected) in expectedBoxes.enumerated() {
            let box = doc.page(at: i + 1)!.getBoxRect(.mediaBox)
            check(box.size == expected, "página \(i + 1) do PDF em \(Int(expected.width / 72))×\(Int(expected.height / 72))″ (obtido \(box.size))")
        }
        var renderedPages: [CGImage] = []
        for i in 1...exportPages.count {
            let img = renderPDFPage(doc, i)   // scale 2: 4×6″ → 576×864, 6×4″ → 864×576, 6×8″ → 864×1152, 8×6″ → 1152×864
            renderedPages.append(img)
            savePNG(img, "pdf_pagina\(i).png")
        }
        check(renderedPages[0].width == 576 && renderedPages[0].height == 864, "render da página 1: 576×864 px")
        check(isRed(pixel(renderedPages[0], 288, 432)) && isWhite(pixel(renderedPages[0], 288, 30)), "página 1 do PDF: foto vermelha individual com banda branca no topo, obtido \(describe(pixel(renderedPages[0], 288, 432)))")
        check(isRed(pixel(renderedPages[0], 20, 432)) && isRed(pixel(renderedPages[0], 556, 432)), "página 1 do PDF: a fotografia preenche toda a largura de 10×15 cm")
        check(isGreen(pixel(renderedPages[1], 288, 432)), "página 2 do PDF: foto verde individual, obtido \(describe(pixel(renderedPages[1], 288, 432)))")
        check(renderedPages[2].width == 864 && renderedPages[2].height == 576, "render da página 3: 864×576 px")
        check(isBlue(pixel(renderedPages[2], 432, 288)) && isWhite(pixel(renderedPages[2], 432, 30)), "página 3 do PDF: foto azul horizontal individual, obtido \(describe(pixel(renderedPages[2], 432, 288)))")
        check(isOrange(pixel(renderedPages[3], 432, 288)), "página 4 do PDF: foto laranja individual, obtido \(describe(pixel(renderedPages[3], 432, 288)))")
        // Page 5: EXIF-rotated photo (purple) alone on its 4×6″ page.
        let exifCenter = pixel(renderedPages[4], 288, 432)
        check(exifCenter.b > 120 && exifCenter.r > 80 && exifCenter.g < 90, "página 5 do PDF: foto EXIF (roxa) individual, obtido \(describe(exifCenter))")
        check(isWhite(pixel(renderedPages[4], 288, 30)), "página 5 do PDF: topo da foto EXIF com a banda branca, obtido \(describe(pixel(renderedPages[4], 288, 30)))")
        check(isRed(pixel(renderedPages[5], 288, 432)), "página 6 do PDF: segunda foto vermelha individual")
        // Page 7: full 15×20 cm portrait photo (red) on an 864×1152 px page.
        check(isRed(pixel(renderedPages[6], 432, 576)) && isWhite(pixel(renderedPages[6], 432, 30)), "página 7 do PDF: folha inteira 15×20 vertical")
        check(isRed(pixel(renderedPages[6], 20, 576)) && isRed(pixel(renderedPages[6], 850, 576)), "página 7 do PDF: foto preenche toda a largura")
        // Page 8: full 20×15 cm landscape photo (blue) on a 1152×864 px page.
        check(isBlue(pixel(renderedPages[7], 576, 432)) && isWhite(pixel(renderedPages[7], 576, 30)), "página 8 do PDF: folha inteira 20×15 horizontal")
        check(isBlue(pixel(renderedPages[7], 10, 432)) && isBlue(pixel(renderedPages[7], 1140, 432)), "página 8 do PDF: foto preenche toda a largura")

        // Full-resolution export (used by the app).
        let pdfFullURL = outputDir.appendingPathComponent("fotografias_10x15_600dpi.pdf")
        let fullResPages = PrintPageBuilder.pages(from: [sheetSide, sheetStack, fullPortraitSheet, fullLandscapeSheet])
        check(fullResPages.count == 6, "exportação final: 6 páginas (4 fotos 10×15 cm + 2 fotos 15×20 cm)")
        try PDFExporter.export(pages: fullResPages, to: pdfFullURL) { photo in
            PhotoLoader.fullImage(for: photo, maxPixel: PaperMetrics.maxSourcePixel)
        }
        let fullDoc = CGPDFDocument(pdfFullURL as CFURL)!
        check(fullDoc.numberOfPages == 6, "PDF final com 6 páginas (obtido \(fullDoc.numberOfPages))")
        let fullRendered = (1...6).map { renderPDFPage(fullDoc, $0, scale: 1) }
        for (i, img) in fullRendered.enumerated() { savePNG(img, "pdf_final_pagina\(i + 1).png") }
        check(fullRendered[0].width == 288 && fullRendered[0].height == 432, "render do PDF final página 1: 288×432 pt (4×6″)")
        check(isRed(pixel(fullRendered[0], 70, 215)) && isGreen(pixel(fullRendered[1], 70, 215)), "render do PDF final páginas 1–2: vermelho e verde individuais")
        check(fullRendered[2].width == 432 && fullRendered[2].height == 288, "render do PDF final página 3: 432×288 pt (6×4″)")
        check(isBlue(pixel(fullRendered[2], 110, 200)) && isOrange(pixel(fullRendered[3], 110, 200)), "render do PDF final páginas 3–4: azul e laranja individuais")
        check(fullRendered[4].width == 432 && fullRendered[4].height == 576 && isRed(pixel(fullRendered[4], 210, 440)), "render do PDF final página 5: 15×20 cm vertical vermelha")
        check(fullRendered[5].width == 576 && fullRendered[5].height == 432 && isBlue(pixel(fullRendered[5], 280, 420)), "render do PDF final página 6: 15×20 cm horizontal azul")
        let pdfAttrs = try? FileManager.default.attributesOfItem(atPath: pdfFullURL.path)
        let pdfSize = (pdfAttrs?[.size] as? Int) ?? 0
        print("   PDF 600 dpi com 6 páginas: \(pdfSize / 1024) KB")

        // 8. Presets de impressão -----------------------------------------------------------
        section("8. Configuração de impressão (NSPrintInfo) e tipos de trabalho")
        let sideJobPages = PrintPageBuilder.pages(from: side)
        let stackedJobPages = PrintPageBuilder.pages(from: stacked)
        let fullJobPages = PrintPageBuilder.pages(from: fullMixed)

        check(PrintController.jobKind(for: sideJobPages) == .photos10x15, "trabalho lado a lado → fotos individuais 10×15 cm (páginas 4×6″)")
        check(PrintController.jobKind(for: stackedJobPages) == .photos10x15, "trabalho empilhado → fotos individuais 10×15 cm (páginas 6×4″)")
        check(PrintController.jobKind(for: fullJobPages) == .photos15x20, "trabalho 15×20 → folhas 15×20 cm (páginas 6×8″/8×6″)")

        let presets: [(PrintJobKind, PageOrientation, CGSize)] = [
            (.photos10x15, .portrait, CGSize(width: 288, height: 432)),
            (.photos10x15, .landscape, CGSize(width: 432, height: 288)),
            (.photos15x20, .portrait, CGSize(width: 432, height: 576)),
            (.photos15x20, .landscape, CGSize(width: 576, height: 432))
        ]
        for (kind, orientation, expected) in presets {
            let info = PrintController.makePrintInfo(kind: kind, orientation: orientation)
            check(sizesMatch(info.paperSize, expected), "\(kind) \(orientation): paperSize \(expected) (obtido \(info.paperSize))")
            check(info.orientation == (orientation == .landscape ? .landscape : .portrait), "\(kind) \(orientation): orientação NSPrintInfo")
            check(info.topMargin == 0 && info.bottomMargin == 0 && info.leftMargin == 0 && info.rightMargin == 0, "\(kind) \(orientation): margens a zero")
            check(info.horizontalPagination == .clip && info.verticalPagination == .clip, "\(kind) \(orientation): paginação clip (100 %, sem escala, sem margens)")
            check(!info.isHorizontallyCentered && !info.isVerticallyCentered, "\(kind) \(orientation): sem centragem")
            check(info.scalingFactor == 1.0, "\(kind) \(orientation): escala 100 %")
            check(info.jobDisposition == .spool, "\(kind) \(orientation): destino impressora")
        }

        check(PrintController.jobOrientation(for: sideJobPages) == .portrait, "fotos lado a lado (4×6″ verticais) → job portrait")
        check(PrintController.jobOrientation(for: stackedJobPages) == .landscape, "fotos empilhadas (6×4″ horizontais) → job landscape")
        check(PrintController.jobOrientation(for: PrintPageBuilder.pages(from: side + stacked)) == .portrait, "job misto com mais páginas verticais → portrait")
        check(PrintController.jobOrientation(for: PrintPageBuilder.pages(from: stacked + [sheetSide])) == .landscape, "job misto com mais páginas horizontais → landscape")
        check(PrintController.jobOrientation(for: PrintPageBuilder.pages(from: autoFour)) == .landscape, "job automático (2 verticais + 2 horizontais, empate) → landscape")
        check(PrintController.jobOrientation(for: fullJobPages) == .portrait, "job 15×20 com maioria vertical → portrait")
        check(PrintController.jobOrientation(for: PrintPageBuilder.pages(from: [fullPortraitSheet, fullLandscapeSheet])) == .landscape, "job 15×20 misto (empate) → landscape")
        check(PrintController.jobOrientation(for: fullPages.filter { $0.layout == .fullLandscape }) == .landscape, "job 15×20 só horizontal → landscape")

        // Citizen CY-02: formatos múltiplos do driver (2 fotos 10×15 cm por folha 15×20 cm, com corte por fotografia).
        check(PrintController.isCitizenCYPrinterName("Citizen CY"), "deteta a impressora Citizen CY")
        check(PrintController.isCitizenCYPrinterName("CITIZEN_CY_02"), "deteta a fila CITIZEN_CY_02")
        check(PrintController.isCitizenCYPrinterName("CY-02"), "deteta a fila CY-02")
        check(!PrintController.isCitizenCYPrinterName("EPSON WF-7830 Series"), "Epson não é confundido com Citizen CY")
        check(!PrintController.isCitizenCYPrinterName("Mercury Printer"), "nome com 'cy' no meio não é confundido")
        check(PrintController.citizenFormat(kind: .photos10x15, orientation: .portrait) == .pairPortrait, "fotos verticais → formato PR (4x6)x2")
        check(PrintController.citizenFormat(kind: .photos10x15, orientation: .landscape) == .pairLandscape, "fotos horizontais → formato (6x4)x2")
        check(PrintController.citizenFormat(kind: .photos15x20, orientation: .portrait) == .fullSheet, "fotos 15×20 → formato (6x8)")
        check(PrintController.citizenFormat(kind: .photos15x20, orientation: .landscape) == .fullSheet, "fotos 20×15 → formato (6x8)")
        check(CitizenCYFormat.pairPortrait.paperPPDName == "102x153mmx2" && CitizenCYFormat.pairPortrait.paperDisplayName == "PR (4x6)x2", "papel PPD PR (4x6)x2 = 102x153mmx2")
        check(CitizenCYFormat.pairLandscape.paperPPDName == "153x102mmx2" && CitizenCYFormat.pairLandscape.paperDisplayName == "(6x4)x2", "papel PPD (6x4)x2 = 153x102mmx2")
        check(CitizenCYFormat.fullSheet.paperPPDName == "153x204mm" && CitizenCYFormat.fullSheet.paperDisplayName == "(6x8)", "papel PPD (6x8) = 153x204mm")
        check(PrintController.citizenPaperDisplayName(kind: .photos10x15, orientation: .portrait) == "PR (4x6)x2", "nome do papel no diálogo (fotos verticais)")
        check(PrintController.citizenPaperDisplayName(kind: .photos10x15, orientation: .landscape) == "(6x4)x2", "nome do papel no diálogo (fotos horizontais)")
        check(PrintController.citizenPaperDisplayName(kind: .photos15x20, orientation: .landscape) == "(6x8)", "nome do papel no diálogo (15×20)")
        let epsonInfo = PrintController.makePrintInfo(kind: .photos10x15, orientation: .portrait)
        if !PrintController.isCitizenCYPrinterName(epsonInfo.printer.name) {
            check(PrintController.activeCitizenFormat(kind: .photos10x15, orientation: .portrait, info: epsonInfo) == nil, "noutra impressora não usa formato Citizen")
        }
        check(PrintController.citizenFormat(kind: PrintController.jobKind(for: sideJobPages), orientation: PrintController.jobOrientation(for: sideJobPages)) == .pairPortrait, "trabalho lado a lado → PR (4x6)x2")
        check(PrintController.citizenFormat(kind: PrintController.jobKind(for: stackedJobPages), orientation: PrintController.jobOrientation(for: stackedJobPages)) == .pairLandscape, "trabalho empilhado → (6x4)x2")
        check(PrintController.citizenFormat(kind: PrintController.jobKind(for: fullJobPages), orientation: PrintController.jobOrientation(for: fullJobPages)) == .fullSheet, "trabalho 15×20 → (6x8)")

        // As opções escolhidas no diálogo ficam guardadas e são reaplicadas na impressão seguinte.
        PrintController.forgetSavedPrintInfo()
        let savedLandscape = PrintController.makePrintInfo(kind: .photos15x20, orientation: .landscape)
        savedLandscape.topMargin = 0
        savedLandscape.bottomMargin = 0
        PrintController.savePrintInfo(savedLandscape)
        let restoredPortrait = PrintController.makePrintInfo(kind: .photos15x20, orientation: .portrait)
        check(sizesMatch(restoredPortrait.paperSize, CGSize(width: 432, height: 576)), "preferências guardadas: papel 6×8″ vertical após restaurar (obtido \(restoredPortrait.paperSize))")
        check(restoredPortrait.orientation == .portrait, "preferências guardadas: orientação vertical")
        check(restoredPortrait.leftMargin == 0 && restoredPortrait.topMargin == 0, "preferências guardadas: margens continuam a zero")
        check(restoredPortrait.horizontalPagination == .clip && restoredPortrait.verticalPagination == .clip, "preferências guardadas: paginação clip (sem margens)")
        check(!restoredPortrait.isHorizontallyCentered && !restoredPortrait.isVerticallyCentered, "preferências guardadas: sem centragem")
        check(restoredPortrait.scalingFactor == 1.0, "preferências guardadas: escala 100 %")
        let restoredPhoto = PrintController.makePrintInfo(kind: .photos10x15, orientation: .portrait)
        check(sizesMatch(restoredPhoto.paperSize, CGSize(width: 288, height: 432)), "preferências guardadas: páginas 4×6″ depois de um trabalho 15×20 (obtido \(restoredPhoto.paperSize))")
        PrintController.forgetSavedPrintInfo()

        // 9. Pastas e ficheiros inválidos (não deve rebentar) ---------------------------------
        section("9. Robustez do carregador")
        let bogusURL = outputDir.appendingPathComponent("nao_e_imagem.jpg")
        try "isto não é uma imagem".write(to: bogusURL, atomically: true, encoding: .utf8)
        check(PhotoLoader.makePhoto(url: bogusURL) == nil, "ficheiro inválido devolve nil")
        check(PhotoLoader.makePhoto(url: outputDir.appendingPathComponent("inexistente.png")) == nil, "ficheiro inexistente devolve nil")
        check(PhotoLoader.isSupported(URL(fileURLWithPath: "/a/b/FOTO.HEIC")), "extensão em maiúsculas suportada")
        check(!PhotoLoader.isSupported(URL(fileURLWithPath: "/a/b/documento.pdf")), "PDF não é suportado")
        check(PhotoLoader.downsample(image: pRed.preview, maxPixel: 100)!.width == 67, "downsample proporcional (67 px de largura)")

        // 10. Números e ficheiros (modo Evento) ------------------------------------------------
        section("10. Números e ficheiros (fotografias por número)")
        check(PhotoNumbering.parseNumbers("101\n102\n 103 \n\n101") == [101, 102, 103, 101], "números: trim, ignora linhas vazias e preserva repetidos (cópias) pela ordem escrita")
        check(PhotoNumbering.parseNumbers("5\r\n4\r\n5\r\n6") == [5, 4, 5, 6], "números: aceita CRLF, preserva repetidos e a ordem")
        check(PhotoNumbering.parseNumbers("101\n101\n101\n102") == [101, 101, 101, 102], "números: 101 três vezes → 3 cópias da foto 101 + 1 da 102")
        check(PhotoNumbering.parseNumbers("0105") == [], "números: rejeita zeros à esquerda no texto")
        check(PhotoNumbering.parseNumbers("0105\n105") == [105], "números: 0105 é ignorado mas 105 é válido")
        check(PhotoNumbering.parseNumbers("101 102\nIMG_101\n109.jpg\n-5\n0\n+7\nabc\n999999999999999999999999") == [], "números: ignora texto, negativos, zero, prefixos e overflow")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/101.jpg")) == 101, "ficheiro 101.jpg corresponde a 101")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/101.JPG")) == 101, "extensão em maiúsculas corresponde")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/0101.jpg")) == nil, "0101.jpg NÃO corresponde a 101 (sem zeros à esquerda)")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/IMG_101.jpg")) == nil, "IMG_101.jpg não corresponde (sem prefixos)")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/101.pdf")) == nil, "extensão não suportada é ignorada")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/0.jpg")) == nil, "0.jpg não é um número positivo válido")
        check(PhotoNumbering.canonicalNumber(for: URL(fileURLWithPath: "/tmp/101.gif")) == 101, "formatos suportados pelo FotoPrint (gif) são aceites")

        let candidates: [URL] = [
            URL(fileURLWithPath: "/fotos/101.jpeg"),
            URL(fileURLWithPath: "/fotos/101.JPG"),
            URL(fileURLWithPath: "/fotos/102.png"),
            URL(fileURLWithPath: "/fotos/0103.jpg"),
            URL(fileURLWithPath: "/fotos/105.webp"),
            URL(fileURLWithPath: "/fotos/00106.jpg")
        ]
        let resolved = PhotoNumbering.resolve(numbers: [101, 102, 103, 104, 105, 106, 107], availableFiles: candidates)
        check(resolved[101]?.lastPathComponent == "101.JPG", "resolução: prefere .jpg a .jpeg para o mesmo número")
        check(resolved[102]?.lastPathComponent == "102.png", "resolução: encontra 102.png")
        check(resolved[103] == nil, "resolução: 0103.jpg não conta como 103")
        check(resolved[104] == nil, "resolução: número inexistente fica em falta")
        check(resolved[105]?.lastPathComponent == "105.webp", "resolução: encontra WebP suportado")
        check(resolved[106] == nil, "resolução: 00106.jpg não conta como 106")
        check(resolved[107] == nil, "resolução: número inexistente fica em falta")

        let numbersFolder = outputDir.appendingPathComponent("pastas-numeros", isDirectory: true)
        let numbersSub = numbersFolder.appendingPathComponent("sub", isDirectory: true)
        try FileManager.default.createDirectory(at: numbersSub, withIntermediateDirectories: true)
        for name in ["201.jpg", "202.PNG", "0203.jpg", "sub/204.jpg", "301.jpeg", "301.jpg", "305.heic"] {
            try Data("x".utf8).write(to: numbersFolder.appendingPathComponent(name))
        }
        let folderResolved = PhotoNumbering.resolve(numbers: [201, 202, 203, 204, 301, 305], inFolder: numbersFolder)
        check(folderResolved[201]?.lastPathComponent == "201.jpg", "pasta: resolve 201.jpg")
        check(folderResolved[202]?.lastPathComponent == "202.PNG", "pasta: resolve 202.PNG")
        check(folderResolved[203] == nil, "pasta: ignora 0203.jpg")
        check(folderResolved[204] == nil, "pasta: ignora ficheiros em subpastas")
        check(folderResolved[301]?.lastPathComponent == "301.jpg", "pasta: prefere .jpg a .jpeg")
        check(folderResolved[305]?.lastPathComponent == "305.heic", "pasta: resolve HEIC")

        // 10b. Renomear fotografias para números (ordem natural, sem zeros à esquerda) -----------
        section("10b. Renomear fotografias para números")
        let renameDir = outputDir.appendingPathComponent("renomear-fotos", isDirectory: true)
        let renameSub = renameDir.appendingPathComponent("sub", isDirectory: true)
        try FileManager.default.createDirectory(at: renameSub, withIntermediateDirectories: true)
        try Data("A".utf8).write(to: renameDir.appendingPathComponent("foto 1.png"))
        try Data("B".utf8).write(to: renameDir.appendingPathComponent("foto 2.jpg"))
        try Data("C".utf8).write(to: renameDir.appendingPathComponent("foto 10.JPG"))
        try Data("X".utf8).write(to: renameDir.appendingPathComponent("nota.txt"))
        try Data("Y".utf8).write(to: renameSub.appendingPathComponent("foto 3.jpg"))

        let toRename = PhotoRenamer.imageFiles(in: renameDir)
        check(toRename.map(\.lastPathComponent) == ["foto 1.png", "foto 2.jpg", "foto 10.JPG"], "renomear: ordena por nome natural (1, 2, 10) e ignora .txt e subpastas")
        let firstRename = try! PhotoRenamer.rename(files: toRename, start: 1)
        check(firstRename.renamedCount == 3 && firstRename.firstNumber == 1 && firstRename.lastNumber == 3, "renomear: resultado 3 ficheiros (1…3)")
        check(firstRename.files.map(\.lastPathComponent) == ["1.png", "2.jpg", "3.JPG"], "renomear: nomes 1.png, 2.jpg, 3.JPG sem zeros à esquerda (mantém extensão)")
        let afterRenameNames = (try? FileManager.default.contentsOfDirectory(atPath: renameDir.path)) ?? []
        check(!afterRenameNames.contains("foto 1.png") && !afterRenameNames.contains("foto 2.jpg") && !afterRenameNames.contains("foto 10.JPG"), "renomear: nomes originais substituídos")
        check(afterRenameNames.contains("nota.txt"), "renomear: ficheiros não suportados ficam intactos")
        check(FileManager.default.fileExists(atPath: renameSub.appendingPathComponent("foto 3.jpg").path), "renomear: fotografias em subpastas ficam intactas")
        check(!afterRenameNames.contains(where: { $0.hasPrefix(".citizenprint-rename-") }), "renomear: não ficam ficheiros temporários")
        check((try? String(contentsOf: renameDir.appendingPathComponent("1.png"), encoding: .utf8)) == "A", "renomear: 1.png corresponde à primeira foto (conteúdo A)")
        check((try? String(contentsOf: renameDir.appendingPathComponent("2.jpg"), encoding: .utf8)) == "B", "renomear: 2.jpg corresponde à segunda foto (conteúdo B)")
        check((try? String(contentsOf: renameDir.appendingPathComponent("3.JPG"), encoding: .utf8)) == "C", "renomear: 3.JPG corresponde à terceira foto (conteúdo C)")
        let renameNumbers = PhotoNumbering.resolve(numbers: [1, 2, 3], inFolder: renameDir)
        check(renameNumbers[1]?.lastPathComponent == "1.png" && renameNumbers[2]?.lastPathComponent == "2.jpg" && renameNumbers[3]?.lastPathComponent == "3.JPG", "renomear: os ficheiros renomeados são logo encontrados pelo modo Evento")
        let secondRename = try! PhotoRenamer.rename(files: firstRename.files, start: 101)
        check(secondRename.files.map(\.lastPathComponent) == ["101.png", "102.jpg", "103.JPG"], "renomear: segundo passo começa em 101 (101.png…103.JPG)")
        check(secondRename.lastNumber == 103, "renomear: último número 103")

        // Troca de números sem colisão (2.jpg e 3.jpg → 1.jpg e 2.jpg)
        let swapDir = outputDir.appendingPathComponent("renomear-troca", isDirectory: true)
        try FileManager.default.createDirectory(at: swapDir, withIntermediateDirectories: true)
        try Data("B".utf8).write(to: swapDir.appendingPathComponent("2.jpg"))
        try Data("C".utf8).write(to: swapDir.appendingPathComponent("3.jpg"))
        let swapped = try! PhotoRenamer.rename(files: PhotoRenamer.imageFiles(in: swapDir), start: 1)
        check(swapped.files.map(\.lastPathComponent) == ["1.jpg", "2.jpg"], "renomear: 2.jpg/3.jpg passam a 1.jpg/2.jpg")
        check((try? String(contentsOf: swapDir.appendingPathComponent("1.jpg"), encoding: .utf8)) == "B" && (try? String(contentsOf: swapDir.appendingPathComponent("2.jpg"), encoding: .utf8)) == "C", "renomear: conteúdos seguem a ordem original sem se sobrescreverem")
        check(!FileManager.default.fileExists(atPath: swapDir.appendingPathComponent("3.jpg").path), "renomear: 3.jpg antigo desapareceu")

        // Erros: início inválido, sem imagens, conflito com pasta existente, pastas diferentes
        do {
            _ = try PhotoRenamer.rename(files: toRename, start: 0)
            check(false, "renomear: início 0 devia falhar")
        } catch let error as PhotoRenameError {
            check(error == .invalidStart, "renomear: início 0 é recusado")
        } catch { check(false, "renomear: erro inesperado com início 0") }
        do {
            _ = try PhotoRenamer.rename(files: [], start: 1)
            check(false, "renomear: lista vazia devia falhar")
        } catch let error as PhotoRenameError {
            check(error == .noImages, "renomear: lista vazia é recusada")
        }
        let conflictDir = outputDir.appendingPathComponent("renomear-conflito", isDirectory: true)
        try FileManager.default.createDirectory(at: conflictDir.appendingPathComponent("1.jpg"), withIntermediateDirectories: true)
        try Data("Z".utf8).write(to: conflictDir.appendingPathComponent("foto.jpg"))
        let conflictFiles = PhotoRenamer.imageFiles(in: conflictDir)
        check(conflictFiles.map(\.lastPathComponent) == ["foto.jpg"], "renomear: pasta chamada 1.jpg não é tratada como fotografia")
        do {
            _ = try PhotoRenamer.rename(files: conflictFiles, start: 1)
            check(false, "renomear: conflito com pasta 1.jpg devia falhar")
        } catch let error as PhotoRenameError {
            check(error == .targetConflict("1.jpg"), "renomear: conflito com 1.jpg é detectado")
        } catch { check(false, "renomear: erro inesperado no conflito") }
        check(FileManager.default.fileExists(atPath: conflictDir.appendingPathComponent("foto.jpg").path) && (try? String(contentsOf: conflictDir.appendingPathComponent("foto.jpg"), encoding: .utf8)) == "Z", "renomear: em caso de conflito o original fica intacto")
        do {
            _ = try PhotoRenamer.rename(files: [conflictDir.appendingPathComponent("foto.jpg"), renameDir.appendingPathComponent("101.png")], start: 1)
            check(false, "renomear: pastas diferentes deviam falhar")
        } catch let error as PhotoRenameError {
            check(error == .differentFolders, "renomear: fotografias de pastas diferentes são recusadas")
        } catch { check(false, "renomear: erro inesperado com pastas diferentes") }

        check((try? String(contentsOf: renameDir.appendingPathComponent("101.png"), encoding: .utf8)) == "A" && PhotoNumbering.numberedFiles(inFolder: renameDir).map(\.number) == [101, 102, 103], "renomear: numberedFiles devolve as fotos numeradas por ordem (101…103)")

        // 10c. Folha demo 15×20 cm horizontal (9 miniaturas numeradas por folha) ----------------
        section("10c. Folha demo 15×20 cm horizontal (9 miniaturas numeradas por folha)")
        check(DemoSheetRenderer.itemsPerSheet == 9 && DemoSheetRenderer.columns == 3 && DemoSheetRenderer.rows == 3, "folha demo: 9 miniaturas por folha em 3 colunas × 3 linhas")
        check(DemoSheetRenderer.pageWidthPt == 576 && DemoSheetRenderer.pageHeightPt == 432, "folha demo: página 8×6″ (20×15 cm) horizontal 576×432 pt")
        check(DemoSheetRenderer.pageWidthPt > DemoSheetRenderer.pageHeightPt, "folha demo: página na horizontal")
        check(DemoSheetRenderer.sheetCount(for: 0) == 0 && DemoSheetRenderer.sheetCount(for: 1) == 1, "folha demo: contagem de folhas para 0 e 1 foto")
        check(DemoSheetRenderer.sheetCount(for: 9) == 1 && DemoSheetRenderer.sheetCount(for: 10) == 2 && DemoSheetRenderer.sheetCount(for: 18) == 2 && DemoSheetRenderer.sheetCount(for: 19) == 3, "folha demo: 9 por folha (9→1, 10→2, 18→2, 19→3)")
        let paginated = DemoSheetRenderer.paginate(Array(1...10))
        check(paginated.count == 2 && paginated[0] == Array(1...9) && paginated[1] == [10], "folha demo: paginação 9 + 1")
        check(DemoSheetRenderer.paginate([Int]()).isEmpty, "folha demo: sem fotos não gera páginas")

        let portrait = CGSize(width: 1200, height: 1800)
        let landscape = CGSize(width: 1800, height: 1200)
        let cell0 = DemoSheetRenderer.cellRect(forIndex: 0)
        let cell2 = DemoSheetRenderer.cellRect(forIndex: 2)
        let cell3 = DemoSheetRenderer.cellRect(forIndex: 3)
        let cell6 = DemoSheetRenderer.cellRect(forIndex: 6)
        let cell8 = DemoSheetRenderer.cellRect(forIndex: 8)
        check(cell0.width > 0 && cell0.height > 0 && cell8.maxX <= 576 - 20 + 0.01 && cell8.maxY <= 432 - 18 + 0.01, "folha demo: células dentro das margens")
        check(abs(cell0.minY - 20) < 0.01 && abs(cell0.minX - 20) < 0.01, "folha demo: sem cabeçalho — a grelha começa na margem superior (20 pt)")
        check(cell0.midX < cell2.midX && abs(cell0.midY - cell2.midY) < 0.01, "folha demo: 3 colunas na mesma linha")
        check(cell3.minY > cell0.minY && cell6.minY > cell3.minY && abs(cell8.midY - cell6.midY) < 0.01, "folha demo: 3 linhas (9 células no total)")
        check(cell0.maxX < cell2.minX && cell2.maxX >= 576 - 20 - 0.01 && cell2.maxX <= 576 - 20 + 0.01, "folha demo: grelha 3×3 preenche a largura")
        let area = DemoSheetRenderer.imageAreaRect(forIndex: 0)
        let fitPortrait = DemoSheetRenderer.fittedImageRect(imageSize: portrait, in: area)
        let fitLandscape = DemoSheetRenderer.fittedImageRect(imageSize: landscape, in: area)
        check(abs(fitPortrait.width / fitPortrait.height - 2.0 / 3.0) < 0.001, "folha demo: miniatura vertical mantém proporção 2:3")
        check(abs(fitLandscape.width / fitLandscape.height - 1.5) < 0.001, "folha demo: miniatura horizontal mantém proporção 3:2")
        check(fitPortrait.height <= area.height + 0.01 && fitLandscape.width <= area.width + 0.01, "folha demo: miniatura cabe na área da célula")

        let demoItems: [DemoSheetItem] = [
            DemoSheetItem(number: 1, image: pRed.preview),
            DemoSheetItem(number: 2, image: pGreen.preview),
            DemoSheetItem(number: 3, image: pBlue.preview),
            DemoSheetItem(number: 12, image: pOrange.preview),
            DemoSheetItem(number: 23, image: pRed.preview),
            DemoSheetItem(number: 34, image: pGreen.preview),
            DemoSheetItem(number: 45, image: pBlue.preview),
            DemoSheetItem(number: 56, image: pOrange.preview),
            DemoSheetItem(number: 67, image: pRed.preview)
        ]
        let demoImage = DemoSheetRenderer.render(items: demoItems, pageIndex: 0, pageCount: 1, dpi: 600)
        check(demoImage != nil, "folha demo: renderiza a página")
        if let demoImage = demoImage {
            check(demoImage.width == 4800 && demoImage.height == 3600, "folha demo: 600 dpi → 4800×3600 px horizontal (obtido \(demoImage.width)×\(demoImage.height))")
            let scale = PaperMetrics.printDPI / 72
            let corner = pixel(demoImage, 8, 8)
            check(isWhite(corner), "folha demo: fundo branco no canto")
            let expectedColors: [(r: Int, g: Int, b: Int)] = [red, green, blue, orange, red, green, blue, orange, red]
            var thumbnailChecks = 0
            for index in 0..<9 {
                let a = DemoSheetRenderer.imageAreaRect(forIndex: index)
                let p = pixel(demoImage, Int((a.midX * scale).rounded()), Int((a.midY * scale).rounded()))
                if isSpec(p, expectedColors[index], tolerance: 34) { thumbnailChecks += 1 } else { print("   miniatura \(index) cor inesperada: \(describe(p))") }
            }
            check(thumbnailChecks == 9, "folha demo: 9 miniaturas desenhadas nas 9 células (obtido \(thumbnailChecks)/9)")
            // Etiqueta azul com o número em cada célula (amostra na margem esquerda da pílula)
            var pillChecks = 0
            let brandBlue = (r: 11, g: 63, b: 192)
            for index in 0..<9 {
                let center = DemoSheetRenderer.labelCenter(forIndex: index)
                let p = pixel(demoImage, Int(((center.x - 16) * scale).rounded()), Int((center.y * scale).rounded()))
                if isSpec(p, brandBlue, tolerance: 34) { pillChecks += 1 } else { print("   etiqueta \(index) cor inesperada: \(describe(p))") }
            }
            check(pillChecks == 9, "folha demo: 9 etiquetas com o número da foto (obtido \(pillChecks)/9)")
        }
        let shortDemo = DemoSheetRenderer.render(
            items: Array(demoItems.prefix(3)), pageIndex: 0, pageCount: 2, dpi: 300
        )
        check(shortDemo != nil && shortDemo!.width == 2400 && shortDemo!.height == 1800, "folha demo: 300 dpi → 2400×1800 px horizontal")
        if let shortDemo = shortDemo {
            let scale: CGFloat = 300.0 / 72.0
            let thirdArea = DemoSheetRenderer.imageAreaRect(forIndex: 2)
            let p3 = pixel(shortDemo, Int((thirdArea.midX * scale).rounded()), Int((thirdArea.midY * scale).rounded()))
            check(isSpec(p3, blue, tolerance: 34), "folha demo: última miniatura da página parcial é desenhada")
            let emptyArea = DemoSheetRenderer.imageAreaRect(forIndex: 3)
            let p4 = pixel(shortDemo, Int((emptyArea.midX * scale).rounded()), Int((emptyArea.midY * scale).rounded()))
            check(isWhite(p4), "folha demo: células sem fotografia ficam em branco")
        }
        check(DemoSheetRenderer.render(items: demoItems, pageIndex: 1, pageCount: 1) == nil, "folha demo: página fora do intervalo devolve nil")
        let secondPage = DemoSheetRenderer.render(items: [DemoSheetItem(number: 9, image: pRed.preview)], pageIndex: 1, pageCount: 2, dpi: 300)
        check(secondPage != nil, "folha demo: segunda página com o resto das fotografias")

        // 10d. Migração dos dados antigos (CitizenPrint → FotoPrint) ---------------------------
        section("10d. Migração de dados CitizenPrint → FotoPrint")
        let legacyA = outputDir.appendingPathComponent("migrar-antigo-a", isDirectory: true)
        let newA = outputDir.appendingPathComponent("migrar-novo-a", isDirectory: true)
        try? FileManager.default.createDirectory(at: legacyA, withIntermediateDirectories: true)
        try? "LICENCA".write(to: legacyA.appendingPathComponent("licenca.txt"), atomically: true, encoding: .utf8)
        try? "EVENTOS".write(to: legacyA.appendingPathComponent("eventos.json"), atomically: true, encoding: .utf8)
        AppPaths.migrateLegacyData(from: legacyA, to: newA)
        check((try? String(contentsOf: newA.appendingPathComponent("licenca.txt"), encoding: .utf8)) == "LICENCA", "migração: licença antiga passa para a pasta FotoPrint")
        check((try? String(contentsOf: newA.appendingPathComponent("eventos.json"), encoding: .utf8)) == "EVENTOS", "migração: eventos antigos passam para a pasta FotoPrint")
        check(!FileManager.default.fileExists(atPath: legacyA.path), "migração: pasta antiga CitizenPrint é removida após migrar")

        let legacyB = outputDir.appendingPathComponent("migrar-antigo-b", isDirectory: true)
        let newB = outputDir.appendingPathComponent("migrar-novo-b", isDirectory: true)
        try? FileManager.default.createDirectory(at: legacyB, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: newB, withIntermediateDirectories: true)
        try? "NOVA".write(to: newB.appendingPathComponent("licenca.txt"), atomically: true, encoding: .utf8)
        try? "ANTIGA".write(to: legacyB.appendingPathComponent("licenca.txt"), atomically: true, encoding: .utf8)
        try? "EXTRA".write(to: legacyB.appendingPathComponent("extra.txt"), atomically: true, encoding: .utf8)
        AppPaths.migrateLegacyData(from: legacyB, to: newB)
        check((try? String(contentsOf: newB.appendingPathComponent("licenca.txt"), encoding: .utf8)) == "NOVA", "migração: licença existente na pasta nova não é substituída pela antiga")
        check((try? String(contentsOf: newB.appendingPathComponent("extra.txt"), encoding: .utf8)) == "EXTRA", "migração: ficheiros em falta são trazidos da pasta antiga")
        check(!FileManager.default.fileExists(atPath: legacyB.path), "migração: pasta antiga é limpa mesmo quando a nova já existia")
        let absentOld = outputDir.appendingPathComponent("migrar-inexistente", isDirectory: true)
        let absentNew = outputDir.appendingPathComponent("migrar-destino-inexistente", isDirectory: true)
        AppPaths.migrateLegacyData(from: absentOld, to: absentNew)
        check(!FileManager.default.fileExists(atPath: absentNew.path), "migração: sem pasta antiga não cria nada")

        // 11. Eventos: arquivo, totais e exportação ---------------------------------------------
        section("11. Eventos: contagem de fotografias e exportação")
        let eventsURL = outputDir.appendingPathComponent("eventos-teste.json")
        let eventStore = EventStore(fileURL: eventsURL)
        check(eventStore.load().events.isEmpty, "eventos: arquivo inexistente começa vazio")
        var archive = EventArchive()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        do {
            _ = try archive.startEvent(name: "   ", at: t0)
            check(false, "eventos: nome vazio devia falhar")
        } catch let error as EventArchiveError {
            check(error == .emptyName, "eventos: nome vazio devolve emptyName")
        } catch { check(false, "eventos: erro inesperado com nome vazio") }
        let started = try! archive.startEvent(name: "Festa de Natal", at: t0)
        check(archive.activeEvent?.id == started.id, "eventos: iniciar evento fica activo")
        check(started.startedAt == t0 && started.endedAt == nil, "eventos: guarda o início e ainda não tem fim")
        check(archive.finishedEvents.isEmpty, "eventos: nenhum evento terminado ainda")
        do {
            _ = try archive.startEvent(name: "Outro", at: t0)
            check(false, "eventos: não devia permitir dois eventos activos")
        } catch let error as EventArchiveError {
            check(error == .alreadyActive, "eventos: segundo evento activo é recusado")
        } catch { check(false, "eventos: erro inesperado ao abrir segundo evento") }

        let print1 = try! archive.appendPrint(numbers: [101, 102], at: t0.addingTimeInterval(10))
        let print2 = try! archive.appendPrint(numbers: [103], at: t0.addingTimeInterval(20))
        check(archive.activeEvent?.totalPhotos == 3, "eventos: total soma as fotografias das duas impressões")
        check(archive.activeEvent?.totalPrintSessions == 2, "eventos: conta duas sessões de impressão")
        check(print1.id != print2.id && print1.total == 2 && print2.total == 1, "eventos: cada registo tem id e total próprios")
        let duplicateRecord = try! archive.appendPrint(numbers: [101, 101, 102], at: t0.addingTimeInterval(25))
        check(duplicateRecord.total == 3 && duplicateRecord.numbers == [101, 101, 102], "eventos: cópias repetidas contam como fotografias adicionais (101,101,102 → total 3)")
        check(archive.activeEvent?.totalPhotos == 6, "eventos: total soma cópias repetidas (2+1+3 = 6)")
        check(archive.deletePrint(id: duplicateRecord.id) == true, "eventos: apaga registo com cópias repetidas")
        check(archive.activeEvent?.totalPhotos == 3, "eventos: total volta a 3 depois de apagar as cópias")
        let simRecord = try! archive.appendPrint(numbers: [103, 103], at: t0.addingTimeInterval(27), simulated: true)
        check(simRecord.isSimulated && simRecord.simulated == true && simRecord.total == 2, "eventos: impressão simulada fica marcada e conta 2 fotos")
        check(archive.activeEvent?.totalPhotos == 5, "eventos: total inclui a impressão simulada (3+2 = 5)")
        check(archive.deletePrint(id: simRecord.id) == true && archive.activeEvent?.totalPhotos == 3, "eventos: apagar impressão simulada repõe o total")
        check(archive.deletePrint(id: UUID()) == false, "eventos: apagar registo inexistente devolve false")
        check(archive.deletePrint(id: print1.id) == true, "eventos: apaga registo existente")
        check(archive.activeEvent?.totalPhotos == 1, "eventos: total actualiza depois de apagar registo")
        check(archive.clearActivePrints() == true, "eventos: limpar registos devolve true")
        check(archive.activeEvent?.totalPhotos == 0 && archive.activeEvent?.prints.isEmpty == true, "eventos: limpar registos deixa total a zero")
        check(archive.clearActivePrints() == false, "eventos: limpar sem registos devolve false")
        _ = try! archive.appendPrint(numbers: [201, 202, 203], at: t0.addingTimeInterval(30))
        let endedDate = t0.addingTimeInterval(3600)
        let finished = try! archive.finishActiveEvent(at: endedDate)
        check(finished.endedAt == endedDate, "eventos: terminar regista a hora de fim")
        check(archive.activeEvent == nil, "eventos: terminar deixa de haver evento activo")
        check(archive.finishedEvents.count == 1 && archive.finishedEvents.first?.totalPhotos == 3, "eventos: evento terminado fica arquivado com total 3")
        do {
            _ = try archive.finishActiveEvent(at: endedDate)
            check(false, "eventos: terminar sem evento activo devia falhar")
        } catch let error as EventArchiveError {
            check(error == .noActiveEvent, "eventos: terminar sem evento activo devolve noActiveEvent")
        } catch { check(false, "eventos: erro inesperado ao terminar sem evento activo") }
        do {
            _ = try archive.appendPrint(numbers: [999], at: endedDate)
            check(false, "eventos: imprimir sem evento activo devia falhar")
        } catch let error as EventArchiveError {
            check(error == .noActiveEvent, "eventos: registar impressão sem evento activo devolve noActiveEvent")
        } catch { check(false, "eventos: erro inesperado ao imprimir sem evento activo") }

        try! eventStore.save(archive)
        let loadedArchive = eventStore.load()
        check(loadedArchive == archive, "eventos: gravar e ler o arquivo preserva tudo (datas, ids, números)")
        check(loadedArchive.finishedEvents.first?.startedAt == t0, "eventos: data de início preservada em ISO8601")
        try! Data("isto não é json".utf8).write(to: eventsURL)
        check(eventStore.load().events.isEmpty, "eventos: ficheiro corrompido não rebenta (volta vazio)")

        // Exportação CSV / JSON
        let exportEvent = EventRecord(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
            name: "Festa \"X\", 2026",
            startedAt: t0,
            endedAt: endedDate,
            prints: [
                EventPrintRecord(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!, date: t0.addingTimeInterval(60), numbers: [101, 102]),
                EventPrintRecord(id: UUID(uuidString: "BBBBBBBB-CCCC-DDDD-EEEE-FFFFFFFFFFFF")!, date: t0.addingTimeInterval(120), numbers: [103])
            ]
        )
        let csv = EventExporter.csv(for: exportEvent)
        let csvLines = csv.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        check(csvLines.count == 3 && csvLines.last == "", "CSV: cabeçalho, uma linha de totais e newline final")
        check(csvLines[0] == "evento_id,evento,inicio,fim,total_fotos,total_impressoes", "CSV: cabeçalho dos totais")
        check(csvLines[1].hasPrefix("11111111-2222-3333-4444-555555555555,\"Festa \"\"X\"\", 2026\",2027-"), "CSV: aspas e vírgulas no nome do evento são escapadas")
        check(csvLines[1].hasSuffix(",3,2"), "CSV: termina com total de fotos (3) e sessões (2)")
        check(csvLines[1].contains("2027-01-15T08:00:00Z"), "CSV: data de início em ISO8601 (\(csvLines[1]))")
        check(csvLines[1].contains("2027-01-15T09:00:00Z"), "CSV: data de fim em ISO8601")

        let duplicateEvent = EventRecord(
            name: "Cópias",
            startedAt: t0,
            endedAt: endedDate,
            prints: [EventPrintRecord(date: t0.addingTimeInterval(60), numbers: [101, 101, 102])]
        )
        check(duplicateEvent.totalPhotos == 3, "exportação: total do evento com cópias repetidas é 3")
        check(EventExporter.jsonDocument(for: duplicateEvent).impressoes[0].numeros == [101, 101, 102], "exportação JSON: preserva as cópias repetidas nos números")
        check(EventExporter.csv(for: duplicateEvent).hasSuffix(",3,1\n"), "exportação CSV: total_fotos 3 e total_impressoes 1 com cópias repetidas")
        let simulatedEvent = EventRecord(
            name: "Teste simulado",
            startedAt: t0,
            endedAt: endedDate,
            prints: [
                EventPrintRecord(date: t0.addingTimeInterval(60), numbers: [101, 102], simulated: false),
                EventPrintRecord(date: t0.addingTimeInterval(120), numbers: [103, 103], simulated: true)
            ]
        )
        check(simulatedEvent.totalPhotos == 4 && simulatedEvent.prints[1].isSimulated && !simulatedEvent.prints[0].isSimulated, "exportação: evento com impressão simulada conta as 4 fotos e distingue os registos")
        let simDoc = EventExporter.jsonDocument(for: simulatedEvent)
        check(simDoc.impressoes[0].simulada == nil && simDoc.impressoes[1].simulada == true, "exportação JSON: marca apenas a impressão simulada com simulada:true")
        let simJSONText = String(data: try! EventExporter.jsonData(for: simulatedEvent), encoding: .utf8) ?? ""
        check(simJSONText.contains("\"simulada\" : true") && simJSONText.contains("\"total_fotos\" : 4"), "exportação JSON: inclui simulada:true e o total com as fotos simuladas")
        check(EventExporter.csv(for: simulatedEvent).hasSuffix(",4,2\n"), "exportação CSV: totais incluem as fotos simuladas (4 fotos, 2 sessões)")
        let oldArchiveJSON = """
        {"events":[{"id":"11111111-2222-3333-4444-555555555555","name":"Antigo","startedAt":"2027-01-15T08:00:00Z","endedAt":null,"prints":[{"id":"AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE","date":"2027-01-15T08:01:00Z","numbers":[101,102]}]}]}
        """
        let oldDecoded = try! EventStore.decodeArchive(Data(oldArchiveJSON.utf8))
        check(oldDecoded.events.first?.prints.first?.isSimulated == false && oldDecoded.events.first?.prints.first?.simulated == nil, "eventos: ficheiros antigos sem campo simulated continuam a ser lidos (impressão real)")

        let exportDoc = EventExporter.jsonDocument(for: exportEvent)
        check(exportDoc.schema == "citizenprint.evento.v1", "JSON: schema citizenprint.evento.v1")
        check(exportDoc.id == "11111111-2222-3333-4444-555555555555", "JSON: id do evento")
        check(exportDoc.nome == "Festa \"X\", 2026" && exportDoc.total_fotos == 3 && exportDoc.total_impressoes == 2, "JSON: nome e totais")
        check(exportDoc.impressoes.count == 2 && exportDoc.impressoes[0].numeros == [101, 102] && exportDoc.impressoes[1].numeros == [103], "JSON: detalhe das impressões")
        check(exportDoc.fim != nil && exportDoc.impressoes[0].data == "2027-01-15T08:01:00Z", "JSON: datas em ISO8601 UTC")
        let jsonData = try! EventExporter.jsonData(for: exportEvent)
        let jsonObject = try! JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        check(jsonObject?["total_fotos"] as? Int == 3 && jsonObject?["impressoes"] != nil, "JSON: dados gravados contêm totais e impressões")
        check((try? EventExporter.data(for: exportEvent, format: .csv)) == Data(csv.utf8), "exportação: formato CSV devolve o texto certo")
        check((try? EventExporter.data(for: exportEvent, format: .json)) == jsonData, "exportação: formato JSON devolve os dados certos")
        let unquoted = EventRecord(name: "Batizado", startedAt: t0, endedAt: endedDate, prints: [])
        check(EventExporter.csv(for: unquoted).contains(",Batizado,,") == false, "CSV: nome sem vírgulas não é citado (inicio preenchido)")
        check(EventExporter.csv(for: unquoted).contains(",Batizado,2027-"), "CSV: nome simples aparece sem aspas")
        let slugName = EventExporter.suggestedFileName(for: EventRecord(name: "Batizado João / 2026", startedAt: t0), format: .csv)
        check(slugName.hasPrefix("evento-batizado-joao-2026-") && slugName.hasSuffix(".csv"), "nome do ficheiro CSV é limpo (\(slugName))")
        let jsonName = EventExporter.suggestedFileName(for: EventRecord(name: "Festa", startedAt: t0), format: .json)
        check(jsonName.hasSuffix(".json"), "nome do ficheiro JSON termina em .json")

        // 12. Licenças e modo limitado ----------------------------------------------------------
        section("12. Licenças Ed25519, bloqueio ao Mac e modo limitado")
        let licenseKey = Curve25519.Signing.PrivateKey()
        let otherKey = Curve25519.Signing.PrivateKey()
        let public64 = licenseKey.publicKey.rawRepresentation.base64EncodedString()
        let payload = LicensePayload(
            v: 1,
            serial: "CP-2026-0001",
            holder: "Cliente Teste",
            hardware: "C02SERIAL01",
            issuedAt: Date(timeIntervalSince1970: 1_800_000_000),
            expiresAt: Date(timeIntervalSince1970: 1_800_000_000 + 86400)
        )
        let token = try! LicenseToken.encode(payload: payload, privateKey: licenseKey)
        check(token.hasPrefix("CP1.") && token.components(separatedBy: ".").count == 3, "licença: formato CP1.<payload>.<assinatura>")
        check(!token.contains("+") && !token.contains("/") && !token.contains("="), "licença: base64url sem +, / nem =")
        let verified = try! LicenseToken.verify(token, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
        check(verified == payload, "licença: valida assinatura e devolve o conteúdo")
        let verifiedLower = try! LicenseToken.verify(token, hardwareSerial: " c02serial01 ", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
        check(verifiedLower.serial == "CP-2026-0001", "licença: número de série do Mac comparado sem espaços nem maiúsculas")
        do {
            _ = try LicenseToken.verify(token, hardwareSerial: "C02SERIAL01", publicKeyBase64: otherKey.publicKey.rawRepresentation.base64EncodedString(), now: Date(timeIntervalSince1970: 1_800_000_500))
            check(false, "licença: chave pública errada devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .invalidSignature, "licença: assinatura com outra chave é rejeitada")
        } catch { check(false, "licença: erro inesperado com chave errada") }
        do {
            _ = try LicenseToken.verify(token, hardwareSerial: "OUTROMAC", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
            check(false, "licença: licença de outro Mac devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .otherMachine(licensed: "C02SERIAL01", current: "OUTROMAC"), "licença: bloqueada ao número de série do Mac")
        } catch { check(false, "licença: erro inesperado com outro Mac") }
        do {
            _ = try LicenseToken.verify(token, hardwareSerial: "   ", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
            check(false, "licença: sem número de série do Mac devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .missingMachineSerial, "licença: exige número de série do Mac")
        } catch { check(false, "licença: erro inesperado sem número de série") }
        do {
            _ = try LicenseToken.verify(token, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_000 + 86400 + 1))
            check(false, "licença: expirada devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .expired(Date(timeIntervalSince1970: 1_800_000_000 + 86400)), "licença: expirada é recusada")
        } catch { check(false, "licença: erro inesperado com licença expirada") }
        let expiredIgnored = try! LicenseToken.verify(token, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_000 + 86400 + 1), checkExpiry: false)
        check(expiredIgnored.serial == "CP-2026-0001", "licença: checkExpiry:false permite inspeccionar licença expirada")
        let futurePayload = LicensePayload(serial: "CP-FUTURE", holder: "Cliente", hardware: "C02SERIAL01", issuedAt: Date(), expiresAt: Date(timeIntervalSince1970: 2_000_000_000))
        let futureToken = try! LicenseToken.encode(payload: futurePayload, privateKey: licenseKey)
        check((try? LicenseToken.verify(futureToken, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_900_000_000)))?.serial == "CP-FUTURE", "licença: válida até à data de expiração")
        let permanentPayload = LicensePayload(serial: "CP-PERM", holder: "Cliente", hardware: "C02SERIAL01", issuedAt: Date(), expiresAt: nil)
        let permanentToken = try! LicenseToken.encode(payload: permanentPayload, privateKey: licenseKey)
        check((try? LicenseToken.verify(permanentToken, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 2_500_000_000)))?.serial == "CP-PERM", "licença: sem expiração é permanente")
        let badVersion = LicensePayload(serial: "CP-V2", holder: "Cliente", hardware: "C02SERIAL01", issuedAt: Date(), expiresAt: nil)
        var badVersionPayload = badVersion
        badVersionPayload.v = 2
        let badVersionToken = try! LicenseToken.encode(payload: badVersionPayload, privateKey: licenseKey)
        do {
            _ = try LicenseToken.verify(badVersionToken, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date())
            check(false, "licença: versão 2 devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .unsupportedVersion, "licença: versão desconhecida é rejeitada")
        } catch { check(false, "licença: erro inesperado com versão desconhecida") }
        check((try? LicenseToken.decodePayload(token)) == payload, "licença: decodePayload devolve o conteúdo")
        for bad in ["", "   ", "abc", "CP1.abc", "CP1.abc.def", "CP2.\(token.components(separatedBy: ".")[1]).\(token.components(separatedBy: ".")[2])"] {
            do {
                _ = try LicenseToken.verify(bad, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date())
                check(false, "licença: token inválido devia falhar (\(bad.prefix(12)))")
            } catch let error as LicenseValidationError {
                check(error == .empty || error == .malformed, "licença: token malformado é rejeitado (\(bad.prefix(12)))")
            } catch { check(false, "licença: erro inesperado em token malformado") }
        }
        // Assinatura alterada / payload alterado
        let tokenParts = token.components(separatedBy: ".")
        let flippedSig = String(tokenParts[2].prefix(10)) + (tokenParts[2].hasPrefix("A") ? "B" : "A") + String(tokenParts[2].dropFirst(11))
        let tamperedSigToken = "CP1.\(tokenParts[1]).\(flippedSig)"
        do {
            _ = try LicenseToken.verify(tamperedSigToken, hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
            check(false, "licença: assinatura alterada devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .invalidSignature || error == .malformed, "licença: assinatura alterada é rejeitada")
        } catch { check(false, "licença: erro inesperado em assinatura alterada") }
        let tamperedPayload = String(tokenParts[1].prefix(6)) + (tokenParts[1].hasPrefix("A") ? "B" : "A") + String(tokenParts[1].dropFirst(7))
        do {
            _ = try LicenseToken.verify("CP1.\(tamperedPayload).\(tokenParts[2])", hardwareSerial: "C02SERIAL01", publicKeyBase64: public64, now: Date(timeIntervalSince1970: 1_800_000_500))
            check(false, "licença: payload alterado devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .invalidSignature || error == .malformed, "licença: payload alterado é rejeitado")
        } catch { check(false, "licença: erro inesperado em payload alterado") }
        check(Data(base64Encoded: LicenseToken.defaultPublicKeyBase64)?.count == 32, "licença: chave pública Ed25519 embutida tem 32 bytes")
        check((try? Curve25519.Signing.PublicKey(rawRepresentation: Data(base64Encoded: LicenseToken.defaultPublicKeyBase64)!)) != nil, "licença: chave pública embutida é válida")
        check(!LicenseToken.displayDate(Date()).isEmpty, "licença: formata a data de validade")
        let revocations = LicenseRevocations(revogadas: ["CP-2026-0009", "CP-2026-0003"], atualizado: Date(timeIntervalSince1970: 1_800_000_000))
        let revocationsToken = try! LicenseRevocationToken.encode(revocations, privateKey: licenseKey)
        check(revocationsToken.hasPrefix("CPR1.") && revocationsToken.components(separatedBy: ".").count == 3, "revogações: formato CPR1.<payload>.<assinatura>")
        let verifiedRevocations = try! LicenseRevocationToken.verify(revocationsToken, publicKeyBase64: public64)
        check(verifiedRevocations.revogadas == ["CP-2026-0009", "CP-2026-0003"], "revogações: lista preservada e assinatura válida")
        check(verifiedRevocations.contains("cp-2026-0003") && verifiedRevocations.contains(" CP-2026-0009 ") && !verifiedRevocations.contains("CP-2026-0001"), "revogações: comparação de números sem maiúsculas/espaços")
        do {
            _ = try LicenseRevocationToken.verify(revocationsToken, publicKeyBase64: otherKey.publicKey.rawRepresentation.base64EncodedString())
            check(false, "revogações: chave pública errada devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .invalidSignature, "revogações: assinatura com outra chave é rejeitada")
        } catch { check(false, "revogações: erro inesperado com chave errada") }
        do {
            _ = try LicenseRevocationToken.verify("CP1.abc.def", publicKeyBase64: public64)
            check(false, "revogações: token malformado devia falhar")
        } catch let error as LicenseValidationError {
            check(error == .invalidSignature || error == .malformed, "revogações: token malformado é rejeitado")
        } catch { check(false, "revogações: erro inesperado em token malformado") }
        check(LicenseValidationError.revoked.localizedDescription.contains("cancelada"), "licença: mensagem de licença cancelada")
        let emptyRevocations = LicenseRevocations(revogadas: [], atualizado: Date(timeIntervalSince1970: 1_800_000_000))
        let emptyRevocationsToken = try! LicenseRevocationToken.encode(emptyRevocations, privateKey: licenseKey)
        check((try? LicenseRevocationToken.verify(emptyRevocationsToken, publicKeyBase64: public64))?.revogadas.isEmpty == true, "revogações: lista vazia assinada é válida")

        check(LicensePolicy.maxUnlicensedPhotosPerJob == 2, "modo limitado: 2 fotografias por trabalho sem licença")
        check(LicensePolicy.allowsPrinting(photoCount: 1, licensed: false), "modo limitado: permite 1 foto sem licença")
        check(LicensePolicy.allowsPrinting(photoCount: 2, licensed: false), "modo limitado: permite 2 fotos sem licença")
        check(!LicensePolicy.allowsPrinting(photoCount: 3, licensed: false), "modo limitado: bloqueia 3 fotos sem licença")
        check(!LicensePolicy.allowsPrinting(photoCount: 0, licensed: false), "modo limitado: 0 fotos não é um trabalho imprimível")
        check(LicensePolicy.allowsPrinting(photoCount: 3, licensed: true) && LicensePolicy.allowsPrinting(photoCount: 100, licensed: true), "com licença: sem limite de fotografias")
        check(LicensePolicy.limitedModeDescription.contains("2") && LicensePolicy.limitedModeDescription.contains("Evento"), "modo limitado: descrição explica o limite e o modo Evento")
        let activeStatus = LicenseStatus(state: .active(payload))
        check(activeStatus.isActive && activeStatus.payload == payload && activeStatus.serial == "CP-2026-0001" && activeStatus.holder == "Cliente Teste", "estado da licença activa expõe o conteúdo")
        check(!LicenseStatus.unlicensed.isActive && LicenseStatus.unlicensed.payload == nil, "estado sem licença não está activo")
        let invalidStatus = LicenseStatus(state: .invalid("Assinatura inválida"))
        check(!invalidStatus.isActive && invalidStatus.invalidMessage == "Assinatura inválida", "estado inválido guarda a mensagem")
        LicenseGate.shared.setActive(true)
        check(LicenseGate.shared.isActive, "LicenseGate: activa e lê o estado entre threads")
        LicenseGate.shared.setActive(false)
        check(!LicenseGate.shared.isActive, "LicenseGate: desactiva")

        // Resumo ------------------------------------------------------------------------------
        print("\n==============================================")
        if failures == 0 {
            print("✔ Todos os \(checks) testes passaram. Imagens de verificação em: \(outputDir.path)")
        } else {
            print("✘ \(failures) de \(checks) testes falharam.")
        }
        print("==============================================")
        exit(failures == 0 ? 0 : 1)
    }
}
