import SwiftUI

/// Pose families for the level map.
enum LevelPoseFamily: String, Equatable {
    case compactPortrait
    case largePortrait
    case compactLandscape
    case largeLandscape
}

/// Where the level zigzag sits on each canvas.
enum LevelPlacement: Equatable {
    /// Classic portrait, Duo closed, and classic landscape: one scrolling zigzag.
    case scrollingZigzag
    /// Duo open portrait and iPad portrait: the same zigzag on the wide canvas.
    case wideZigzag
    /// Duo open landscape and iPad landscape: the same zigzag, still scrolling.
    case landscapeZigzag
    /// Duo fold: ContentView already dodges the hinge; keep one zigzag in the usable pane.
    case hingePane
}

/// Declared measurements for each level-map pose.
struct LevelPoseMetrics: Equatable {
    var family: LevelPoseFamily
    var canvas: CGSize
    var headerPaddingLeading: CGFloat
    var headerPaddingTrailing: CGFloat
    var pathPaddingLeading: CGFloat
    var pathPaddingTrailing: CGFloat
    var headerTitleSize: CGFloat
    var capLabelSize: CGFloat
    var chevron: CGFloat
    var storyIcon: CGFloat
    var nodeLock: CGFloat
    var starsHeader: CGFloat
    var nodeStar: CGFloat
    var nodeStep: CGFloat
    var trailLineWidth: CGFloat
    var trailBeads: CGFloat
    var compactChrome: Bool
}

enum LevelChrome {
    static let gold = Color(red: 0.86, green: 0.70, blue: 0.32)
    static let ivory = Color(red: 0.98, green: 0.96, blue: 0.90)
    static let night = Color(red: 0.063, green: 0.114, blue: 0.259)
    static let nightDeep = Color(red: 0.039, green: 0.078, blue: 0.188)
    static let frameWidth: CGFloat = 2
}

enum LevelIconAsset {
    static let lock = "IconLock"
    static let story = StorybookIconAsset.adventures

    static let screen: [String] = [
        lock,
        story,
        StorybookIconAsset.chevron,
        StorybookIconAsset.stars
    ]
}

enum LevelLayout {
    /// Current level-map geometry, shared by both stories.
    static let nodeStep: CGFloat = 112
    static let amplitudeCap: CGFloat = 104
    static let amplitudeFactor: CGFloat = 0.28
    static let trailBeads: CGFloat = 16
    static let trailLineWidth: CGFloat = 4
    static let plateSide: CGFloat = 78

    /// Extra trailing inset so the Duo side menu stays clear of lives and the story button.
    static let duoSideMenuTrailing: CGFloat = 36

    static func family(for canvas: CGSize) -> LevelPoseFamily {
        let landscape = canvas.width > canvas.height + 24
        if landscape {
            return canvas.height < 500 ? .compactLandscape : .largeLandscape
        }
        return canvas.width >= 640 ? .largePortrait : .compactPortrait
    }

    static func placement(for canvas: CGSize, verticalHinge: Bool, horizontalHinge: Bool) -> LevelPlacement {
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

    static func metrics(for canvas: CGSize) -> LevelPoseMetrics {
        let family = family(for: canvas)
        let headerLeading = headerPadding(family: family)
        let pathLeading = pathPadding(family: family)
        let compact = family == .compactPortrait || family == .compactLandscape
        return LevelPoseMetrics(
            family: family,
            canvas: canvas,
            headerPaddingLeading: headerLeading,
            headerPaddingTrailing: trailingPadding(base: headerLeading, canvas: canvas),
            pathPaddingLeading: pathLeading,
            pathPaddingTrailing: trailingPadding(base: pathLeading, canvas: canvas),
            headerTitleSize: 24,
            capLabelSize: 12,
            chevron: compact ? 26 : 28,
            storyIcon: compact ? 26 : 28,
            nodeLock: compact ? 28 : 32,
            starsHeader: StorybookIconMetrics.stars,
            nodeStar: 12,
            nodeStep: nodeStep,
            trailLineWidth: trailLineWidth,
            trailBeads: trailBeads,
            compactChrome: compact
        )
    }

    /// Fit the same zigzag into a Duo pane after the hinge dodge.
    static func fitted(_ screen: LevelPoseMetrics, to pane: CGSize) -> LevelPoseMetrics {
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

    static func headerPadding(family: LevelPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 20
        case .largePortrait, .largeLandscape:
            return 24
        }
    }

    static func pathPadding(family: LevelPoseFamily) -> CGFloat {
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
}
