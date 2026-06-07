import AppKit
import Testing
@testable import LingoLiftApp

struct LingoLiftBrandAssetTests {
    @Test func menuBarTemplateImageLoadsAsTemplate() throws {
        let image = try #require(LingoLiftBrandAsset.menuBarTemplateImage())

        #expect(image.isTemplate)
        #expect(image.size.width == 18)
        #expect(image.size.height == 18)
    }

    @Test func appGlyphKeepsTextLinesClearOfLFoot() {
        #expect(LingoLiftGlyphMetrics.textLineRects.map(\.maxY).max()! < LingoLiftGlyphMetrics.footRect.minY)
    }
}
