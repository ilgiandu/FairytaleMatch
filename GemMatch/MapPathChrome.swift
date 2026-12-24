import SwiftUI

enum MapArt {
    static func chapterEmblem(chapterID: Int, adventureID: String = AdventureID.primordial) -> String {
        let index = ((chapterID - 1) % 5) + 1
        if adventureID == AdventureID.shadowSea {
            return "MapShadowSeaChapter\(index)"
        }
        switch index {
        case 1: return "MapChapter1"
        case 2: return "MapChapter2"
        case 3: return "MapChapter3"
        case 4: return "MapChapter4"
        default: return "MapChapter5"
        }
    }

    static func levelPlate(adventureID: String = AdventureID.primordial) -> String {
        adventureID == AdventureID.shadowSea ? "MapShadowSeaLevelPlate" : "MapLevelPlate"
    }

    static func pathBead(adventureID: String = AdventureID.primordial) -> String {
        adventureID == AdventureID.shadowSea ? "MapShadowSeaPathBead" : "MapPathBead"
    }
}

enum MapTrailStyle {
    case primordial
    case shadowSea

    static func forAdventure(_ adventureID: String) -> MapTrailStyle {
        adventureID == AdventureID.shadowSea ? .shadowSea : .primordial
    }

    var outerWood: [Color] {
        switch self {
        case .primordial:
            return [
                Color(red: 0.55, green: 0.38, blue: 0.18),
                Color(red: 0.35, green: 0.24, blue: 0.12)
            ]
        case .shadowSea:
            return [
                Color(red: 0.18, green: 0.32, blue: 0.42),
                Color(red: 0.08, green: 0.16, blue: 0.24)
            ]
        }
    }

    var dashGold: [Color] {
        switch self {
        case .primordial:
            return [
                Color(red: 1.0, green: 0.88, blue: 0.45).opacity(0.85),
                Color(red: 0.95, green: 0.55, blue: 0.25).opacity(0.7)
            ]
        case .shadowSea:
            return [
                Color(red: 0.55, green: 0.88, blue: 0.95).opacity(0.85),
                Color(red: 0.35, green: 0.65, blue: 0.85).opacity(0.7)
            ]
        }
    }

    var beadGlow: Color {
        switch self {
        case .primordial: return .orange.opacity(0.35)
        case .shadowSea: return Color.cyan.opacity(0.4)
        }
    }

    var accent: Color {
        switch self {
        case .primordial: return .orange
        case .shadowSea: return Color(red: 0.35, green: 0.85, blue: 0.95)
        }
    }
}

struct MapTrailStroke: View {
    let points: [CGPoint]
    var lineWidth: CGFloat = 10
    var style: MapTrailStyle = .primordial

    var body: some View {
        ZStack {
            trailPath
                .stroke(
                    Color.black.opacity(0.45),
                    style: StrokeStyle(lineWidth: lineWidth + 6, lineCap: .round, lineJoin: .round)
                )

            trailPath
                .stroke(
                    LinearGradient(
                        colors: style.outerWood,
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: lineWidth + 2, lineCap: .round, lineJoin: .round)
                )

            trailPath
                .stroke(
                    LinearGradient(
                        colors: style.dashGold,
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: lineWidth * 0.45, lineCap: .round, lineJoin: .round, dash: [2, 14])
                )
        }
    }

    private var trailPath: Path {
        Path { path in
            guard points.count > 1 else { return }
            path.move(to: points[0])
            for i in 0..<(points.count - 1) {
                let a = points[i]
                let b = points[i + 1]
                let control = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                path.addQuadCurve(to: b, control: control)
            }
        }
    }
}

struct MapTrailBeads: View {
    let points: [CGPoint]
    var size: CGFloat = 18
    var adventureID: String = AdventureID.primordial

    private var style: MapTrailStyle { .forAdventure(adventureID) }

    var body: some View {
        ForEach(Array(segmentMids.enumerated()), id: \.offset) { _, point in
            Image(MapArt.pathBead(adventureID: adventureID))
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .shadow(color: style.beadGlow, radius: 4, y: 1)
                .position(point)
        }
    }

    private var segmentMids: [CGPoint] {
        guard points.count > 1 else { return [] }
        return zip(points, points.dropFirst()).map { a, b in
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
    }
}

struct MapGlassHeaderButton: View {
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial.opacity(0.55), in: Circle())
                .overlay {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [.white.opacity(0.35), .white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
        }
        .buttonStyle(PressedButtonStyle())
    }
}

struct MapTitlePlaque: View {
    let title: String
    var subtitle: String? = nil
    /// When beside a path node: leading = plaque on the right of the emblem, trailing = on the left.
    var textAlignment: HorizontalAlignment = .center

    private var multiline: TextAlignment {
        switch textAlignment {
        case .leading: return .leading
        case .trailing: return .trailing
        default: return .center
        }
    }

    var body: some View {
        VStack(alignment: textAlignment, spacing: 4) {
            Text(title)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(multiline)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)

            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(multiline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: textAlignment, vertical: .center))
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.black.opacity(0.42))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.45),
                                    Color.white.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
        )
        .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
    }
}
