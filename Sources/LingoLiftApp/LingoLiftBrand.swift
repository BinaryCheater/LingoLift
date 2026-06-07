import AppKit
import SwiftUI

enum LingoLiftBrandAsset {
    static let menuBarTemplateName = "LingoLiftMenuBarTemplate"
    static let menuBarPointSize = NSSize(width: 18, height: 18)

    static func menuBarTemplateImage() -> NSImage? {
        menuBarTemplateImage(bundle: .main) ?? menuBarTemplateImage(bundle: .module)
    }

    static func menuBarTemplateImage(bundle: Bundle) -> NSImage? {
        guard let image = bundle.image(forResource: menuBarTemplateName) else {
            return nil
        }
        image.isTemplate = true
        image.size = menuBarPointSize
        return image
    }
}

enum LingoLiftGlyphMetrics {
    static let canvasSize: CGFloat = 36
    static let stemRect = CGRect(x: 8, y: 6, width: 6, height: 28)
    static let footRect = CGRect(x: 8, y: 29, width: 20, height: 5)
    static let textLineRects = [
        CGRect(x: 18, y: 8, width: 11, height: 4),
        CGRect(x: 18, y: 15, width: 10, height: 4),
        CGRect(x: 18, y: 22, width: 7, height: 4)
    ]
}

struct LingoLiftGlyph: View {
    var body: some View {
        Canvas { context, size in
            let markSize = min(size.width, size.height)
            let scale = markSize / LingoLiftGlyphMetrics.canvasSize
            let origin = CGPoint(
                x: (size.width - markSize) / 2,
                y: (size.height - markSize) / 2
            )

            context.translateBy(x: origin.x, y: origin.y)
            context.scaleBy(x: scale, y: scale)

            fillRoundedRect(LingoLiftGlyphMetrics.stemRect, radius: 3, in: &context)
            fillRoundedRect(LingoLiftGlyphMetrics.footRect, radius: 2.5, in: &context)
            for rect in LingoLiftGlyphMetrics.textLineRects {
                fillRoundedRect(rect, radius: 2, in: &context)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func fillRoundedRect(_ rect: CGRect, radius: CGFloat, in context: inout GraphicsContext) {
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .foreground)
    }
}
