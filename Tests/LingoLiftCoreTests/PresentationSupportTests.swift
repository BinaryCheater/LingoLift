import Foundation
import Testing
@testable import LingoLiftCore

struct PresentationSupportTests {
    @Test func providerSetupStatusRequiresModelAndAPIKeyUnlessOptional() {
        var config = ProviderConfiguration(
            name: "Custom",
            baseURL: URL(string: "https://example.com/v1/chat/completions")!,
            apiKey: "",
            model: "",
            timeout: 45,
            temperature: 0.3,
            capabilities: .init(
                supportsStrictJSONSchema: false,
                supportsJSONObjectMode: true,
                supportsExtraBody: true,
                requiresAPIKey: true
            )
        )

        #expect(config.setupStatus == .missingModelAndAPIKey)

        config.model = "qwen-plus"
        #expect(config.setupStatus == .missingAPIKey)

        config.apiKey = "placeholder-provider-credential"
        #expect(config.setupStatus == .ready)

        config.apiKey = ""
        config.capabilities.requiresAPIKey = false
        #expect(config.setupStatus == .ready)
    }

    @Test func inputSourcePolicyOnlyAllowsReplacementForRealSelection() {
        #expect(CapturedInputPolicy.canReplace(source: "selection"))
        #expect(!CapturedInputPolicy.canReplace(source: "clipboard"))
        #expect(!CapturedInputPolicy.canReplace(source: "manual"))
        #expect(!CapturedInputPolicy.canReplace(source: "auto"))
    }

    @Test func favoriteArchiveSummaryCollectsSortedUniqueTagsAndCountsPatterns() {
        let items = [
            FavoriteItem(
                sourceText: "a",
                resultText: "A",
                pattern: .express,
                noteType: "candidate",
                explanation: "",
                tags: ["paper", "phrase"],
                sourceApp: nil
            ),
            FavoriteItem(
                sourceText: "b",
                resultText: "B",
                pattern: .teachTranslate,
                noteType: "phrase",
                explanation: "",
                tags: ["phrase", "syntax"],
                sourceApp: nil
            ),
            FavoriteItem(
                sourceText: "c",
                resultText: "C",
                pattern: .express,
                noteType: "candidate",
                explanation: "",
                tags: [],
                sourceApp: nil
            )
        ]

        let summary = FavoriteArchiveSummary(items: items)

        #expect(summary.totalCount == 3)
        #expect(summary.uniqueTags == ["paper", "phrase", "syntax"])
        #expect(summary.count(for: .express) == 2)
        #expect(summary.count(for: .teachTranslate) == 1)
    }

    @Test func assistantPanelLayoutUsesCompactDefaultsAndClampsContentHeight() {
        let layout = AssistantPanelLayout.default

        #expect(layout.defaultSize.width == 540)
        #expect(layout.defaultSize.height == 360)
        #expect(layout.minimumSize.width == 420)
        #expect(layout.minimumSize.height == 300)
        #expect(layout.screenEdgeInset == 24)
        #expect(layout.resizeTolerance == 12)
        #expect(layout.clampedHeight(forContentHeight: 300) == 360)
        #expect(layout.clampedHeight(forContentHeight: 900, availableScreenHeight: 1_000) == 900)
    }

    @Test func assistantPanelLayoutUsesCompactTitlebarContentInset() {
        let layout = AssistantPanelLayout.default

        #expect(layout.topControlInset == 30)
    }

    @Test func assistantPanelLayoutAutoExpandsWithinFiniteHeight() {
        let layout = AssistantPanelLayout.default

        #expect(layout.windowHeight(forMeasuredContentHeight: 320, availableScreenHeight: 1_000) == layout.defaultSize.height)
        #expect(layout.windowHeight(forMeasuredContentHeight: 470, availableScreenHeight: 1_000) == 470)
        #expect(layout.windowHeight(forMeasuredContentHeight: 900, availableScreenHeight: 1_000) == 900)
        #expect(layout.windowHeight(forMeasuredContentHeight: 900, availableScreenHeight: 700) == 676)
    }

    @Test func assistantPanelLayoutIgnoresTinyResizeJitter() {
        let layout = AssistantPanelLayout.default

        #expect(!layout.shouldResize(from: 360, to: 366))
        #expect(layout.shouldResize(from: 360, to: 382))
    }

    @Test func assistantPanelLayoutAnchorsResizeToStableTopEdge() {
        let layout = AssistantPanelLayout.default

        #expect(layout.originY(forTopAnchor: 900, targetHeight: 360) == 540)
        #expect(layout.originY(forTopAnchor: 900, targetHeight: 520) == 380)
    }

    @Test func assistantPanelLayoutComputesPreferredHeightFromFixedHeaderAndResult() {
        let layout = AssistantPanelLayout.default

        #expect(layout.preferredPanelHeight(headerHeight: 214, resultContentHeight: 0, hasOutput: false) == 360)
        #expect(layout.preferredPanelHeight(headerHeight: 214, resultContentHeight: 90, hasOutput: true) == 364)
        #expect(layout.preferredPanelHeight(headerHeight: 214, resultContentHeight: 460, hasOutput: true) == 734)
    }

    @Test func assistantPanelTypographyClampsScaleAndComputesReadableSizes() {
        let small = AssistantPanelTypography(scale: 0.5)
        let normal = AssistantPanelTypography(scale: 1.0)
        let large = AssistantPanelTypography(scale: 1.8)

        #expect(small.scale == 0.85)
        #expect(normal.inputFontSize == 20)
        #expect(normal.resultTitleFontSize == 19)
        #expect(normal.bodyFontSize == 14)
        #expect(large.scale == 1.35)
    }
}
