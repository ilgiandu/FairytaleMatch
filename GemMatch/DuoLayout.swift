import SwiftUI

/// Places hub content for iPhone Duo.
///
/// Readable columns stay a comfortable width on the inner display.
/// When the hinge is active, content moves into the larger pane so it does not sit on the fold.
struct DuoColumn: ViewModifier {
    enum Style {
        case passthrough
        case readable(maxWidth: CGFloat)
        case dodgeFold
    }

    var style: Style

    func body(content: Content) -> some View {
        switch style {
        case .passthrough:
            content
        case .readable(let maxWidth):
            DuoPlaced(maxWidth: maxWidth) { content }
        case .dodgeFold:
            DuoPlaced(maxWidth: nil) { content }
        }
    }
}

extension View {
    func duoColumn(_ style: DuoColumn.Style) -> some View {
        modifier(DuoColumn(style: style))
    }
}

/// Shows a card at its natural height, and scrolls it only when the display is too short.
struct FittingCard<Content: View>: View {
    var maxWidth: CGFloat = 360
    @ViewBuilder var content: () -> Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content()
            ScrollView(showsIndicators: false) {
                content()
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: maxWidth)
    }
}

private struct DuoPlaced<Content: View>: View {
    var maxWidth: CGFloat?
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let placement = DuoPlacement.resolve(in: geo, maxWidth: maxWidth)
            content()
                .frame(width: placement.width, height: geo.size.height, alignment: .top)
                .offset(x: placement.originX)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
        }
    }
}

private struct DuoPlacement {
    var originX: CGFloat
    var width: CGFloat

    static func resolve(in geo: GeometryProxy, maxWidth: CGFloat?) -> DuoPlacement {
        let pane = verticalFoldPane(in: geo) ?? CGRect(origin: .zero, size: geo.size)
        let available = max(0, pane.width)
        let width = min(available, maxWidth ?? available)
        let origin = pane.minX + max(0, (available - width) / 2)
        return DuoPlacement(originX: origin, width: width)
    }

    /// The larger side of an active vertical hinge, in this view's coordinates.
    private static func verticalFoldPane(in geo: GeometryProxy) -> CGRect? {
        guard #available(iOS 27.1, *) else { return nil }
        let folds = geo.reservedRegions(kind: .division).filter { region in
            let frame = region.frame
            return frame.width > 0
                && frame.width < frame.height
                && frame.minX >= -1
                && frame.maxX <= geo.size.width + 1
        }
        guard let fold = folds.max(by: { $0.frame.height < $1.frame.height }) else { return nil }

        let margins = fold.margins
        let bandMinX = fold.frame.minX - margins.leading
        let bandMaxX = fold.frame.maxX + margins.trailing
        let left = CGRect(x: 0, y: 0, width: max(0, bandMinX), height: geo.size.height)
        let right = CGRect(
            x: min(geo.size.width, bandMaxX),
            y: 0,
            width: max(0, geo.size.width - bandMaxX),
            height: geo.size.height
        )
        let pane = left.width >= right.width ? left : right
        guard pane.width >= 160 else { return nil }
        return pane
    }
}

enum DuoPlaySpace {
    static func hasActiveDivision(_ geo: GeometryProxy) -> Bool {
        guard #available(iOS 27.1, *) else { return false }
        return !geo.reservedRegions(kind: .division).isEmpty
    }
}
