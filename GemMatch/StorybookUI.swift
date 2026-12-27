import SwiftUI
import UIKit

/// Proprietary storybook chrome: book, gold, night blue.
/// Cap insets are stored in source pixels of the 1x catalog images.
enum StorybookCapInsets {
    /// UIButtonPrimary.png 1600×421. Side caps keep the star medallions intact.
    static let buttonPrimary = UIEdgeInsets(top: 56, left: 320, bottom: 76, right: 320)
    /// UIButtonSecondary.png 1600×425. Same end ornaments as the primary button.
    static let buttonSecondary = UIEdgeInsets(top: 56, left: 320, bottom: 80, right: 320)
    /// UIPanel.png 1600×714. Caps cover the wave and leaf corners.
    static let panel = UIEdgeInsets(top: 250, left: 370, bottom: 240, right: 370)

    static let buttonPrimaryAsset = "UIButtonPrimary"
    static let buttonSecondaryAsset = "UIButtonSecondary"
    static let panelAsset = "UIPanel"

    /// Unstretched panel width used to convert source pixels into points.
    static let panelReferenceWidth: CGFloat = 360
}

enum StorybookNineSlice {
    static func buttonImage(kind: StorybookButtonKind, height: CGFloat) -> UIImage? {
        let asset: String
        let insets: UIEdgeInsets
        switch kind {
        case .primary:
            asset = StorybookCapInsets.buttonPrimaryAsset
            insets = StorybookCapInsets.buttonPrimary
        case .secondary:
            asset = StorybookCapInsets.buttonSecondaryAsset
            insets = StorybookCapInsets.buttonSecondary
        }
        let clampedHeight = max(height, 44)
        let key = "\(asset)-\(String(format: "%.1f", clampedHeight))"
        return StorybookImageCache.shared.image(for: key) {
            horizontallySlicedImage(named: asset, capInsets: insets, height: clampedHeight)
        }
    }

    static func panelImage() -> UIImage? {
        StorybookImageCache.shared.image(for: StorybookCapInsets.panelAsset) {
            panelSlicedImage()
        }
    }

    /// Scales the wide button art to `height`, then stretches only the fill.
    /// Medallions keep their circular proportions.
    static func horizontallySlicedImage(
        named: String,
        capInsets: UIEdgeInsets,
        height: CGFloat
    ) -> UIImage? {
        guard height > 1,
              let source = UIImage(named: named),
              let cgImage = source.cgImage
        else { return nil }

        let pixelHeight = CGFloat(cgImage.height)
        let scale = pixelHeight / height
        let pointImage = UIImage(cgImage: cgImage, scale: scale, orientation: .up)
        let pointInsets = scaledInsets(capInsets, scale: scale)
        guard pointInsets.left + pointInsets.right < pointImage.size.width,
              pointInsets.top + pointInsets.bottom < pointImage.size.height
        else { return pointImage }
        return pointImage.resizableImage(withCapInsets: pointInsets, resizingMode: .stretch)
    }

    static func panelSlicedImage() -> UIImage? {
        guard let source = UIImage(named: StorybookCapInsets.panelAsset),
              let cgImage = source.cgImage
        else { return nil }

        let scale = CGFloat(cgImage.width) / StorybookCapInsets.panelReferenceWidth
        let pointImage = UIImage(cgImage: cgImage, scale: scale, orientation: .up)
        let pointInsets = scaledInsets(StorybookCapInsets.panel, scale: scale)
        guard pointInsets.left + pointInsets.right < pointImage.size.width,
              pointInsets.top + pointInsets.bottom < pointImage.size.height
        else { return pointImage }
        return pointImage.resizableImage(withCapInsets: pointInsets, resizingMode: .stretch)
    }

    static func scaledInsets(_ insets: UIEdgeInsets, scale: CGFloat) -> UIEdgeInsets {
        UIEdgeInsets(
            top: insets.top / scale,
            left: insets.left / scale,
            bottom: insets.bottom / scale,
            right: insets.right / scale
        )
    }
}

enum StorybookButtonKind {
    case primary
    case secondary
}

private final class StorybookImageCache {
    static let shared = StorybookImageCache()
    private var storage: [String: UIImage] = [:]

    func image(for key: String, make: () -> UIImage?) -> UIImage? {
        if let cached = storage[key] {
            return cached
        }
        let made = make()
        if let made {
            storage[key] = made
        }
        return made
    }
}

/// Draws a UIKit nine-slice so cap insets stay intact when the view size changes.
private struct StorybookSlicedImageView: UIViewRepresentable {
    var image: UIImage

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView(image: image)
        view.contentMode = .scaleToFill
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        uiView.image = image
    }
}

struct StorybookButtonBackground: View {
    var kind: StorybookButtonKind

    var body: some View {
        GeometryReader { geo in
            if let image = StorybookNineSlice.buttonImage(kind: kind, height: geo.size.height) {
                StorybookSlicedImageView(image: image)
                    .frame(width: geo.size.width, height: geo.size.height)
            } else {
                fallback
            }
        }
    }

    @ViewBuilder
    private var fallback: some View {
        switch kind {
        case .primary:
            Capsule().fill(Color(red: 0.86, green: 0.58, blue: 0.16))
        case .secondary:
            Capsule().fill(Color(red: 0.08, green: 0.12, blue: 0.28))
        }
    }
}

struct StorybookPanelBackground: View {
    var body: some View {
        if let image = StorybookNineSlice.panelImage() {
            StorybookSlicedImageView(image: image)
        } else {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(red: 0.10, green: 0.14, blue: 0.26))
        }
    }
}

/// Content card using UIPanel as the stretchable book plate.
struct StorybookPanel<Content: View>: View {
    var fillsWidth: Bool = true
    var compact: Bool = false
    var contentInsets: EdgeInsets? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: fillsWidth ? .infinity : nil, alignment: .leading)
            .padding(contentInsets ?? EdgeInsets(
                top: compact ? 16 : 32,
                leading: compact ? 20 : 34,
                bottom: compact ? 16 : 32,
                trailing: compact ? 20 : 34
            ))
            .background {
                StorybookPanelBackground()
            }
    }
}

/// Native title, with an optional second line for progress or status.
struct StorybookButtonTitle: View {
    var title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 3) {
            Text(title)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(.caption, design: .serif).weight(.semibold))
                    .opacity(0.92)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

struct StorybookPrimaryButton<Label: View>: View {
    var action: () -> Void
    @ViewBuilder var label: () -> Label
    @ScaledMetric(relativeTo: .headline) private var minHeight: CGFloat = 56

    var body: some View {
        Button(action: action) {
            label()
                .font(.system(.headline, design: .serif).weight(.bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.45), radius: 1.2, y: 1)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.78)
                .lineLimit(2)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 50)
                .padding(.vertical, 10)
                .frame(minHeight: max(44, minHeight))
                .background {
                    StorybookButtonBackground(kind: .primary)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

extension StorybookPrimaryButton where Label == Text {
    init(_ title: String, action: @escaping () -> Void) {
        self.action = action
        self.label = { Text(title) }
    }
}

extension StorybookPrimaryButton where Label == StorybookButtonTitle {
    init(_ title: String, subtitle: String, action: @escaping () -> Void) {
        self.action = action
        self.label = { StorybookButtonTitle(title: title, subtitle: subtitle) }
    }
}

struct StorybookSecondaryButton<Label: View>: View {
    var action: () -> Void
    @ViewBuilder var label: () -> Label
    @ScaledMetric(relativeTo: .body) private var minHeight: CGFloat = 52

    var body: some View {
        Button(action: action) {
            label()
                .font(.system(.body, design: .serif).weight(.bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.28), radius: 1, y: 1)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.78)
                .lineLimit(2)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 50)
                .padding(.vertical, 10)
                .frame(minHeight: max(44, minHeight))
                .background {
                    StorybookButtonBackground(kind: .secondary)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

extension StorybookSecondaryButton where Label == Text {
    init(_ title: String, action: @escaping () -> Void) {
        self.action = action
        self.label = { Text(title) }
    }
}

/// Approved menu and HUD artwork. Full-color, original rendering.
enum StorybookIconAsset {
    static let daily = "IconDaily"
    static let adventures = "IconAdventures"
    static let shop = "IconShop"
    static let guide = "IconGuide"
    static let settings = "IconSettings"
    static let gameCenter = "IconGameCenter"
    static let lives = "IconLives"
    static let stars = "IconStars"
    static let ads = "IconAds"
    static let chevron = "IconChevron"
    static let play = "IconPlay"
    static let restart = "IconRestart"
    static let dailyFlag = "IconDailyFlag"
    static let dailySwap = "IconDailySwap"
    static let dailyGift = "IconDailyGift"
    static let sealCheck = "IconSealCheck"

    static let all: [String] = [
        daily, adventures, shop, guide, settings, gameCenter, lives, stars, ads
    ]

    static let dailyScreen: [String] = [
        chevron, play, restart, dailyFlag, dailySwap, dailyGift, sealCheck, stars
    ]
}

/// Display sizes chosen so the painted content stays readable on the 1024 canvas.
enum StorybookIconMetrics {
    static let dock: CGFloat = 40
    static let hudButton: CGFloat = 30
    static let hudTouch: CGFloat = 44
    static let livesCompact: CGFloat = 28
    static let livesRegular: CGFloat = 32
    static let stars: CGFloat = 22
    static let settingsRow: CGFloat = 22
    static let defeatLives: CGFloat = 20
    static let popupHero: CGFloat = 80
}

struct StorybookIcon: View {
    let name: String
    var size: CGFloat

    var body: some View {
        Image(name)
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
