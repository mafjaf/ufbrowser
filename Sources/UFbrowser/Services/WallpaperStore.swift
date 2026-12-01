import Foundation
import AppKit
import UniformTypeIdentifiers

enum WallpaperStoreError: LocalizedError {
    case unreadableImage
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .unreadableImage:
            return L10n.tr("The selected file could not be read as an image.")
        case .encodingFailed:
            return L10n.tr("The wallpaper could not be prepared.")
        }
    }
}

enum WallpaperStore {
    static var directory: URL {
        let dir = JSONFile.supportDirectory.appendingPathComponent("wallpapers", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func importImage(from url: URL) throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let image = NSImage(contentsOf: url), image.size.width > 0, image.size.height > 0 else {
            throw WallpaperStoreError.unreadableImage
        }

        let pixelSize = sourcePixelSize(of: image)
        let maxDimension: CGFloat = 5120
        let scale = min(1, maxDimension / max(pixelSize.width, pixelSize.height))
        let fileExtension = url.pathExtension.lowercased()

        if scale >= 1, ["jpg", "jpeg", "png", "heic", "heif"].contains(fileExtension) {
            let destination = directory.appendingPathComponent("wallpaper-\(UUID().uuidString).\(fileExtension)")
            try FileManager.default.copyItem(at: url, to: destination)
            return destination.path
        }

        let targetSize = NSSize(
            width: max(1, (pixelSize.width * scale).rounded()),
            height: max(1, (pixelSize.height * scale).rounded())
        )

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(targetSize.width),
            pixelsHigh: Int(targetSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw WallpaperStoreError.encodingFailed
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(
            in: NSRect(origin: .zero, size: targetSize),
            from: NSRect(origin: .zero, size: image.size),
            operation: .copy,
            fraction: 1
        )
        NSGraphicsContext.restoreGraphicsState()

        guard let data = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9]) else {
            throw WallpaperStoreError.encodingFailed
        }

        let destination = directory.appendingPathComponent("wallpaper-\(UUID().uuidString).jpg")
        try data.write(to: destination, options: .atomic)
        return destination.path
    }

    static func remove(at path: String) {
        guard !path.isEmpty else { return }
        try? FileManager.default.removeItem(atPath: path)
    }

    static func image(at path: String) -> NSImage? {
        guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else { return nil }
        return NSImage(contentsOfFile: path)
    }

    static func averageLuminance(at path: String) -> Double? {
        guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else { return nil }
        guard let image = NSImage(contentsOfFile: path), image.size.width > 0, image.size.height > 0 else {
            return nil
        }

        let width = 16
        let height = 16
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return nil
        }

        let cropWidth = image.size.width * 0.6
        let cropHeight = image.size.height * 0.6
        let crop = NSRect(
            x: (image.size.width - cropWidth) / 2,
            y: (image.size.height - cropHeight) / 2,
            width: cropWidth,
            height: cropHeight
        )

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(
            in: NSRect(x: 0, y: 0, width: width, height: height),
            from: crop,
            operation: .copy,
            fraction: 1
        )
        NSGraphicsContext.restoreGraphicsState()

        guard let data = rep.bitmapData else { return nil }
        var total = 0.0
        let count = width * height
        for index in 0..<count {
            let offset = index * 4
            let red = Double(data[offset]) / 255.0
            let green = Double(data[offset + 1]) / 255.0
            let blue = Double(data[offset + 2]) / 255.0
            total += 0.2126 * red + 0.7152 * green + 0.0722 * blue
        }
        return total / Double(count)
    }

    static func displayName(for path: String) -> String {
        guard !path.isEmpty else { return L10n.tr("None") }
        return URL(fileURLWithPath: path).lastPathComponent
    }

    private static func sourcePixelSize(of image: NSImage) -> NSSize {
        if let rep = image.representations.first, rep.pixelsWide > 0, rep.pixelsHigh > 0 {
            return NSSize(width: rep.pixelsWide, height: rep.pixelsHigh)
        }
        return image.size
    }
}
