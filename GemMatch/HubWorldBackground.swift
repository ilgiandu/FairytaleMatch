import SwiftUI

/// Shared backdrop for hub screens (home / maps).
struct HubWorldBackground: View {
    var dim: Double = 0.22
    var adventureID: String = AdventureID.primordial

    private var sceneAsset: String {
        adventureID == AdventureID.shadowSea ? "PlaySceneShadowSea" : "PlayScenePrimordial"
    }

    var body: some View {
        GeometryReader { geo in
            Image(sceneAsset)
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [
                            Color.black.opacity(dim + 0.12),
                            Color.black.opacity(dim * 0.45),
                            Color.black.opacity(dim + 0.2)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

enum PathMapGeometry {
    /// Alternating left/right offsets for a winding trail.
    static func xOffset(index: Int, amplitude: CGFloat) -> CGFloat {
        let side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
        return side * amplitude
    }
}
