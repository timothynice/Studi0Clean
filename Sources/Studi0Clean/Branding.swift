import AppKit
import Foundation

enum AppBrand {
    static let displayName = "Studi0Clean"
    static let binaryName = "Studi0Clean"
    static let bundleIdentifier = "com.studi0clean.app"
    static let statusTint = NSColor(
        calibratedRed: 1,
        green: 250.0 / 255.0,
        blue: 122.0 / 255.0,
        alpha: 1
    )
}

enum BrandStatusIcon {
    static func statusItem(isDirty: Bool) -> NSImage {
        let assetName = isDirty ? "trash-x" : "clean"
        if let image = StatusIconAsset.makeTintedImage(
            named: assetName,
            extension: "svg",
            size: NSSize(width: 18, height: 18),
            tint: AppBrand.statusTint
        ) {
            return image
        }

        return fallbackStatusItem(isDirty: isDirty)
    }

    private static func fallbackStatusItem(isDirty: Bool) -> NSImage {
        let symbolName = isDirty ? "trash.slash" : "sparkles"
        let source = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: AppBrand.displayName
        ) ?? NSImage(size: NSSize(width: 18, height: 18))

        let tinted = NSImage(size: NSSize(width: 18, height: 18))
        tinted.lockFocus()
        let rect = NSRect(origin: .zero, size: tinted.size)
        source.draw(in: rect)
        AppBrand.statusTint.setFill()
        rect.fill(using: .sourceAtop)
        tinted.unlockFocus()
        tinted.isTemplate = false
        tinted.size = NSSize(width: 18, height: 18)
        return tinted
    }
}

private enum StatusIconAsset {
    static func makeTintedImage(
        named resourceName: String,
        extension resourceExtension: String,
        size: NSSize,
        tint: NSColor
    ) -> NSImage? {
        guard
            let url = Bundle.module.url(forResource: resourceName, withExtension: resourceExtension),
            let sourceImage = NSImage(contentsOf: url)
        else {
            return nil
        }

        let image = NSImage(size: size)
        image.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        let rect = NSRect(origin: .zero, size: size)
        sourceImage.draw(in: rect)
        tint.setFill()
        rect.fill(using: .sourceAtop)
        image.unlockFocus()
        image.isTemplate = false
        image.size = size
        return image
    }
}
