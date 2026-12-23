import SwiftUI

/// Places hub content for iPhone Duo.
///
/// Hub screens use the available pane. Readable columns stay a comfortable
/// width only where long text needs it. When the hinge is active, content
/// moves into a pane so it does not sit on the fold.
struct DuoColumn: ViewModifier {
    enum Style {
        case passthrough
        case hub
        case readable(maxWidth: CGFloat)
        case dodgeFold
    }

    var style: Style

    func body(content: Content) -> some View {
        switch style {
        case .passthrough, .hub:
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

/// Centers an overlay card in the usable pane so it stays off the Duo hinge.
struct DuoOverlayHost<Content: View>: View {
    var maxWidth: CGFloat = 380
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let pane = DuoFoldPanes.resolve(in: geo)?.larger
                ?? CGRect(origin: .zero, size: geo.size)
            let inset: CGFloat = pane.width < 420 ? 12 : 20
            let width = min(maxWidth, max(0, pane.width - inset * 2))
            FittingCard(maxWidth: width) {
                content()
            }
            .padding(.horizontal, inset)
            .frame(width: pane.width, height: pane.height)
            .position(x: pane.midX, y: pane.midY)
        }
    }
}

/// Geometry of the current Duo canvas, including an active hinge.
struct DuoCanvas: Equatable {
    var size: CGSize
    var fold: DuoFoldPanes?

    var isWide: Bool { size.width > size.height + 24 }
    var isShort: Bool { size.height < 700 }
    var isRegularWidth: Bool { size.width >= 700 }
    var usesSplitHub: Bool { isWide && size.width >= 640 }
    var hasVerticalFold: Bool { fold?.axis == .vertical }
    var hasHorizontalFold: Bool { fold?.axis == .horizontal }
    /// Side-by-side panes: landscape split hub, or a vertical hinge.
    var usesTwoColumnLayout: Bool {
        if let fold { return fold.axis == .vertical }
        return usesSplitHub
    }

    static func resolve(in geo: GeometryProxy) -> DuoCanvas {
        DuoCanvas(size: geo.size, fold: DuoFoldPanes.resolve(in: geo))
    }
}

struct DuoFoldPanes: Equatable {
    enum Axis: Equatable {
        case vertical
        case horizontal
    }

    var axis: Axis
    var first: CGRect
    var second: CGRect
    var band: CGRect

    var left: CGRect { first }
    var right: CGRect { second }
    var larger: CGRect {
        let firstArea = first.width * first.height
        let secondArea = second.width * second.height
        return firstArea >= secondArea ? first : second
    }

    static func resolve(in geo: GeometryProxy) -> DuoFoldPanes? {
        guard #available(iOS 27.1, *) else { return nil }
        let regions = geo.reservedRegions(kind: .division).filter { region in
            let frame = region.frame
            return frame.width > 0 && frame.height > 0
        }
        guard let fold = regions.max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }) else {
            return nil
        }

        let frame = fold.frame
        let margins = fold.margins
        if frame.width < frame.height {
            let bandMinX = frame.minX - margins.leading
            let bandMaxX = frame.maxX + margins.trailing
            let first = CGRect(x: 0, y: 0, width: max(0, bandMinX), height: geo.size.height)
            let second = CGRect(
                x: min(geo.size.width, bandMaxX),
                y: 0,
                width: max(0, geo.size.width - bandMaxX),
                height: geo.size.height
            )
            guard first.width >= 160, second.width >= 160 else { return nil }
            return DuoFoldPanes(
                axis: .vertical,
                first: first,
                second: second,
                band: CGRect(
                    x: bandMinX,
                    y: 0,
                    width: max(0, bandMaxX - bandMinX),
                    height: geo.size.height
                )
            )
        }

        let bandMinY = frame.minY - margins.top
        let bandMaxY = frame.maxY + margins.bottom
        let first = CGRect(x: 0, y: 0, width: geo.size.width, height: max(0, bandMinY))
        let second = CGRect(
            x: 0,
            y: min(geo.size.height, bandMaxY),
            width: geo.size.width,
            height: max(0, geo.size.height - bandMaxY)
        )
        guard first.height >= 160, second.height >= 160 else { return nil }
        return DuoFoldPanes(
            axis: .horizontal,
            first: first,
            second: second,
            band: CGRect(
                x: 0,
                y: bandMinY,
                width: geo.size.width,
                height: max(0, bandMaxY - bandMinY)
            )
        )
    }
}

/// Places two blocks of content in the panes beside the hinge.
struct DuoPaneSplit<First: View, Second: View>: View {
    var fold: DuoFoldPanes
    @ViewBuilder var first: () -> First
    @ViewBuilder var second: () -> Second

    var body: some View {
        if fold.axis == .vertical {
            HStack(spacing: 0) {
                first()
                    .frame(width: fold.first.width, height: fold.first.height, alignment: .top)
                Color.clear
                    .frame(width: fold.band.width, height: fold.band.height)
                    .allowsHitTesting(false)
                second()
                    .frame(width: fold.second.width, height: fold.second.height, alignment: .top)
            }
        } else {
            VStack(spacing: 0) {
                first()
                    .frame(width: fold.first.width, height: fold.first.height, alignment: .top)
                Color.clear
                    .frame(width: fold.band.width, height: fold.band.height)
                    .allowsHitTesting(false)
                second()
                    .frame(width: fold.second.width, height: fold.second.height, alignment: .top)
            }
        }
    }
}

private struct DuoPlaced<Content: View>: View {
    var maxWidth: CGFloat?
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let placement = DuoPlacement.resolve(in: geo, maxWidth: maxWidth)
            content()
                .frame(width: placement.width, height: placement.height, alignment: .top)
                .offset(x: placement.originX, y: placement.originY)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
    }
}

private struct DuoPlacement {
    var originX: CGFloat
    var originY: CGFloat
    var width: CGFloat
    var height: CGFloat

    static func resolve(in geo: GeometryProxy, maxWidth: CGFloat?) -> DuoPlacement {
        if let fold = DuoFoldPanes.resolve(in: geo) {
            let pane = fold.larger
            let available = max(0, pane.width)
            let width = min(available, maxWidth ?? available)
            let originX = pane.minX + max(0, (available - width) / 2)
            return DuoPlacement(originX: originX, originY: pane.minY, width: width, height: pane.height)
        }
        let pane = CGRect(origin: .zero, size: geo.size)
        let available = max(0, pane.width)
        let width = min(available, maxWidth ?? available)
        let origin = pane.minX + max(0, (available - width) / 2)
        return DuoPlacement(originX: origin, originY: 0, width: width, height: geo.size.height)
    }
}

enum DuoPlaySpace {
    static func hasActiveDivision(_ geo: GeometryProxy) -> Bool {
        DuoFoldPanes.resolve(in: geo) != nil
    }
}
