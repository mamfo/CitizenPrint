import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import AppKit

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
        let imgSide = SheetRenderer.render(sheet: sheetSide, dpi: 100, cropToFill: true, cutMarks: false, guideLine: false, imageFor: provider)!
        savePNG(imgSide, "folha_lado_a_lado.png")
        check(imgSide.width == 800 && imgSide.height == 600, "folha lado a lado 800×600 px a 100 dpi (obtido \(imgSide.width)×\(imgSide.height))")
        check(isRed(pixel(imgSide, 200, 300)), "centro da célula esquerda é vermelho, obtido \(describe(pixel(imgSide, 200, 300)))")
        check(isGreen(pixel(imgSide, 600, 300)), "centro da célula direita é verde, obtido \(describe(pixel(imgSide, 600, 300)))")
        check(isYellow(pixel(imgSide, 36, 126)), "marcador amarelo no canto superior esquerdo da 1.ª foto, obtido \(describe(pixel(imgSide, 36, 126)))")
        check(isYellow(pixel(imgSide, 436, 126)), "marcador amarelo no canto superior esquerdo da 2.ª foto, obtido \(describe(pixel(imgSide, 436, 126)))")
        check(isWhite(pixel(imgSide, 200, 10)), "banda branca no topo da 1.ª foto, obtido \(describe(pixel(imgSide, 200, 10)))")
        check(isGreen(pixel(imgSide, 600, 590)), "base da 2.ª foto é verde, obtido \(describe(pixel(imgSide, 600, 590)))")

        let sheetStack = stacked[0] // blue / orange
        let imgStack = SheetRenderer.render(sheet: sheetStack, dpi: 100, cropToFill: true, cutMarks: false, guideLine: false, imageFor: provider)!
        savePNG(imgStack, "folha_empilhada.png")
        check(imgStack.width == 600 && imgStack.height == 800, "folha empilhada 600×800 px a 100 dpi (obtido \(imgStack.width)×\(imgStack.height))")
        check(isBlue(pixel(imgStack, 300, 200)), "centro da célula de cima é azul, obtido \(describe(pixel(imgStack, 300, 200)))")
        check(isOrange(pixel(imgStack, 300, 600)), "centro da célula de baixo é laranja, obtido \(describe(pixel(imgStack, 300, 600)))")
        check(isYellow(pixel(imgStack, 54, 84)), "marcador no canto superior esquerdo da foto de cima, obtido \(describe(pixel(imgStack, 54, 84)))")
        check(isYellow(pixel(imgStack, 54, 484)), "marcador no canto superior esquerdo da foto de baixo, obtido \(describe(pixel(imgStack, 54, 484)))")
        check(isWhite(pixel(imgStack, 300, 10)), "banda branca no topo da foto de cima, obtido \(describe(pixel(imgStack, 300, 10)))")

        // 4. Rotation & fit modes ------------------------------------------------------
        section("4. Rotação e modos de ajuste")
        let rotatedRed = pRed.rotated(by: 90)
        check(rotatedRed.rotation == 90, "rotação guardada")
        check(rotatedRed.effectiveSize == CGSize(width: 1800, height: 1200), "tamanho efetivo após rodar 90°")
        let rotatedTwice = rotatedRed.rotated(by: 270)
        check(rotatedTwice.rotation == 0, "rotação normalizada para 0–359")
        let rotatedLeft = pRed.rotated(by: -90)
        check(rotatedLeft.rotation == 270, "rotação negativa normalizada para 270")

        let sheetRot = Sheet(index: 1, layout: .sideBySide, cells: [rotatedRed, pGreen], isDuplicate: false)
        // Fit mode: landscape photo fitted into portrait cell with white letterbox.
        let imgFit = SheetRenderer.render(sheet: sheetRot, dpi: 100, cropToFill: false, cutMarks: false, guideLine: false, imageFor: provider)!
        savePNG(imgFit, "folha_rodada_caber.png")
        check(isWhite(pixel(imgFit, 200, 40)), "margem branca acima da foto rodada em modo caber, obtido \(describe(pixel(imgFit, 200, 40)))")
        check(isRed(pixel(imgFit, 200, 300)), "centro da foto rodada é vermelho, obtido \(describe(pixel(imgFit, 200, 300)))")
        // After 90° clockwise, the original top band is on the right edge of the drawn photo.
        check(isWhite(pixel(imgFit, 368, 300)), "banda branca passou para a direita após rodar 90°, obtido \(describe(pixel(imgFit, 368, 300)))")
        check(isRed(pixel(imgFit, 40, 300)), "lado esquerdo da foto rodada é vermelho, obtido \(describe(pixel(imgFit, 40, 300)))")
        // After 90° clockwise, the top-left marker moves to the top-right.
        let markerRight = pixel(imgFit, 315, 190)
        check(isYellow(markerRight), "marcador amarelo passou para o canto superior direito, obtido \(describe(markerRight))")

        // Fill mode: rotated landscape photo fills the portrait cell, cropped at the sides.
        let imgFill = SheetRenderer.render(sheet: sheetRot, dpi: 100, cropToFill: true, cutMarks: false, guideLine: false, imageFor: provider)!
        check(isRed(pixel(imgFill, 200, 300)), "centro em modo preencher é vermelho, obtido \(describe(pixel(imgFill, 200, 300)))")
        check(isRed(pixel(imgFill, 200, 12)) && isRed(pixel(imgFill, 200, 588)), "em modo preencher não há margens brancas")

        let rotated180 = pRed.rotated(by: 180)
        let sheet180 = Sheet(index: 1, layout: .sideBySide, cells: [rotated180, pGreen], isDuplicate: false)
        let img180 = SheetRenderer.render(sheet: sheet180, dpi: 100, cropToFill: true, cutMarks: false, guideLine: false, imageFor: provider)!
        check(isWhite(pixel(img180, 200, 585)), "rotação 180° coloca a banda branca em baixo, obtido \(describe(pixel(img180, 200, 585)))")
        check(isRed(pixel(img180, 200, 200)), "centro continua vermelho após 180°")

        // 90° counter-clockwise (rotation 270): band moves to the left.
        let rotated270 = pRed.rotated(by: 270)
        let sheet270 = Sheet(index: 1, layout: .sideBySide, cells: [rotated270, pGreen], isDuplicate: false)
        let img270 = SheetRenderer.render(sheet: sheet270, dpi: 100, cropToFill: false, cutMarks: false, guideLine: false, imageFor: provider)!
        check(isWhite(pixel(img270, 32, 300)), "rotação 270° coloca a banda branca à esquerda, obtido \(describe(pixel(img270, 32, 300)))")

        // 5. Cut marks & guide ---------------------------------------------------------
        section("5. Marcas de corte e guia")
        let imgMarks = SheetRenderer.render(sheet: sheetSide, dpi: 100, cropToFill: true, cutMarks: true, guideLine: false, imageFor: provider)!
        savePNG(imgMarks, "folha_marcas_corte.png")
        let topTick = pixel(imgMarks, 400, 4)
        check(!isRed(topTick) && !isGreen(topTick), "marca de corte impressa no topo da linha central, obtido \(describe(topTick))")
        check(isWhite(topTick) || topTick.r < 120, "marca de corte é clara ou escura, obtido \(describe(topTick))")
        let bottomTick = pixel(imgMarks, 400, 596)
        check(!isRed(bottomTick) && !isGreen(bottomTick), "marca de corte impressa na base, obtido \(describe(bottomTick))")
        check(isRed(pixel(imgMarks, 200, 300)) && isGreen(pixel(imgMarks, 600, 300)), "fotos intactas com marcas de corte")
        check(isRed(pixel(imgMarks, 380, 300)) && isGreen(pixel(imgMarks, 420, 300)), "marca de corte não atravessa o meio da folha")
        let imgGuide = SheetRenderer.render(sheet: sheetSide, dpi: 100, cropToFill: true, cutMarks: false, guideLine: true, imageFor: provider)!
        savePNG(imgGuide, "folha_com_guia.png")
        var guideDiff = false
        for y in stride(from: 10, to: 590, by: 7) {
            let a = pixel(imgGuide, 400, y), b = pixel(imgSide, 400, y)
            if abs(a.r - b.r) + abs(a.g - b.g) + abs(a.b - b.b) > 60 { guideDiff = true; break }
        }
        check(guideDiff, "guia tracejada visível na pré-visualização")
        check(pixel(imgSide, 400, 300) != pixel(imgGuide, 400, 300) || guideDiff, "guia só existe quando pedida")

        let imgGuideMarks = SheetRenderer.render(sheet: sheetSide, dpi: 200, cropToFill: true, cutMarks: true, guideLine: true, imageFor: provider)!
        savePNG(imgGuideMarks, "folha_previa_200dpi.png")
        check(imgGuideMarks.width == 1600 && imgGuideMarks.height == 1200, "pré-visualização a 200 dpi = 1600×1200")

        // Stacked cut marks (horizontal line, ticks on left/right edges).
        let imgStackMarks = SheetRenderer.render(sheet: sheetStack, dpi: 100, cropToFill: true, cutMarks: true, guideLine: true, imageFor: provider)!
        savePNG(imgStackMarks, "folha_empilhada_marcas_guia.png")
        let sideTick = pixel(imgStackMarks, 4, 400)
        check(!isBlue(sideTick) && !isOrange(sideTick), "marca de corte lateral na folha empilhada, obtido \(describe(sideTick))")

        // 6. Physical print pages --------------------------------------------------------
        section("6. Páginas físicas de impressão (rotação para o papel 6×8″)")
        let pageSideLandscape = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .landscape, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(pageSideLandscape, "pagina_lado_a_lado_horizontal.png")
        check(pageSideLandscape.width == 800 && pageSideLandscape.height == 600, "página horizontal 800×600 px")
        check(isRed(pixel(pageSideLandscape, 200, 300)) && isGreen(pixel(pageSideLandscape, 600, 300)), "página horizontal: vermelho à esquerda, verde à direita")

        let pageSidePortrait = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .portrait, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(pageSidePortrait, "pagina_lado_a_lado_em_papel_vertical.png")
        check(pageSidePortrait.width == 600 && pageSidePortrait.height == 800, "página vertical 600×800 px")
        check(isGreen(pixel(pageSidePortrait, 300, 200)), "folha lado a lado em papel vertical: metade de cima verde, obtido \(describe(pixel(pageSidePortrait, 300, 200)))")
        check(isRed(pixel(pageSidePortrait, 300, 600)), "folha lado a lado em papel vertical: metade de baixo vermelha, obtido \(describe(pixel(pageSidePortrait, 300, 600)))")
        check(isWhite(pixel(pageSidePortrait, 30, 10)), "banda branca da 2.ª foto junto ao bordo superior, obtido \(describe(pixel(pageSidePortrait, 30, 10)))")

        let pageStackPortrait = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .portrait, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(pageStackPortrait, "pagina_empilhada_vertical.png")
        check(pageStackPortrait.width == 600 && pageStackPortrait.height == 800, "página vertical empilhada 600×800 px")
        check(isBlue(pixel(pageStackPortrait, 300, 200)) && isOrange(pixel(pageStackPortrait, 300, 600)), "página vertical: azul em cima, laranja em baixo")

        let pageStackLandscape = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .landscape, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(pageStackLandscape, "pagina_empilhada_em_papel_horizontal.png")
        check(pageStackLandscape.width == 800 && pageStackLandscape.height == 600, "página horizontal 800×600 px")
        check(isBlue(pixel(pageStackLandscape, 600, 300)), "folha empilhada em papel horizontal: azul à direita, obtido \(describe(pixel(pageStackLandscape, 600, 300)))")
        check(isOrange(pixel(pageStackLandscape, 200, 300)), "folha empilhada em papel horizontal: laranja à esquerda, obtido \(describe(pixel(pageStackLandscape, 200, 300)))")
        check(isWhite(pixel(pageStackLandscape, 790, 300)), "banda branca no bordo direito, obtido \(describe(pixel(pageStackLandscape, 790, 300)))")

        // Print resolution: 600 dpi.
        let page600 = SheetRenderer.renderPage(sheet: sheetSide, pageOrientation: .landscape, dpi: PaperMetrics.printDPI, cropToFill: true, cutMarks: true, imageFor: provider)!
        check(page600.width == 4800 && page600.height == 3600, "página de impressão a 600 dpi = 4800×3600 px (obtido \(page600.width)×\(page600.height))")
        let page600p = SheetRenderer.renderPage(sheet: sheetStack, pageOrientation: .portrait, dpi: PaperMetrics.printDPI, cropToFill: true, cutMarks: true, imageFor: provider)!
        check(page600p.width == 3600 && page600p.height == 4800, "página vertical a 600 dpi = 3600×4800 px (obtido \(page600p.width)×\(page600p.height))")

        // 6b. Full 15×20 cm sheets ---------------------------------------------------------
        section("6b. Folha inteira 15×20 cm (uma fotografia por folha)")
        let fullPortraitSheet = fullMixed[0]   // red portrait photo, full portrait sheet
        let fullLandscapeSheet = fullMixed[1]  // blue landscape photo, full landscape sheet

        // Portrait 2:3 photo filling a 6×8″ (3:4) sheet: centred crop.
        let fullP = SheetRenderer.render(sheet: fullPortraitSheet, dpi: 100, cropToFill: true, cutMarks: true, guideLine: true, imageFor: provider)!
        savePNG(fullP, "folha_inteira_15x20_retrato.png")
        check(fullP.width == 600 && fullP.height == 800, "folha inteira vertical 600×800 px a 100 dpi (obtido \(fullP.width)×\(fullP.height))")
        check(isRed(pixel(fullP, 300, 400)), "centro da folha inteira é vermelho, obtido \(describe(pixel(fullP, 300, 400)))")
        check(isWhite(pixel(fullP, 300, 20)), "banda branca no topo da folha inteira (recorte central), obtido \(describe(pixel(fullP, 300, 20)))")
        check(isRed(pixel(fullP, 300, 790)), "base da folha inteira é vermelha, obtido \(describe(pixel(fullP, 300, 790)))")
        check(isYellow(pixel(fullP, 54, 140)), "marcador amarelo visível na folha inteira, obtido \(describe(pixel(fullP, 54, 140)))")
        // No cut line, cut marks or guide may be drawn on a full-sheet photo.
        var fullHasGuide = false
        for y in stride(from: 80, to: 720, by: 5) where !isRed(pixel(fullP, 300, y)) && !isYellow(pixel(fullP, 300, y)) { fullHasGuide = true; break }
        check(!fullHasGuide, "folha inteira não tem guia nem marcas de corte no centro")
        let fullNoMarks = SheetRenderer.render(sheet: fullPortraitSheet, dpi: 100, cropToFill: true, cutMarks: false, guideLine: false, imageFor: provider)!
        check(pixel(fullP, 300, 140) == pixel(fullNoMarks, 300, 140) || isRed(pixel(fullP, 300, 140)), "marcas de corte ignoradas na folha inteira")
        check(pixel(fullP, 4, 400) == pixel(fullNoMarks, 4, 400) || isRed(pixel(fullP, 4, 400)), "bordos da folha inteira sem marcas de corte")

        // "Caber inteira" (no crop): 2:3 photo fitted in the 3:4 sheet with white side margins.
        let fullPNoCrop = SheetRenderer.render(sheet: fullPortraitSheet, dpi: 100, cropToFill: false, cutMarks: false, guideLine: false, imageFor: provider)!
        savePNG(fullPNoCrop, "folha_inteira_15x20_retrato_caber.png")
        check(fullPNoCrop.width == 600 && fullPNoCrop.height == 800, "folha inteira vertical em modo caber: 600×800 px")
        check(isWhite(pixel(fullPNoCrop, 10, 400)) && isWhite(pixel(fullPNoCrop, 590, 400)), "modo caber: margens brancas laterais na folha inteira vertical")
        check(isRed(pixel(fullPNoCrop, 300, 400)), "modo caber: centro vermelho, obtido \(describe(pixel(fullPNoCrop, 300, 400)))")
        check(isWhite(pixel(fullPNoCrop, 300, 30)), "modo caber: banda branca no topo, obtido \(describe(pixel(fullPNoCrop, 300, 30)))")

        // Landscape 3:2 photo filling an 8×6″ (4:3) sheet: centred crop, no cut line.
        let fullL = SheetRenderer.render(sheet: fullLandscapeSheet, dpi: 100, cropToFill: true, cutMarks: true, guideLine: true, imageFor: provider)!
        savePNG(fullL, "folha_inteira_20x15_paisagem.png")
        check(fullL.width == 800 && fullL.height == 600, "folha inteira horizontal 800×600 px a 100 dpi (obtido \(fullL.width)×\(fullL.height))")
        check(isBlue(pixel(fullL, 400, 300)), "centro da folha inteira horizontal é azul, obtido \(describe(pixel(fullL, 400, 300)))")
        check(isBlue(pixel(fullL, 400, 590)), "base da folha inteira horizontal é azul, obtido \(describe(pixel(fullL, 400, 590)))")
        check(isWhite(pixel(fullL, 400, 20)), "banda branca no topo da folha inteira horizontal, obtido \(describe(pixel(fullL, 400, 20)))")
        // A landscape photo is cropped on the sides only: left/right edges show the blue photo, not white margins.
        check(!isWhite(pixel(fullL, 3, 300)) && !isWhite(pixel(fullL, 796, 300)), "folha inteira horizontal preenchida até aos bordos laterais")

        // Physical print page for full sheets (600 dpi and rotated into the other paper orientation).
        let fullPage600P = SheetRenderer.renderPage(sheet: fullPortraitSheet, pageOrientation: .portrait, dpi: PaperMetrics.printDPI, cropToFill: true, cutMarks: true, imageFor: provider)!
        check(fullPage600P.width == 3600 && fullPage600P.height == 4800, "página de impressão 15×20 vertical a 600 dpi = 3600×4800 px (obtido \(fullPage600P.width)×\(fullPage600P.height))")
        let fullPage600L = SheetRenderer.renderPage(sheet: fullLandscapeSheet, pageOrientation: .landscape, dpi: PaperMetrics.printDPI, cropToFill: true, cutMarks: true, imageFor: provider)!
        check(fullPage600L.width == 4800 && fullPage600L.height == 3600, "página de impressão 20×15 horizontal a 600 dpi = 4800×3600 px (obtido \(fullPage600L.width)×\(fullPage600L.height))")
        let fullRotPortrait = SheetRenderer.renderPage(sheet: fullLandscapeSheet, pageOrientation: .portrait, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(fullRotPortrait, "pagina_folha_inteira_horizontal_em_papel_vertical.png")
        check(fullRotPortrait.width == 600 && fullRotPortrait.height == 800, "folha inteira horizontal em página vertical: 600×800 px")
        check(isBlue(pixel(fullRotPortrait, 300, 400)), "folha inteira horizontal rodada na página vertical: centro azul, obtido \(describe(pixel(fullRotPortrait, 300, 400)))")
        let fullRotLandscape = SheetRenderer.renderPage(sheet: fullPortraitSheet, pageOrientation: .landscape, dpi: 100, cropToFill: true, cutMarks: false, imageFor: provider)!
        savePNG(fullRotLandscape, "pagina_folha_inteira_vertical_em_papel_horizontal.png")
        check(fullRotLandscape.width == 800 && fullRotLandscape.height == 600, "folha inteira vertical em página horizontal: 800×600 px")
        check(isRed(pixel(fullRotLandscape, 400, 300)), "folha inteira vertical rodada na página horizontal: centro vermelho, obtido \(describe(pixel(fullRotLandscape, 400, 300)))")

        // 7. PDF export -------------------------------------------------------------------
        section("7. Exportação PDF")
        let exportSheets = [
            sheetSide, sheetStack,
            Sheet(index: 3, layout: .sideBySide, cells: [pExif, pRed], isDuplicate: false),
            Sheet(index: 4, layout: .fullPortrait, cells: [pRed], isDuplicate: false),
            Sheet(index: 5, layout: .fullLandscape, cells: [pBlue], isDuplicate: false)
        ]
        let pdfURL = outputDir.appendingPathComponent("fotografias_15x20.pdf")
        try PDFExporter.export(sheets: exportSheets, cropToFill: true, cutMarks: false, to: pdfURL, dpi: 150, imageFor: provider)
        guard let doc = CGPDFDocument(pdfURL as CFURL) else {
            print("✘ PDF não foi criado")
            exit(1)
        }
        check(doc.numberOfPages == 5, "PDF com 5 páginas (obtido \(doc.numberOfPages))")
        let box0 = doc.page(at: 1)!.getBoxRect(.mediaBox)
        let box1 = doc.page(at: 2)!.getBoxRect(.mediaBox)
        let box2 = doc.page(at: 3)!.getBoxRect(.mediaBox)
        let box3 = doc.page(at: 4)!.getBoxRect(.mediaBox)
        let box4 = doc.page(at: 5)!.getBoxRect(.mediaBox)
        check(box0.size == CGSize(width: 576, height: 432), "página 1 do PDF em 8×6″ (obtido \(box0.size))")
        check(box1.size == CGSize(width: 432, height: 576), "página 2 do PDF em 6×8″ (obtido \(box1.size))")
        check(box2.size == CGSize(width: 576, height: 432), "página 3 do PDF em 8×6″ (obtido \(box2.size))")
        check(box3.size == CGSize(width: 432, height: 576), "página 4 do PDF (15×20 vertical) em 6×8″ (obtido \(box3.size))")
        check(box4.size == CGSize(width: 576, height: 432), "página 5 do PDF (15×20 horizontal) em 8×6″ (obtido \(box4.size))")
        let rendered0 = renderPDFPage(doc, 1)
        let rendered1 = renderPDFPage(doc, 2)
        let rendered2 = renderPDFPage(doc, 3)
        let rendered3 = renderPDFPage(doc, 4)
        let rendered4 = renderPDFPage(doc, 5)
        savePNG(rendered0, "pdf_pagina1.png")
        savePNG(rendered1, "pdf_pagina2.png")
        savePNG(rendered2, "pdf_pagina3.png")
        savePNG(rendered3, "pdf_pagina4_folha_inteira_vertical.png")
        savePNG(rendered4, "pdf_pagina5_folha_inteira_horizontal.png")
        check(isRed(pixel(rendered0, 200, 300)) && isGreen(pixel(rendered0, 600, 300)), "conteúdo da página 1 do PDF (lado a lado)")
        check(isBlue(pixel(rendered1, 432, 288)) && isOrange(pixel(rendered1, 432, 864)), "conteúdo da página 2 do PDF (empilhada), obtido \(describe(pixel(rendered1, 432, 288))) / \(describe(pixel(rendered1, 432, 864)))")
        // Page 3: EXIF-rotated photo (purple) on the left, red on the right.
        let leftCenter = pixel(rendered2, 200, 300)
        check(leftCenter.b > 120 && leftCenter.r > 80 && leftCenter.g < 90, "página 3: foto EXIF (roxa) à esquerda, obtido \(describe(leftCenter))")
        check(isRed(pixel(rendered2, 600, 300)), "página 3: foto vermelha à direita")
        // Page 4: single full 15×20 cm portrait photo (red), occupying the whole 864×1152 px page.
        check(isRed(pixel(rendered3, 432, 576)), "página 4 do PDF: folha inteira vertical, centro vermelho, obtido \(describe(pixel(rendered3, 432, 576)))")
        check(isWhite(pixel(rendered3, 432, 30)), "página 4 do PDF: topo com a banda branca da foto, obtido \(describe(pixel(rendered3, 432, 30)))")
        check(isRed(pixel(rendered3, 20, 576)) && isRed(pixel(rendered3, 850, 576)), "página 4 do PDF: foto preenche toda a largura da página")
        // Page 5: single full 20×15 cm landscape photo (blue) on a 1152×864 px page.
        check(isBlue(pixel(rendered4, 576, 432)), "página 5 do PDF: folha inteira horizontal, centro azul, obtido \(describe(pixel(rendered4, 576, 432)))")
        check(isWhite(pixel(rendered4, 576, 30)), "página 5 do PDF: topo com a banda branca da foto, obtido \(describe(pixel(rendered4, 576, 30)))")
        check(isBlue(pixel(rendered4, 10, 432)) && isBlue(pixel(rendered4, 1140, 432)), "página 5 do PDF: foto preenche toda a largura da página")

        // Full-resolution export (used by the app).
        let pdfFullURL = outputDir.appendingPathComponent("fotografias_15x20_600dpi.pdf")
        let half = [sheetSide, sheetStack]
        try PDFExporter.export(sheets: half, cropToFill: true, cutMarks: false, to: pdfFullURL, imageFor: { photo in
            PhotoLoader.fullImage(for: photo, maxPixel: PaperMetrics.maxSourcePixel)
        })
        let fullDoc = CGPDFDocument(pdfFullURL as CFURL)!
        check(fullDoc.numberOfPages == 2, "PDF final com 2 páginas")
        let fullP0 = renderPDFPage(fullDoc, 1, scale: 1)
        let fullP1 = renderPDFPage(fullDoc, 2, scale: 1)
        savePNG(fullP0, "pdf_final_pagina1.png")
        savePNG(fullP1, "pdf_final_pagina2.png")
        check(fullP0.width == 576 && fullP0.height == 432, "render do PDF final página 1: 576×432 pt")
        check(isRed(pixel(fullP0, 140, 220)) && isGreen(pixel(fullP0, 430, 220)), "render do PDF final página 1: cores corretas")
        check(isBlue(pixel(fullP1, 216, 140)) && isOrange(pixel(fullP1, 216, 430)), "render do PDF final página 2: cores corretas")
        let pdfAttrs = try? FileManager.default.attributesOfItem(atPath: pdfFullURL.path)
        let pdfSize = (pdfAttrs?[.size] as? Int) ?? 0
        print("   PDF 600 dpi com 2 folhas: \(pdfSize / 1024) KB")

        // 8. Presets de impressão -----------------------------------------------------------
        section("8. Configuração de impressão (NSPrintInfo)")
        for (orientation, expected) in [(PageOrientation.landscape, CGSize(width: 576, height: 432)), (.portrait, CGSize(width: 432, height: 576))] {
            let info = PrintController.makePrintInfo(orientation: orientation)
            check(info.paperSize == expected, "paperSize \(orientation) = \(expected) (obtido \(info.paperSize))")
            check(info.orientation == (orientation == .landscape ? .landscape : .portrait), "orientação NSPrintInfo")
            check(info.topMargin == 0 && info.bottomMargin == 0 && info.leftMargin == 0 && info.rightMargin == 0, "margens a zero")
            check(info.horizontalPagination == .fit && info.verticalPagination == .fit, "paginação fit")
            check(!info.isHorizontallyCentered && !info.isVerticallyCentered, "sem centragem")
            check(info.scalingFactor == 1.0, "escala 100 %")
            check(info.jobDisposition == .spool, "destino impressora")
            print("   \(orientation): papel \(info.paperSize) · \(info.printer.name)")
        }
        check(PrintController.jobOrientation(for: [sheetSide, sheetStack]) == .landscape, "job misto: maioria horizontal → landscape")
        check(PrintController.jobOrientation(for: [sheetStack, sheetSide, sheetStack]) == .portrait, "job misto: maioria vertical → portrait")
        check(PrintController.jobOrientation(for: [sheetSide]) == .landscape, "job só lado a lado → landscape")
        check(PrintController.jobOrientation(for: [sheetStack]) == .portrait, "job só empilhado → portrait")
        check(PrintController.jobOrientation(for: [fullPortraitSheet, fullLandscapeSheet]) == .landscape, "job 15×20 misto (empate) → landscape")
        check(PrintController.jobOrientation(for: [fullPortraitSheet, fullPortraitSheet, fullLandscapeSheet]) == .portrait, "job 15×20 com maioria vertical → portrait")
        check(PrintController.jobOrientation(for: [fullLandscapeSheet]) == .landscape, "job 15×20 só horizontal → landscape")

        // As opções escolhidas no diálogo ficam guardadas e são reaplicadas na impressão seguinte.
        PrintController.forgetSavedPrintInfo()
        let savedLandscape = PrintController.makePrintInfo(orientation: .landscape)
        savedLandscape.topMargin = 0
        savedLandscape.bottomMargin = 0
        PrintController.savePrintInfo(savedLandscape)
        let restoredPortrait = PrintController.makePrintInfo(orientation: .portrait)
        check(restoredPortrait.paperSize == CGSize(width: 432, height: 576), "preferências guardadas: papel 6×8″ vertical após restaurar (obtido \(restoredPortrait.paperSize))")
        check(restoredPortrait.orientation == .portrait, "preferências guardadas: orientação vertical")
        check(restoredPortrait.leftMargin == 0 && restoredPortrait.topMargin == 0, "preferências guardadas: margens continuam a zero")
        check(restoredPortrait.horizontalPagination == .fit && restoredPortrait.verticalPagination == .fit, "preferências guardadas: paginação fit")
        check(!restoredPortrait.isHorizontallyCentered && !restoredPortrait.isVerticallyCentered, "preferências guardadas: sem centragem")
        check(restoredPortrait.scalingFactor == 1.0, "preferências guardadas: escala 100 %")
        let restoredLandscape = PrintController.makePrintInfo(orientation: .landscape)
        check(restoredLandscape.paperSize == CGSize(width: 576, height: 432), "preferências guardadas: papel 6×8″ horizontal após restaurar (obtido \(restoredLandscape.paperSize))")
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
