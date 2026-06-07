import Foundation

public enum CapturedInputPolicy {
    public static func canReplace(source: String) -> Bool {
        source == "selection"
    }
}

public struct FavoriteArchiveSummary: Equatable, Sendable {
    public var totalCount: Int
    public var uniqueTags: [String]
    private var patternCounts: [ResultPattern: Int]

    public init(items: [FavoriteItem]) {
        totalCount = items.count
        uniqueTags = Array(Set(items.flatMap(\.tags))).sorted()
        patternCounts = Dictionary(grouping: items, by: \.pattern).mapValues(\.count)
    }

    public func count(for pattern: ResultPattern) -> Int {
        patternCounts[pattern] ?? 0
    }
}

public struct AssistantPanelLayout: Equatable, Sendable {
    public struct Size: Equatable, Sendable {
        public var width: Double
        public var height: Double

        public init(width: Double, height: Double) {
            self.width = width
            self.height = height
        }
    }

    public var defaultSize: Size
    public var minimumSize: Size
    public var screenEdgeInset: Double
    public var topControlInset: Double
    public var resizeTolerance: Double
    public var panelPadding: Double
    public var sectionSpacing: Double

    public init(
        defaultSize: Size,
        minimumSize: Size,
        screenEdgeInset: Double,
        topControlInset: Double,
        resizeTolerance: Double,
        panelPadding: Double,
        sectionSpacing: Double
    ) {
        self.defaultSize = defaultSize
        self.minimumSize = minimumSize
        self.screenEdgeInset = screenEdgeInset
        self.topControlInset = topControlInset
        self.resizeTolerance = resizeTolerance
        self.panelPadding = panelPadding
        self.sectionSpacing = sectionSpacing
    }

    public static let `default` = AssistantPanelLayout(
        defaultSize: .init(width: 540, height: 360),
        minimumSize: .init(width: 420, height: 300),
        screenEdgeInset: 24,
        topControlInset: 30,
        resizeTolerance: 12,
        panelPadding: 10,
        sectionSpacing: 10
    )

    public func clampedHeight(forContentHeight contentHeight: Double) -> Double {
        max(contentHeight, defaultSize.height)
    }

    public func clampedHeight(forContentHeight contentHeight: Double, availableScreenHeight: Double) -> Double {
        let maximumHeight = max(minimumSize.height, availableScreenHeight - screenEdgeInset)
        return min(clampedHeight(forContentHeight: contentHeight), maximumHeight)
    }

    public func windowHeight(forMeasuredContentHeight measuredContentHeight: Double) -> Double {
        clampedHeight(forContentHeight: measuredContentHeight.rounded(.up))
    }

    public func windowHeight(forMeasuredContentHeight measuredContentHeight: Double, availableScreenHeight: Double) -> Double {
        clampedHeight(
            forContentHeight: measuredContentHeight.rounded(.up),
            availableScreenHeight: availableScreenHeight
        )
    }

    public func shouldResize(from currentHeight: Double, to targetHeight: Double) -> Bool {
        abs(currentHeight - targetHeight) > resizeTolerance
    }

    public func originY(forTopAnchor topAnchor: Double, targetHeight: Double) -> Double {
        topAnchor - targetHeight
    }

    public func preferredPanelHeight(headerHeight: Double, resultContentHeight: Double, hasOutput: Bool) -> Double {
        let fixedChrome = topControlInset + panelPadding * 2
        let resultHeight = hasOutput ? sectionSpacing + resultContentHeight : 0
        return clampedHeight(forContentHeight: fixedChrome + headerHeight + resultHeight)
    }
}

public struct AssistantPanelTypography: Equatable, Sendable {
    public var scale: Double

    public init(scale: Double) {
        self.scale = min(max(scale, 0.85), 1.35)
    }

    public var inputFontSize: Double { 20 * scale }
    public var resultTitleFontSize: Double { 19 * scale }
    public var bodyFontSize: Double { 14 * scale }
    public var captionFontSize: Double { 12 * scale }
}
