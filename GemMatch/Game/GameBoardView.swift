import SwiftUI

struct GameBoardView: View {
    @Bindable var game: Match3Game
    @Environment(\.boardTheme) private var boardTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bursts: [MatchBurstEvent] = []
    @State private var punch = false

    var body: some View {
        GeometryReader { geo in
            let layout = BoardLayoutMetrics(
                size: geo.size,
                rows: game.rows,
                cols: game.cols,
                theme: boardTheme
            )

            ZStack {
                boardChrome
                    .allowsHitTesting(false)

                ForEach(0..<game.rows, id: \.self) { row in
                    ForEach(0..<game.cols, id: \.self) { col in
                        let position = GridPosition(row: row, col: col)
                        cellWell(selected: game.selected == position, hinted: game.hintPositions.contains(position))
                            .frame(width: layout.cell, height: layout.cell)
                            .position(layout.center(for: position))
                    }
                }

                ForEach(stonePositions, id: \.self) { position in
                    if case .stone(let remaining) = game.obstacle(at: position) {
                        StoneCellView(remaining: remaining, theme: boardTheme)
                            .frame(width: layout.cell, height: layout.cell)
                            .position(layout.center(for: position))
                    }
                }

                ForEach(game.tiles) { tile in
                    GemCellView(
                        kind: tile.kind,
                        special: tile.special,
                        obstacle: game.obstacle(at: tile.position),
                        isSelected: game.selected == tile.position,
                        isHinted: !game.isReshuffling && game.hintPositions.contains(tile.position),
                        isClearing: game.clearingIDs.contains(tile.id),
                        isRejected: game.rejectedPositions.contains(tile.position),
                        rejectionToken: game.rejectionToken,
                        reduceMotion: reduceMotion
                    )
                    .frame(width: layout.cell, height: layout.cell)
                    .position(layout.center(for: tile.position))
                    .zIndex(game.selected == tile.position || game.hintPositions.contains(tile.position) ? 2 : 1)
                    .gesture(tileGesture(for: tile.position, cell: layout.cell))
                }

                ForEach(bursts) { burst in
                    MatchBurstView(event: burst, cell: layout.cell)
                        .frame(width: layout.cell * 2.6, height: layout.cell * 2.6)
                        .position(layout.center(for: burst.grid))
                        .zIndex(6)
                }

                if game.isReshuffling {
                    reshuffleOverlay
                        .padding(layout.inset)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }
            .clipped()
            .scaleEffect(MotionPolicy.boardScale(punching: punch, reduceMotion: reduceMotion))
            .animation(MotionPolicy.boardPunchAnimation(reduceMotion: reduceMotion), value: punch)
            .onChange(of: game.clearingIDs) { old, new in
                spawnBursts(added: new.subtracting(old))
            }
            .animation(.spring(response: 0.32, dampingFraction: 0.78), value: positionsSignature)
            .animation(MotionPolicy.selectionAnimation(reduceMotion: reduceMotion), value: game.selected)
            .animation(.easeInOut(duration: 0.25), value: game.hintPositions)
            .animation(.easeInOut(duration: 0.3), value: game.isReshuffling)
            .animation(.easeInOut(duration: 0.25), value: kindsSignature)
        }
        .aspectRatio(1, contentMode: .fit)
        .allowsHitTesting(!game.isReshuffling)
    }

    @ViewBuilder
    private var boardChrome: some View {
        switch boardTheme {
        case .gems:
            Image("BoardTrayPrimordial")
                .resizable()
                .scaledToFit()
                .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
        case .marineRelics:
            Image("BoardTrayShadowSea")
                .resizable()
                .scaledToFit()
                .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
        }
    }

    @ViewBuilder
    private func cellWell(selected: Bool, hinted: Bool) -> some View {
        if boardTheme != .gems && boardTheme != .marineRelics {
            Color.clear
        } else {
            let radius: CGFloat = 11
            ZStack {
                // Cavity floor — darker than the tray slate.
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.05, green: 0.05, blue: 0.07),
                                Color(red: 0.02, green: 0.02, blue: 0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Soft recess: shadow under the top/left lip.
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.85),
                                Color.black.opacity(0.15),
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                    .blur(radius: 0.6)
                    .padding(0.5)

                // Inner rim catch-light (bottom/right of the socket).
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .clear,
                                Color.white.opacity(0.04),
                                Color(red: 0.85, green: 0.72, blue: 0.35).opacity(0.22)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
                    .padding(1.5)

                // Outer lip so the well reads as carved into the tray.
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: boardTheme == .marineRelics
                                ? [
                                    Color(red: 0.55, green: 0.78, blue: 0.82).opacity(0.40),
                                    Color(red: 0.35, green: 0.28, blue: 0.12).opacity(0.55)
                                ]
                                : [
                                    Color(red: 0.92, green: 0.78, blue: 0.35).opacity(0.45),
                                    Color(red: 0.45, green: 0.32, blue: 0.12).opacity(0.55)
                                ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )

                if selected || hinted {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(
                            hinted
                                ? Color.yellow.opacity(0.7)
                                : Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.85),
                            lineWidth: 1.8
                        )
                }
            }
            .padding(1.2)
            .opacity(selected || hinted ? 0.92 : 1)
        }
    }

    private var reshuffleOverlay: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.black.opacity(0.55))

            VStack(spacing: 14) {
                ReshuffleSpinner()

                Text(L10n.tr("game.reshuffle.title"))
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(L10n.tr("game.reshuffle.body"))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 28)
        }
        .allowsHitTesting(false)
    }

    private var stonePositions: [GridPosition] {
        var positions: [GridPosition] = []
        for row in 0..<game.rows {
            for col in 0..<game.cols {
                let position = GridPosition(row: row, col: col)
                if game.obstacle(at: position).isStone {
                    positions.append(position)
                }
            }
        }
        return positions
    }

    private var positionsSignature: String {
        let gems = game.tiles
            .map { "\($0.id.uuidString):\($0.position.row),\($0.position.col),\($0.special)" }
            .sorted()
            .joined(separator: "|")
        let stones = stonePositions.map { pos in
            let rem: Int
            if case .stone(let remaining) = game.obstacle(at: pos) {
                rem = remaining
            } else {
                rem = 0
            }
            return "s:\(pos.row),\(pos.col),\(rem)"
        }.joined(separator: "|")
        return gems + "#" + stones
    }

    private var kindsSignature: String {
        game.tiles
            .map { "\($0.id.uuidString):\($0.kind)" }
            .sorted()
            .joined(separator: "|")
    }

    private func spawnBursts(added: Set<UUID>) {
        guard !added.isEmpty else { return }
        if MotionPolicy.allowsBoardPunch(reduceMotion: reduceMotion) {
            punch = true
            DispatchQueue.main.asyncAfter(deadline: .now() + MotionPolicy.boardPunchHold) {
                punch = false
            }
        }

        var spawned: [MatchBurstEvent] = []
        for tile in game.tiles where added.contains(tile.id) {
            let event = MatchBurstEvent(
                grid: tile.position,
                color: tile.kind.swatchColor(theme: boardTheme),
                isSpecial: tile.special != .none
            )
            spawned.append(event)
        }
        bursts.append(contentsOf: spawned)
        let ids = spawned.map(\.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            bursts.removeAll { ids.contains($0.id) }
        }
    }

    private func tileGesture(for position: GridPosition, cell: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onEnded { value in
                if let direction = swipeDirection(from: value.translation, threshold: max(18, cell * 0.28)) {
                    game.swipe(from: position, direction: direction)
                } else {
                    game.tap(at: position)
                }
            }
    }

    private func swipeDirection(from translation: CGSize, threshold: CGFloat) -> SwipeDirection? {
        let dx = translation.width
        let dy = translation.height
        guard max(abs(dx), abs(dy)) >= threshold else { return nil }
        if abs(dx) > abs(dy) {
            return dx > 0 ? .right : .left
        }
        return dy > 0 ? .down : .up
    }
}

private struct BoardLayoutMetrics {
    let size: CGSize
    let rows: Int
    let cols: Int
    let theme: BoardTheme
    let cell: CGFloat
    let spacing: CGFloat
    let inset: CGFloat
    let origin: CGPoint

    init(size: CGSize, rows: Int, cols: Int, theme: BoardTheme) {
        self.size = size
        self.rows = rows
        self.cols = cols
        self.theme = theme
        let board = min(size.width, size.height)
        let inset = (theme == .gems || theme == .marineRelics) ? board * 0.048 : 14
        let spacing: CGFloat = (theme == .gems || theme == .marineRelics) ? 2.0 : 6
        let usable = board - inset * 2
        let totalSpacing = spacing * CGFloat(cols - 1)
        let cell = (usable - totalSpacing) / CGFloat(cols)
        self.inset = inset
        self.spacing = spacing
        self.cell = cell
        self.origin = CGPoint(
            x: (size.width - board) / 2 + inset,
            y: (size.height - board) / 2 + inset
        )
    }

    func center(for position: GridPosition) -> CGPoint {
        CGPoint(
            x: origin.x + CGFloat(position.col) * (cell + spacing) + cell / 2,
            y: origin.y + CGFloat(position.row) * (cell + spacing) + cell / 2
        )
    }
}

private struct ReshuffleSpinner: View {
    @State private var spinning = false

    var body: some View {
        Image(systemName: "arrow.triangle.2.circlepath")
            .font(.system(size: 34, weight: .bold))
            .foregroundStyle(.orange)
            .rotationEffect(.degrees(spinning ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                    spinning = true
                }
            }
    }
}
