import Foundation
import CoreGraphics

// MARK: - Sheet geometry

/// How the two 10×15 cm photos are arranged on one 15×20 cm (6×8″) sheet.
enum SheetLayout: String, Codable {
    /// Two portrait 10×15 cm photos side by side → the 6×8″ sheet is used in landscape (8×6″).
    case sideBySide
    /// Two landscape 15×10 cm photos stacked → the 6×8″ sheet is used in portrait (6×8″).
    case stacked

    /// Size of the sheet the way the user looks at it, in inches.
    var uprightSizeInches: CGSize {
        switch self {
        case .sideBySide: return CGSize(width: 8, height: 6)
        case .stacked: return CGSize(width: 6, height: 8)
        }
    }

    /// Size of each photo cell, in inches.
    var cellSizeInches: CGSize {
        switch self {
        case .sideBySide: return CGSize(width: 4, height: 6)
        case .stacked: return CGSize(width: 6, height: 4)
        }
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
        case .sideBySide: return "15×20 cm na horizontal · 2 fotos 10×15 cm"
        case .stacked: return "15×20 cm na vertical · 2 fotos 15×10 cm"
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
    case automatic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sideBySide: return "Lado a lado"
        case .stacked: return "Empilhadas"
        case .automatic: return "Automático"
        }
    }

    var symbolName: String {
        switch self {
        case .sideBySide: return "rectangle.split.2x1"
        case .stacked: return "rectangle.split.1x2"
        case .automatic: return "wand.and.stars"
        }
    }

    var explanation: String {
        switch self {
        case .sideBySide:
            return "Cada folha leva duas fotos verticais (10×15 cm) lado a lado. Ideal para fotografias na vertical."
        case .stacked:
            return "Cada folha leva duas fotos horizontais (15×10 cm) empilhadas. Ideal para fotografias na horizontal."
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

/// One physical 15×20 cm sheet holding up to two 10×15 cm photos.
struct Sheet: Identifiable {
    /// 1-based sheet number.
    let index: Int
    let layout: SheetLayout
    /// Always two entries: [left, right] for side-by-side, [top, bottom] for stacked.
    /// `nil` means the second half is intentionally left blank.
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

    var hasBlankCell: Bool { cells.contains(where: { $0 == nil }) }
}

// MARK: - Sheet builder

enum SheetBuilder {
    /// Pairs photos in order and lays them out two per 15×20 cm sheet.
    static func sheets(photos: [Photo], mode: LayoutMode, duplicateLast: Bool) -> [Sheet] {
        guard !photos.isEmpty else { return [] }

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

    /// Fraction of the photo that is usable for a given cell shape (1 = perfect match).
    static func fitScore(photoAspect: CGFloat, cellAspect: CGFloat) -> CGFloat {
        let ratio = photoAspect / cellAspect
        return ratio >= 1 ? 1 / ratio : ratio
    }
}
