import SwiftUI

/// Pose families for the chapter map.
enum ChapterPoseFamily: String, Equatable {
    case compactPortrait
    case largePortrait
    case compactLandscape
    case largeLandscape
}

/// Where the chapter zigzag sits on each canvas.
enum ChapterPlacement: Equatable {
    /// Classic portrait, Duo closed, and classic landscape: one scrolling zigzag.
    case scrollingZigzag
    /// Duo open portrait and iPad portrait: the same zigzag on the wide canvas.
    case wideZigzag
    /// Duo open landscape and iPad landscape: the same zigzag, still scrolling.
    case landscapeZigzag
    /// Duo fold: ContentView already dodges the hinge; keep one zigzag in the usable pane.
    case hingePane
}

/// Declared measurements for each chapter-map pose.
struct ChapterPoseMetrics: Equatable {
    var family: ChapterPoseFamily
    var canvas: CGSize
    var headerPaddingLeading: CGFloat
    var headerPaddingTrailing: CGFloat
    var pathPaddingLeading: CGFloat
    var pathPaddingTrailing: CGFloat
    var headerTitleSize: CGFloat
    var chevron: CGFloat
    var nodeLock: CGFloat
    var bannerLock: CGFloat
    var sealVisibleSide: CGFloat
    var starsHeader: CGFloat
    var starsNode: CGFloat
    var nodeStep: CGFloat
    var trailLineWidth: CGFloat
    var compactChrome: Bool
}

enum ChapterChrome {
    static let gold = Color(red: 0.86, green: 0.70, blue: 0.32)
    static let ivory = Color(red: 0.98, green: 0.96, blue: 0.90)
    static let night = Color(red: 0.063, green: 0.114, blue: 0.259)
    static let nightDeep = Color(red: 0.039, green: 0.078, blue: 0.188)
    static let frameWidth: CGFloat = 2
    static let plaqueCorner: CGFloat = 14
    static let bannerCorner: CGFloat = 22
}

enum ChapterIconAsset {
    static let lock = "IconLock"

    static let screen: [String] = [
        lock,
        StorybookIconAsset.chevron,
        StorybookIconAsset.sealCheck,
        StorybookIconAsset.stars
    ]
}

enum ChapterLayout {
    /// IconSealCheck artwork occupies about 44% of its square canvas.
    static let sealArtworkFill: CGFloat = 0.44
    /// Visible seal size on the medallion, matching the Impostazioni language seal.
    static let sealVisibleSide: CGFloat = 30
    static var sealDrawnSide: CGFloat { sealVisibleSide / sealArtworkFill }

    /// Current chapter-map geometry, shared by both stories.
    static let nodeStep: CGFloat = 168
    static let amplitudeCap: CGFloat = 104
    static let amplitudeFactor: CGFloat = 0.28
    static let emblemRadius: CGFloat = 50
    static let plaqueSideGap: CGFloat = 10
    static let plaqueMinWidth: CGFloat = 108
    static let plaqueMaxWidth: CGFloat = 156
    static let trailBeads: CGFloat = 22
    static let sealOffset: CGFloat = 34

    /// Extra trailing inset so the Duo side menu stays clear of stars and plaques.
    static let duoSideMenuTrailing: CGFloat = 36

    static func family(for canvas: CGSize) -> ChapterPoseFamily {
        let landscape = canvas.width > canvas.height + 24
        if landscape {
            return canvas.height < 500 ? .compactLandscape : .largeLandscape
        }
        return canvas.width >= 640 ? .largePortrait : .compactPortrait
    }

    static func placement(for canvas: CGSize, verticalHinge: Bool, horizontalHinge: Bool) -> ChapterPlacement {
        if verticalHinge || horizontalHinge {
            return .hingePane
        }
        switch family(for: canvas) {
        case .compactPortrait, .compactLandscape:
            return .scrollingZigzag
        case .largePortrait:
            return .wideZigzag
        case .largeLandscape:
            return .landscapeZigzag
        }
    }

    static func metrics(for canvas: CGSize) -> ChapterPoseMetrics {
        let family = family(for: canvas)
        let headerLeading = headerPadding(family: family)
        let pathLeading = pathPadding(family: family)
        return ChapterPoseMetrics(
            family: family,
            canvas: canvas,
            headerPaddingLeading: headerLeading,
            headerPaddingTrailing: trailingPadding(base: headerLeading, canvas: canvas),
            pathPaddingLeading: pathLeading,
            pathPaddingTrailing: trailingPadding(base: pathLeading, canvas: canvas),
            headerTitleSize: 26,
            chevron: family == .compactPortrait || family == .compactLandscape ? 26 : 28,
            nodeLock: family == .compactPortrait || family == .compactLandscape ? 28 : 32,
            bannerLock: family == .compactPortrait || family == .compactLandscape ? 32 : 36,
            sealVisibleSide: sealVisibleSide,
            starsHeader: StorybookIconMetrics.stars,
            starsNode: StorybookIconMetrics.stars,
            nodeStep: nodeStep,
            trailLineWidth: 4,
            compactChrome: family == .compactPortrait || family == .compactLandscape
        )
    }

    /// Fit the same zigzag into a Duo pane after the hinge dodge.
    static func fitted(_ screen: ChapterPoseMetrics, to pane: CGSize) -> ChapterPoseMetrics {
        var next = screen
        next.canvas = pane
        let headerPad = pane.width < 420 ? min(screen.headerPaddingLeading, 16) : screen.headerPaddingLeading
        let pathPad = pane.width < 420 ? min(screen.pathPaddingLeading, 10) : screen.pathPaddingLeading
        next.headerPaddingLeading = headerPad
        next.headerPaddingTrailing = headerPad
        next.pathPaddingLeading = pathPad
        next.pathPaddingTrailing = pathPad
        return next
    }

    static func headerPadding(family: ChapterPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 20
        case .largePortrait, .largeLandscape:
            return 24
        }
    }

    static func pathPadding(family: ChapterPoseFamily) -> CGFloat {
        12
    }

    static func trailingPadding(base: CGFloat, canvas: CGSize) -> CGFloat {
        if canvas.width >= 700 {
            return max(base, duoSideMenuTrailing)
        }
        return base
    }

    static func amplitude(forPathWidth width: CGFloat) -> CGFloat {
        min(amplitudeCap, width * amplitudeFactor)
    }

    static func plaqueWidth(pathBias: CGFloat, anchorBias: CGFloat) -> CGFloat {
        let maxHalf = abs(anchorBias - pathBias) - emblemRadius - plaqueSideGap
        return min(plaqueMaxWidth, max(plaqueMinWidth, maxHalf * 2))
    }
}
