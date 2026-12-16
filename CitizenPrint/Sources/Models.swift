import Foundation
import CoreGraphics

// MARK: - Sheet geometry

/// How the photos are arranged on one 15×20 cm (6×8″) sheet: two 10×15 cm photos sharing
/// the sheet, or a single photo filling the whole sheet as a 15×20 cm print.
enum SheetLayout: String, Codable {
    /// Two portrait 10×15 cm photos side by side → the 6×8″ sheet is used in landscape (8×6″).
    case sideBySide
    /// Two landscape 15×10 cm photos stacked → the 6×8″ sheet is used in portrait (6×8″).
    case stacked
    /// One photo filling the whole sheet, printed as 15×20 cm (portrait 6×8″).
    case fullPortrait
    /// One photo filling the whole sheet, printed as 20×15 cm (landscape 8×6″).
    case fullLandscape

    /// Size of the sheet the way the user looks at it, in inches.
    var uprightSizeInches: CGSize {
        switch self {
        case .sideBySide, .fullLandscape: return CGSize(width: 8, height: 6)
        case .stacked, .fullPortrait: return CGSize(width: 6, height: 8)
        }
    }

    /// Size of each photo cell, in inches. For a full-sheet layout the cell is the whole sheet.
    var cellSizeInches: CGSize {
        switch self {
        case .sideBySide: return CGSize(width: 4, height: 6)
        case .stacked: return CGSize(width: 6, height: 4)
        case .fullPortrait: return CGSize(width: 6, height: 8)
        case .fullLandscape: return CGSize(width: 8, height: 6)
        }
    }

    /// True for the two-up layouts (two photos sharing the sheet and a cut line in the middle).
    var isTwoUp: Bool {
        self == .sideBySide || self == .stacked
    }

    /// Width / height ratio of a photo cell.
    var cellAspect: CGFloat {
        cellSizeInches.width / cellSizeInches.height
    }

    var isLandscape: Bool {
        uprightSizeInches.width > uprightSizeInches.height
    }

    var localizedSummary: String {
        switch self {
        case .sideBySide: return "15×20 cm na horizontal · 2 fotos 10×15 cm · corte automático"
        case .stacked: return "15×20 cm na vertical · 2 fotos 15×10 cm · corte automático"
        case .fullPortrait: return "15×20 cm na vertical · 1 foto 15×20 cm"
        case .fullLandscape: return "15×20 cm na horizontal · 1 foto 20×15 cm"
        }
    }
}

/// Orientation of the physical 6×8″ page as sent to the print system.
enum PageOrientation {
    case portrait
    case landscape
}

// MARK: - User selected layout mode

enum LayoutMode: String, CaseIterable, Identifiable {
    case sideBySide
    case stacked
    case fullSheet
    case automatic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sideBySide: return "Lado a lado"
        case .stacked: return "Empilhadas"
        case .fullSheet: return "15×20"
        case .automatic: return "Automático"
        }
    }

    var symbolName: String {
        switch self {
        case .sideBySide: return "rectangle.split.2x1"
        case .stacked: return "rectangle.split.1x2"
        case .fullSheet: return "photo"
        case .automatic: return "wand.and.stars"
        }
    }

    var explanation: String {
        switch self {
        case .sideBySide:
            return "Cada folha leva duas fotos verticais (10×15 cm) lado a lado. Ideal para fotografias na vertical."
        case .stacked:
            return "Cada folha leva duas fotos horizontais (15×10 cm) empilhadas. Ideal para fotografias na horizontal."
        case .fullSheet:
            return "Uma fotografia por folha, impressa em 15×20 cm inteira (na vertical ou na horizontal, conforme a fotografia)."
        case .automatic:
            return "Escolhe folha a folha: lado a lado para fotos verticais, empilhadas para fotos horizontais."
        }
    }
}

// MARK: - Photo

struct Photo: Identifiable {
    let id: UUID
    let url: URL
    let name: String
    /// Oriented pixel size of the original file (after applying its EXIF orientation, before user rotation).
    let baseSize: CGSize
    /// Clockwise rotation in degrees chosen by the user: 0, 90, 180 or 270.
    var rotation: Int = 0
    /// EXIF-oriented, downsampled copy (max 1200 px) used for the on-screen previews.
    let preview: CGImage
    /// Small EXIF-oriented copy used in the photo list.
    let thumbnail: CGImage

    /// Pixel size once the user rotation is applied.
    var effectiveSize: CGSize {
        rotation % 180 == 90 ? CGSize(width: baseSize.height, height: baseSize.width) : baseSize
    }

    var effectiveAspect: CGFloat {
        let s = effectiveSize
        return s.width / max(s.height, 1)
    }

    var dimensionsText: String {
        let s = effectiveSize
        return "\(Int(s.width.rounded())) × \(Int(s.height.rounded())) px"
    }

    var isRotated: Bool { rotation % 360 != 0 }

    func rotated(by degrees: Int) -> Photo {
        var copy = self
        copy.rotation = ((rotation + degrees) % 360 + 360) % 360
        return copy
    }
}

// MARK: - Sheet

/// One physical 15×20 cm sheet holding two 10×15 cm photos, or one full 15×20 cm photo.
struct Sheet: Identifiable {
    /// 1-based sheet number.
    let index: Int
    let layout: SheetLayout
    /// Two-up layouts: two entries, [left, right] for side-by-side or [top, bottom] for stacked;
    /// `nil` means the second half is intentionally left blank.
    /// Full-sheet layouts: a single entry with the photo printed at 15×20 cm.
    let cells: [Photo?]
    /// True when the second cell repeats the first photo because the input count was odd.
    let isDuplicate: Bool

    /// Stable identity for SwiftUI; changes whenever the content of the sheet changes.
    var id: String {
        let ids = cells.map { $0?.id.uuidString ?? "blank" }.joined(separator: "+")
        let rotations = cells.map { String($0?.rotation ?? 0) }.joined(separator: "-")
        return "\(index)|\(layout.rawValue)|\(ids)|\(rotations)"
    }

    var photos: [Photo] { cells.compactMap { $0 } }

    /// Only two-up sheets can have a deliberately blank half.
    var hasBlankCell: Bool { cells.count == 2 && cells.contains(where: { $0 == nil }) }

    /// True when this sheet carries a single photo printed at full 15×20 cm size.
    var isFullSheet: Bool { !layout.isTwoUp }
}

// MARK: - Sheet builder

enum SheetBuilder {
    /// Builds the sheets for the chosen mode.
    /// Two-up modes pair photos in order and lay them out two per 15×20 cm sheet;
    /// `.fullSheet` gives every photo its own full 15×20 cm sheet.
    static func sheets(photos: [Photo], mode: LayoutMode, duplicateLast: Bool) -> [Sheet] {
        guard !photos.isEmpty else { return [] }

        if mode == .fullSheet {
            return photos.enumerated().map { offset, photo in
                let layout = fullSheetLayout(for: photo)
                return Sheet(index: offset + 1, layout: layout, cells: [photo], isDuplicate: false)
            }
        }

        var result: [Sheet] = []
        var i = 0
        while i < photos.count {
            let first = photos[i]
            var second: Photo? = (i + 1 < photos.count) ? photos[i + 1] : nil
            var isDuplicate = false

            if second == nil && duplicateLast {
                second = first
                isDuplicate = true
            }

            let cells: [Photo?] = [first, second]
            let layout = layout(for: cells, mode: mode)
            result.append(Sheet(index: result.count + 1, layout: layout, cells: cells, isDuplicate: isDuplicate))
            i += 2
        }
        return result
    }

    /// Chooses the layout of a single sheet.
    static func layout(for cells: [Photo?], mode: LayoutMode) -> SheetLayout {
        switch mode {
        case .sideBySide:
            return .sideBySide
        case .stacked:
            return .stacked
        case .fullSheet:
            if let photo = cells.compactMap({ $0 }).first {
                return fullSheetLayout(for: photo)
            }
            return .fullPortrait
        case .automatic:
            var sideScore: CGFloat = 0
            var stackedScore: CGFloat = 0
            for photo in cells.compactMap({ $0 }) {
                let aspect = photo.effectiveAspect
                sideScore += fitScore(photoAspect: aspect, cellAspect: SheetLayout.sideBySide.cellAspect)
                stackedScore += fitScore(photoAspect: aspect, cellAspect: SheetLayout.stacked.cellAspect)
            }
            // Ties (e.g. one portrait + one landscape photo) go to side by side.
            return sideScore >= stackedScore - 0.0001 ? .sideBySide : .stacked
        }
    }

    /// Orientation of a full 15×20 cm print: landscape photos fill the sheet horizontally
    /// (20×15 cm), everything else vertically (15×20 cm).
    static func fullSheetLayout(for photo: Photo) -> SheetLayout {
        photo.effectiveAspect > 1.0 ? .fullLandscape : .fullPortrait
    }

    /// Fraction of the photo that is usable for a given cell shape (1 = perfect match).
    static func fitScore(photoAspect: CGFloat, cellAspect: CGFloat) -> CGFloat {
        let ratio = photoAspect / cellAspect
        return ratio >= 1 ? 1 / ratio : ratio
    }
}

// MARK: - Print pages (what the printer actually prints and cuts)

/// Layout of one physical page sent to the printer.
/// The CY-02 cuts the roll after every page, so each 10×15 cm photo travels as its own
/// 4×6″ page and the printer itself performs the cut between photos.
enum PrintPageLayout: String {
    /// One portrait 10×15 cm photo = 4×6″ page (vertical).
    case photoPortrait
    /// One landscape 15×10 cm photo = 6×4″ page (horizontal).
    case photoLandscape
    /// One photo filling the whole sheet, printed as 15×20 cm (6×8″).
    case fullPortrait
    /// One photo filling the whole sheet, printed as 20×15 cm (8×6″).
    case fullLandscape

    /// Size of the page in inches, the way the photo should be viewed.
    var uprightSizeInches: CGSize {
        switch self {
        case .photoPortrait: return CGSize(width: 4, height: 6)
        case .photoLandscape: return CGSize(width: 6, height: 4)
        case .fullPortrait: return CGSize(width: 6, height: 8)
        case .fullLandscape: return CGSize(width: 8, height: 6)
        }
    }

    var isLandscape: Bool {
        uprightSizeInches.width > uprightSizeInches.height
    }

    /// True for a full 15×20 cm photo (6×8″ page); false for an individual 10×15 cm photo (4×6″ page).
    var isFullSheet: Bool {
        self == .fullPortrait || self == .fullLandscape
    }

    var summary: String {
        switch self {
        case .photoPortrait: return "10×15 cm (vertical)"
        case .photoLandscape: return "15×10 cm (horizontal)"
        case .fullPortrait: return "15×20 cm (vertical)"
        case .fullLandscape: return "20×15 cm (horizontal)"
        }
    }
}

/// One physical page printed by the printer and cut automatically afterwards.
struct PrintPage: Identifiable {
    let id: String
    /// Virtual 15×20 cm sheet (pair) this photo belongs to.
    let sheetIndex: Int
    let layout: PrintPageLayout
    let photo: Photo
}

enum PrintPageBuilder {
    /// Expands the virtual 15×20 cm sheets into the individual pages sent to the printer:
    /// - two-up sheets (`sideBySide`, `stacked`) → one 4×6″ / 6×4″ page per photo, so the printer
    ///   cuts each 10×15 cm photo individually (the two pages use 8″ of roll together);
    /// - full sheets (`fullPortrait`, `fullLandscape`) → one 6×8″ / 8×6″ page per photo.
    /// Blank halves produce no page; a duplicated photo produces a second page (a second copy).
    static func pages(from sheets: [Sheet]) -> [PrintPage] {
        var pages: [PrintPage] = []
        for sheet in sheets {
            for (position, photo) in sheet.cells.enumerated() {
                guard let photo else { continue }
                let layout: PrintPageLayout
                switch sheet.layout {
                case .sideBySide: layout = .photoPortrait
                case .stacked: layout = .photoLandscape
                case .fullPortrait: layout = .fullPortrait
                case .fullLandscape: layout = .fullLandscape
                }
                let id = "\(sheet.index)|\(layout.rawValue)|\(position)|\(photo.id.uuidString)|\(photo.rotation)"
                pages.append(PrintPage(id: id, sheetIndex: sheet.index, layout: layout, photo: photo))
            }
        }
        return pages
    }
}
