import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Loads photos with their EXIF orientation applied and keeps a small cache of
/// full-resolution images for printing and export.
enum PhotoLoader {

    // MARK: Supported types

    static let supportedExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "bmp", "gif", "jp2", "webp"
    ]

    static var panelContentTypes: [UTType] {
        var types: [UTType] = [.jpeg, .png, .heic, .heif, .tiff, .bmp, .gif]
        if let webp = UTType(filenameExtension: "webp") { types.append(webp) }
        if let jp2 = UTType(filenameExtension: "jp2") { types.append(jp2) }
        return types
    }

    static func isSupported(_ url: URL) -> Bool {
        supportedExtensions.contains(url.pathExtension.lowercased())
    }

    // MARK: Loading

    struct Loaded {
        let image: CGImage
        /// Oriented pixel size of the original file.
        let pixelSize: CGSize
    }

    /// Loads an image from disk, downsampled so its longest side is at most `maxPixel`
    /// (never upscaled), with the EXIF orientation baked in.
    static func load(url: URL, maxPixel: Int) -> Loaded? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions as CFDictionary),
              CGImageSourceGetCount(source) > 0 else { return nil }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let rawWidth = (properties?[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue ?? 0
        let rawHeight = (properties?[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue ?? 0
        let orientation = (properties?[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
        var pixelSize = CGSize(width: rawWidth, height: rawHeight)
        if (5...8).contains(orientation) {
            pixelSize = CGSize(width: rawHeight, height: rawWidth)
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }

        if pixelSize.width < 1 || pixelSize.height < 1 {
            pixelSize = CGSize(width: image.width, height: image.height)
        }
        return Loaded(image: image, pixelSize: pixelSize)
    }

    /// Builds a `Photo` from a file: full pixel dimensions, a preview (≤ 1200 px) and a thumbnail.
    static func makePhoto(url: URL) -> Photo? {
        guard let loaded = load(url: url, maxPixel: 1200) else { return nil }
        let thumbnail = downsample(image: loaded.image, maxPixel: 360) ?? loaded.image
        return Photo(
            id: UUID(),
            url: url,
            name: url.lastPathComponent,
            baseSize: loaded.pixelSize,
            rotation: 0,
            preview: loaded.image,
            thumbnail: thumbnail
        )
    }

    /// Creates a smaller copy of an image (aspect ratio preserved, never upscaled).
    static func downsample(image: CGImage, maxPixel: Int) -> CGImage? {
        let longest = max(image.width, image.height)
        guard longest > 0 else { return nil }
        let scale = min(1, CGFloat(maxPixel) / CGFloat(longest))
        if scale >= 1 { return image }
        let width = max(1, Int((CGFloat(image.width) * scale).rounded()))
        let height = max(1, Int((CGFloat(image.height) * scale).rounded()))
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()
    }

    // MARK: Full resolution cache (printing / export)

    private static let cache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.countLimit = 10
        cache.totalCostLimit = 640 * 1024 * 1024
        return cache
    }()

    /// Returns the EXIF-oriented full image for printing, downsampled to `maxPixel` on the long side.
    static func fullImage(for photo: Photo, maxPixel: Int = PaperMetrics.maxSourcePixel) -> CGImage? {
        let key = "\(photo.url.standardizedFileURL.path)|\(maxPixel)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = load(url: photo.url, maxPixel: maxPixel)?.image else { return nil }
        let cost = image.bytesPerRow * image.height
        cache.setObject(image, forKey: key, cost: cost)
        return image
    }

    static func clearCache() {
        cache.removeAllObjects()
    }
}
