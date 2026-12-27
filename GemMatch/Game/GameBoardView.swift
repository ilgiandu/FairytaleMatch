import SwiftUI

struct GameBoardView: View {
    @Bindable var game: Match3Game
    var celebratesWin: Bool = false
    var mournsLoss: Bool = false
    @Environment(\.boardTheme) private var boardTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bursts: [MatchBurstEvent] = []
    @State private var punch = false
    @State private var punchCombo = 1
    @State private var punchGeneration = 0
    @State private var dragSession: BoardDragSession?
    @State private var suppressBoardPositionAnimation = false
    @State private var birthingSpecialIDs: Set<UUID> = []
    @State private var birthHoldGeneration = 0
    @State private var activationEffects: [SpecialActivationEvent] = []
    @State private var activationGeneration = 0
    @State private var obstacleHitEffects: [ObstacleHitEvent] = []
    @State private var obstacleHitGeneration = 0
    @State private var comboBadgeCombo: Int?
    @State private var cascadePointsValue: Int?
    @State private var cascadePointsCombo = 1
    @State private var cascadeFeedbackToken = 0
    @State private var cascadeFeedbackGeneration = 0
    @State private var entranceSettledColumns: Set<Int> = []
    @State private var entranceGeneration = 0
    @State private var completedEntranceToken = 0
    @State private var entranceSessionToken = 0
    @State private var entranceFallsStarted = false
    @State private var boardLayoutStep: CGFloat = 0
    @State private var objectiveBannerVisible = false
    @State private var objectiveBannerGeneration = 0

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
                        let stoneVisible = isEntranceColumnSettled(position.col)
                        StoneCellView(remaining: remaining, theme: boardTheme)
                            .frame(width: layout.cell, height: layout.cell)
                            .modifier(
                                ObstacleHitShakeModifier(
                                    event: obstacleHitEffects.first { $0.position == position && $0.kind == .stone },
                                    token: game.lastObstacleHitToken,
                                    reduceMotion: reduceMotion
                                )
                            )
                            .opacity(stoneVisible ? 1 : 0)
                            .scaleEffect(
                                MotionPolicy.levelEntranceStoneScale(
                                    visible: stoneVisible,
                                    reduceMotion: reduceMotion
                                )
                            )
                            .position(layout.center(for: position))
                    }
                }

                ForEach(game.tiles) { tile in
                    let isDragLifted = isLiftedDragTile(tile)
                    GemCellView(
                        kind: tile.kind,
                        special: tile.special,
                        obstacle: game.obstacle(at: tile.position),
                        isSelected: game.selected == tile.position || isDragLifted,
                        isHinted: !game.isReshuffling && !isBoardEntering && game.hintPositions.contains(tile.position),
                        isClearing: game.clearingIDs.contains(tile.id) && !birthingSpecialIDs.contains(tile.id),
                        isRejected: game.rejectedPositions.contains(tile.position),
                        rejectionToken: game.rejectionToken,
                        isNewlyCreatedSpecial: game.lastCreatedSpecialIDs.contains(tile.id),
                        createdSpecialToken: game.lastCreatedSpecialToken,
                        reduceMotion: reduceMotion
                    )
                    .frame(width: layout.cell, height: layout.cell)
                    .position(layout.center(for: tile.position))
                    .offset(dragOffset(for: tile, cell: layout.cell, step: layout.step))
                    .offset(y: entranceFallOffset(for: tile, step: layout.step))
                    .opacity(entranceGemOpacity(for: tile, step: layout.step))
                    .zIndex(gemZIndex(for: tile, isDragLifted: isDragLifted))
                    .transition(isBoardEntering ? .identity : gemInsertionTransition(for: tile, step: layout.step))
                    .gesture(tileGesture(for: tile, cell: layout.cell, step: layout.step))
                    .allowsHitTesting(!isBoardEntering)
                }

                ForEach(obstacleHitEffects) { event in
                    ObstacleHitEffectView(
                        event: event,
                        cell: layout.cell,
                        opacity: MotionPolicy.obstacleHitOpacity(
                            eventCount: obstacleHitEffects.count,
                            reduceMotion: reduceMotion
                        ),
                        reduceMotion: reduceMotion
                    )
                    .frame(width: layout.cell, height: layout.cell)
                    .position(layout.center(for: event.position))
                    .zIndex(MotionPolicy.obstacleHitZIndex)
                    .allowsHitTesting(false)
                }

                ForEach(activationEffects) { event in
                    SpecialActivationEffectView(
                        event: event,
                        layout: layout,
                        color: event.kind.swatchColor(theme: boardTheme),
                        opacity: MotionPolicy.specialActivationOpacity(
                            eventCount: activationEffects.count,
                            reduceMotion: reduceMotion
                        ),
                        reduceMotion: reduceMotion
                    )
                    .zIndex(MotionPolicy.specialActivationZIndex)
                    .allowsHitTesting(false)
                }

                ForEach(bursts) { burst in
                    MatchBurstView(event: burst, cell: layout.cell)
                        .frame(width: layout.cell * 2.6, height: layout.cell * 2.6)
                        .position(layout.center(for: burst.grid))
                        .zIndex(6)
                }

                cascadeComboOverlay(layout: layout)
                    .zIndex(MotionPolicy.comboBadgeZIndex)
                    .allowsHitTesting(false)

                if game.isReshuffling {
                    reshuffleOverlay
                        .padding(layout.inset)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }

                if objectiveBannerVisible {
                    objectiveBanner
                        .padding(.horizontal, layout.inset + 8)
                        .padding(.top, layout.inset + 6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                        .zIndex(12)
                }

                if isBoardEntering {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: skipBoardEntrance)
                        .zIndex(20)
                }
            }
            .coordinateSpace(name: "board")
            .clipped()
            .scaleEffect(
                MotionPolicy.boardScale(
                    punching: punch,
                    combo: punchCombo,
                    reduceMotion: reduceMotion
                )
            )
            .animation(MotionPolicy.boardPunchAnimation(reduceMotion: reduceMotion), value: punch)
            .animation(MotionPolicy.boardPunchAnimation(reduceMotion: reduceMotion), value: punchCombo)
            .onChange(of: game.clearingIDs) { old, new in
                spawnBursts(added: new.subtracting(old))
            }
            .onChange(of: game.lastCascadeToken) { _, token in
                presentCascadeFeedback(token: token)
            }
            .onChange(of: game.lastCreatedSpecialToken) { _, token in
                holdBirthingSpecials(token: token)
            }
            .onChange(of: game.lastActivatedSpecialToken) { _, token in
                presentActivations(token: token)
            }
            .onChange(of: game.lastObstacleHitToken) { _, token in
                presentObstacleHits(token: token)
            }
            .onChange(of: positionsSignature) { _, _ in
                finishCommittedDragIfModelCaughtUp()
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced {
                    clearDragSession()
                }
            }
            .onAppear {
                noteBoardLayout(step: layout.step)
                beginBoardEntranceIfNeeded()
            }
            .onChange(of: layout.step) { _, step in
                noteBoardLayout(step: step)
            }
            .onChange(of: game.boardEntranceToken) { _, _ in
                beginBoardEntranceIfNeeded()
            }
            .onChange(of: game.awaitsBoardEntrance) { _, awaiting in
                if !awaiting, isBoardEntering {
                    snapBoardEntranceSettled()
                }
            }
            .animation(suppressBoardPositionAnimation ? nil : MotionPolicy.boardPositionAnimation, value: positionsSignature)
            .animation(MotionPolicy.selectionAnimation(reduceMotion: reduceMotion), value: game.selected)
            .animation(.easeInOut(duration: 0.25), value: game.hintPositions)
            .animation(.easeInOut(duration: 0.3), value: game.isReshuffling)
            .animation(.easeInOut(duration: 0.25), value: kindsSignature)
            .brightness(
                MotionPolicy.victoryBoardGlowBrightness(
                    active: celebratesWin,
                    reduceMotion: reduceMotion
                )
            )
            .animation(
                .easeInOut(
                    duration: Double(
                        reduceMotion
                            ? MotionPolicy.victoryReduceMotionFadeMilliseconds
                            : MotionPolicy.victoryBoardGlowMilliseconds
                    ) / 1_000
                ),
                value: celebratesWin
            )
            .saturation(MotionPolicy.defeatBoardSaturation(active: mournsLoss, reduceMotion: reduceMotion))
            .brightness(MotionPolicy.defeatBoardBrightness(active: mournsLoss, reduceMotion: reduceMotion))
            .animation(MotionPolicy.defeatFadeAnimation(reduceMotion: reduceMotion), value: mournsLoss)
        }
        .aspectRatio(1, contentMode: .fit)
        .allowsHitTesting(!game.isReshuffling)
        .animation(
            isBoardEntering
                ? MotionPolicy.levelEntranceAnimation(kind: game.boardEntranceKind, reduceMotion: reduceMotion)
                : nil,
            value: entranceSettledColumns
        )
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
                    .font(.system(size: 20, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(L10n.tr("game.reshuffle.body"))
                    .font(.system(size: 14, weight: .semibold, design: .serif))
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
        return gems + "#" + stones + "#spawn:\(game.lastSpawnToken)#birth:\(game.lastCreatedSpecialToken)#hit:\(game.lastObstacleHitToken)"
    }

    /// Cascade refills insert above their final cell and ride the same board spring as falling gems.
    /// Other insertions keep the default opacity transition used on load and level change.
    private func gemInsertionTransition(for tile: GemTile, step: CGFloat) -> AnyTransition {
        let fallCells = game.lastSpawnFallCells[tile.id] ?? 0
        switch MotionPolicy.spawnInsertion(
            isCascadeSpawn: fallCells > 0,
            fallCells: fallCells,
            fadesIn: game.lastSpawnFadeIDs.contains(tile.id),
            reduceMotion: reduceMotion
        ) {
        case .identity:
            return .opacity
        case .fade:
            return .asymmetric(insertion: .opacity, removal: .opacity)
        case .fall(let cells, let fadesIn):
            let fall = AnyTransition.offset(
                y: MotionPolicy.spawnFallOffset(cells: cells, step: step, reduceMotion: reduceMotion)
            )
            let insertion = fadesIn ? fall.combined(with: .opacity) : fall
            return .asymmetric(insertion: insertion, removal: .opacity)
        }
    }

    private var kindsSignature: String {
        game.tiles
            .map { "\($0.id.uuidString):\($0.kind)" }
            .sorted()
            .joined(separator: "|")
    }

    private func spawnBursts(added: Set<UUID>) {
        guard !added.isEmpty else { return }

        var spawned: [MatchBurstEvent] = []
        for tile in game.tiles where added.contains(tile.id) {
            guard !birthingSpecialIDs.contains(tile.id) else { continue }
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

    private func tileGesture(for tile: GemTile, cell: CGFloat, step: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("board"))
            .onChanged { value in
                handleDragChanged(tile: tile, translation: value.translation, cell: cell, step: step)
            }
            .onEnded { value in
                handleDragEnded(tile: tile, translation: value.translation, cell: cell, step: step)
            }
    }

    private var canBeginDrag: Bool {
        !game.isBusy && !game.isWon && !game.isLost && !game.isReshuffling && !isBoardEntering
    }

    private var isBoardEntering: Bool {
        game.awaitsBoardEntrance && game.boardEntranceToken != completedEntranceToken
    }

    private var objectiveBanner: some View {
        Text(game.level.goal.detail)
            .font(.system(size: 14, weight: .bold, design: .serif))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(.black.opacity(0.62), in: Capsule())
            .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
            .accessibilityAddTraits(.isStaticText)
    }

    private func isEntranceColumnSettled(_ column: Int) -> Bool {
        MotionPolicy.isLevelEntranceColumnSettled(
            isEntering: isBoardEntering,
            column: column,
            sessionToken: entranceSessionToken,
            entranceToken: game.boardEntranceToken,
            settledColumns: entranceSettledColumns
        )
    }

    private func stoneRows(in column: Int) -> Set<Int> {
        var rows: Set<Int> = []
        for row in 0..<game.rows {
            if game.obstacle(at: GridPosition(row: row, col: column)).isStone {
                rows.insert(row)
            }
        }
        return rows
    }

    private func entranceFallOffset(for tile: GemTile, step: CGFloat) -> CGFloat {
        guard isBoardEntering, !isEntranceColumnSettled(tile.position.col) else { return 0 }
        guard MotionPolicy.canStartLevelEntranceFalls(step: step) else { return 0 }
        let cells = MotionPolicy.levelEntranceFallCells(
            row: tile.position.row,
            rows: game.rows,
            stoneRows: stoneRows(in: tile.position.col),
            reduceMotion: reduceMotion
        )
        return MotionPolicy.spawnFallOffset(cells: cells, step: step, reduceMotion: reduceMotion)
    }

    private func entranceGemOpacity(for tile: GemTile, step: CGFloat) -> Double {
        guard isBoardEntering, !isEntranceColumnSettled(tile.position.col) else { return 1 }
        // Hide the deal until the board has a real step, so a zero-size first layout
        // cannot flash every gem already in its cell.
        guard MotionPolicy.canStartLevelEntranceFalls(step: step) else { return 0 }
        if MotionPolicy.levelEntranceFadesIn(
            row: tile.position.row,
            stoneRows: stoneRows(in: tile.position.col),
            reduceMotion: reduceMotion
        ) {
            return 0
        }
        return 1
    }

    private func noteBoardLayout(step: CGFloat) {
        boardLayoutStep = step
        scheduleEntranceFallsIfNeeded()
    }

    private func beginBoardEntranceIfNeeded() {
        guard game.awaitsBoardEntrance, game.boardEntranceKind != .none else {
            snapBoardEntranceSettled()
            return
        }
        guard game.boardEntranceToken != completedEntranceToken else { return }
        guard entranceSessionToken != game.boardEntranceToken else { return }

        entranceSessionToken = game.boardEntranceToken
        entranceGeneration += 1
        entranceSettledColumns = []
        entranceFallsStarted = false
        presentObjectiveBannerIfNeeded()
        scheduleEntranceFallsIfNeeded()
    }

    /// Keep every column above the board until layout is real and the raised pose
    /// has been committed for a turn. Column 0 used to settle on delay 0 from
    /// `onAppear`, often before that first raised frame.
    private func scheduleEntranceFallsIfNeeded() {
        guard isBoardEntering, entranceSessionToken == game.boardEntranceToken else { return }
        guard !entranceFallsStarted else { return }
        guard MotionPolicy.canStartLevelEntranceFalls(step: boardLayoutStep) else { return }

        let generation = entranceGeneration
        DispatchQueue.main.async {
            guard generation == entranceGeneration, isBoardEntering else { return }
            guard !entranceFallsStarted else { return }
            guard MotionPolicy.canStartLevelEntranceFalls(step: boardLayoutStep) else { return }
            entranceFallsStarted = true
            runEntranceFalls(generation: generation)
        }
    }

    private func runEntranceFalls(generation: Int) {
        let kind = game.boardEntranceKind
        let columnDelay = MotionPolicy.levelEntranceColumnDelayMilliseconds(
            kind: kind,
            reduceMotion: reduceMotion
        )
        if reduceMotion {
            withAnimation(MotionPolicy.levelEntranceAnimation(kind: kind, reduceMotion: true)) {
                entranceSettledColumns = Set(0..<game.cols)
            }
        } else {
            for column in 0..<game.cols {
                let delay = Double(column * columnDelay) / 1_000
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    guard generation == entranceGeneration, isBoardEntering else { return }
                    withAnimation(MotionPolicy.levelEntranceAnimation(kind: kind, reduceMotion: false)) {
                        _ = entranceSettledColumns.insert(column)
                    }
                }
            }
        }

        let unlock = MotionPolicy.levelEntranceInputUnlockMilliseconds(
            columns: game.cols,
            kind: kind,
            reduceMotion: reduceMotion
        )
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(unlock) / 1_000) {
            guard generation == entranceGeneration else { return }
            finishBoardEntrance()
        }
    }

    private func skipBoardEntrance() {
        guard isBoardEntering else { return }
        finishBoardEntrance()
    }

    private func finishBoardEntrance() {
        entranceGeneration += 1
        snapBoardEntranceSettled()
        completedEntranceToken = game.boardEntranceToken
        game.completeBoardEntrance()
    }

    private func snapBoardEntranceSettled() {
        entranceFallsStarted = true
        entranceSettledColumns = Set(0..<game.cols)
        entranceSessionToken = game.boardEntranceToken
    }

    private func presentObjectiveBannerIfNeeded() {
        objectiveBannerGeneration += 1
        let generation = objectiveBannerGeneration
        guard MotionPolicy.showsObjectiveBanner(kind: game.boardEntranceKind) else {
            objectiveBannerVisible = false
            return
        }
        withAnimation(MotionPolicy.objectiveBannerAnimation()) {
            objectiveBannerVisible = true
        }
        let visible = max(
            0,
            MotionPolicy.objectiveBannerMilliseconds - MotionPolicy.objectiveBannerFadeMilliseconds
        )
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(visible) / 1_000) {
            guard generation == objectiveBannerGeneration else { return }
            withAnimation(MotionPolicy.objectiveBannerAnimation()) {
                objectiveBannerVisible = false
            }
        }
    }

    private func handleDragChanged(tile: GemTile, translation: CGSize, cell: CGFloat, step: CGFloat) {
        guard MotionPolicy.allowsDragFollow(reduceMotion: reduceMotion) else { return }
        guard canBeginDrag else { return }
        if let session = dragSession {
            guard session.tileID == tile.id, session.phase == .tracking else { return }
        } else {
            dragSession = BoardDragSession(tileID: tile.id, origin: tile.position)
        }
        updateDragSession(translation: translation, cell: cell, step: step)
    }

    private func handleDragEnded(tile: GemTile, translation: CGSize, cell: CGFloat, step: CGFloat) {
        if !MotionPolicy.allowsDragFollow(reduceMotion: reduceMotion) {
            finishLegacySwipeOrTap(from: tile.position, translation: translation, cell: cell)
            return
        }

        guard let session = dragSession, session.tileID == tile.id, session.phase == .tracking else {
            if dragSession == nil {
                finishLegacySwipeOrTap(from: tile.position, translation: translation, cell: cell)
            }
            return
        }

        updateDragSession(translation: translation, cell: cell, step: step)
        guard let updated = dragSession else { return }

        let threshold = MotionPolicy.swipeThreshold(cell: cell)
        let axisDistance = abs(updated.axisTranslation)
        let decision = MotionPolicy.dragReleaseDecision(
            axisDistance: axisDistance,
            peakDistance: updated.peakDistance,
            threshold: threshold,
            directionIsValid: updated.directionIsValid
        )

        switch decision {
        case .commit:
            guard let direction = updated.direction else {
                returnDraggedGemsThenTap(at: tile.position)
                return
            }
            commitDraggedSwap(direction: direction, step: step)
        case .cancel:
            returnDraggedGems()
        case .tap:
            if axisDistance > 0 || updated.lockedAxis != nil {
                returnDraggedGemsThenTap(at: tile.position)
            } else {
                clearDragSession()
                game.tap(at: tile.position)
            }
        }
    }

    private func finishLegacySwipeOrTap(from position: GridPosition, translation: CGSize, cell: CGFloat) {
        if let direction = swipeDirection(from: translation, threshold: MotionPolicy.swipeThreshold(cell: cell)) {
            game.swipe(from: position, direction: direction)
        } else {
            game.tap(at: position)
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

    private func updateDragSession(translation: CGSize, cell: CGFloat, step: CGFloat) {
        guard var session = dragSession, session.phase == .tracking else { return }

        if session.lockedAxis == nil,
           let locked = MotionPolicy.resolvedDragAxis(translation: translation, lockedAxis: nil) {
            session.lockedAxis = locked
        }

        let axis = MotionPolicy.activeDragAxis(translation: translation, lockedAxis: session.lockedAxis)
        let axisTranslation = MotionPolicy.dragAxisTranslation(translation, axis: axis)
        let direction = MotionPolicy.dragDirection(axis: axis, axisTranslation: axisTranslation)

        if direction != session.direction {
            session.peakDistance = abs(axisTranslation)
        } else {
            session.peakDistance = max(session.peakDistance, abs(axisTranslation))
        }

        session.axis = axis
        session.axisTranslation = axisTranslation
        session.direction = direction
        session.directionIsValid = direction.map { game.canSwap(from: session.origin, direction: $0) } ?? false
        session.neighborID = neighborTileID(from: session.origin, direction: direction, isValid: session.directionIsValid)
        session.step = step
        session.cell = cell
        dragSession = session
    }

    private func neighborTileID(from origin: GridPosition, direction: SwipeDirection?, isValid: Bool) -> UUID? {
        guard isValid, let direction else { return nil }
        let neighbor = origin.neighbor(in: direction)
        return game.tiles.first { $0.position == neighbor }?.id
    }

    private func commitDraggedSwap(direction: SwipeDirection, step: CGFloat) {
        guard var session = dragSession else { return }
        session.phase = .committing
        session.direction = direction
        session.directionIsValid = true
        dragSession = session

        let finish = {
            self.handoffCommittedDragToModel(direction: direction)
        }

        if abs(session.axisTranslation) >= step - 0.5 {
            finish()
            return
        }

        if let animation = MotionPolicy.dragCommitAnimation(reduceMotion: reduceMotion) {
            withAnimation(animation) {
                dragSession?.axisTranslation = (session.axisTranslation < 0 ? -1 : 1) * step
            } completion: {
                finish()
            }
        } else {
            finish()
        }
    }

    private func handoffCommittedDragToModel(direction: SwipeDirection) {
        guard let session = dragSession else { return }
        suppressBoardPositionAnimation = true
        dragSession?.phase = .awaitingModelSwap
        let started = game.swipe(from: session.origin, direction: direction)
        if !started {
            suppressBoardPositionAnimation = false
            returnDraggedGems()
            return
        }
        finishCommittedDragIfModelCaughtUp()
    }

    private func finishCommittedDragIfModelCaughtUp() {
        guard let session = dragSession, session.phase == .awaitingModelSwap else { return }
        guard let tile = game.tiles.first(where: { $0.id == session.tileID }) else {
            clearDragSession()
            suppressBoardPositionAnimation = false
            return
        }
        guard tile.position != session.origin else { return }

        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            dragSession = nil
            suppressBoardPositionAnimation = false
        }
    }

    private func returnDraggedGemsThenTap(at position: GridPosition) {
        returnDraggedGems {
            self.game.tap(at: position)
        }
    }

    private func returnDraggedGems(completion: (() -> Void)? = nil) {
        guard dragSession != nil else {
            completion?()
            return
        }
        dragSession?.phase = .returning
        if let animation = MotionPolicy.dragReturnAnimation(reduceMotion: reduceMotion) {
            withAnimation(animation) {
                dragSession?.axisTranslation = 0
            } completion: {
                self.clearDragSession()
                completion?()
            }
        } else {
            clearDragSession()
            completion?()
        }
    }

    private func clearDragSession() {
        dragSession = nil
        suppressBoardPositionAnimation = false
    }

    private func isLiftedDragTile(_ tile: GemTile) -> Bool {
        guard MotionPolicy.allowsDragFollow(reduceMotion: reduceMotion) else { return false }
        return dragSession?.tileID == tile.id
    }

    private func gemZIndex(for tile: GemTile, isDragLifted: Bool) -> Double {
        if isDragLifted { return 4 }
        if birthingSpecialIDs.contains(tile.id) { return MotionPolicy.specialBirthZIndex }
        if dragSession?.neighborID == tile.id { return 3 }
        if game.selected == tile.position || game.hintPositions.contains(tile.position) { return 2 }
        return 1
    }

    /// Keep the newborn special above its neighbors for the birth window, then release the lift.
    private func holdBirthingSpecials(token: Int) {
        birthHoldGeneration += 1
        let generation = birthHoldGeneration
        guard token > 0 else {
            birthingSpecialIDs = []
            return
        }
        birthingSpecialIDs = game.lastCreatedSpecialIDs
        let hold = MotionPolicy.specialBirthEffectDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) {
            guard generation == birthHoldGeneration else { return }
            birthingSpecialIDs = []
        }
    }

    /// Play the latest activation batch above the gems, then clear it after the effect window.
    private func presentActivations(token: Int) {
        activationGeneration += 1
        let generation = activationGeneration
        guard token > 0 else {
            activationEffects = []
            return
        }
        activationEffects = game.lastActivatedSpecials
        let duration = MotionPolicy.specialActivationEffectDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            guard generation == activationGeneration else { return }
            activationEffects = []
        }
    }

    /// Show the latest cascade combo and points at the top of the board, and punch with that combo.
    private func presentCascadeFeedback(token: Int) {
        cascadeFeedbackGeneration += 1
        let generation = cascadeFeedbackGeneration
        punchGeneration += 1
        let currentPunch = punchGeneration

        guard token > 0 else {
            comboBadgeCombo = nil
            cascadePointsValue = nil
            cascadeFeedbackToken = 0
            punch = false
            punchCombo = 1
            return
        }

        let combo = max(game.lastCascadeCombo, 1)
        let points = game.lastCascadePoints
        cascadeFeedbackToken = token
        cascadePointsCombo = combo
        cascadePointsValue = points > 0 ? points : nil
        comboBadgeCombo = MotionPolicy.showsComboBadge(combo: combo) ? combo : nil

        if MotionPolicy.allowsBoardPunch(reduceMotion: reduceMotion) {
            punchCombo = combo
            punch = true
            DispatchQueue.main.asyncAfter(deadline: .now() + MotionPolicy.boardPunchHold) {
                guard currentPunch == punchGeneration else { return }
                punch = false
            }
        }

        let duration = MotionPolicy.comboBadgeDuration
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            guard generation == cascadeFeedbackGeneration else { return }
            comboBadgeCombo = nil
            cascadePointsValue = nil
        }
    }

    @ViewBuilder
    private func cascadeComboOverlay(layout: BoardLayoutMetrics) -> some View {
        VStack(spacing: 4) {
            if let combo = comboBadgeCombo {
                ComboBadgeView(combo: combo, reduceMotion: reduceMotion)
                    .id("combo-badge-\(cascadeFeedbackToken)")
            }
            if let points = cascadePointsValue {
                CascadePointsView(
                    points: points,
                    combo: cascadePointsCombo,
                    reduceMotion: reduceMotion
                )
                .id("cascade-points-\(cascadeFeedbackToken)")
            }
        }
        .padding(.top, max(10, layout.inset * 0.45))
        .frame(width: layout.size.width, height: layout.size.height, alignment: .top)
    }

    /// Play the latest obstacle-hit batch on the struck cells, then clear it after the effect window.
    private func presentObstacleHits(token: Int) {
        obstacleHitGeneration += 1
        let generation = obstacleHitGeneration
        guard token > 0 else {
            obstacleHitEffects = []
            return
        }
        obstacleHitEffects = game.lastObstacleHits
        let duration = MotionPolicy.obstacleHitEffectDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            guard generation == obstacleHitGeneration else { return }
            obstacleHitEffects = []
        }
    }

    private func dragOffset(for tile: GemTile, cell: CGFloat, step: CGFloat) -> CGSize {
        guard MotionPolicy.allowsDragFollow(reduceMotion: reduceMotion) else { return .zero }
        guard let session = dragSession else { return .zero }

        if session.phase == .awaitingModelSwap {
            return committedDragOffset(for: tile, session: session, step: step)
        }

        let signedOffset: CGFloat
        if session.directionIsValid {
            signedOffset = MotionPolicy.dragFollowOffset(
                axisTranslation: session.axisTranslation,
                step: step,
                reduceMotion: reduceMotion
            )
        } else {
            signedOffset = MotionPolicy.resistedDragOffset(
                axisTranslation: session.axisTranslation,
                cell: cell,
                reduceMotion: reduceMotion
            )
        }

        if tile.id == session.tileID {
            return MotionPolicy.dragOffset(axis: session.axis, signedOffset: signedOffset, reduceMotion: reduceMotion)
        }
        if session.directionIsValid, tile.id == session.neighborID {
            return MotionPolicy.dragOffset(axis: session.axis, signedOffset: -signedOffset, reduceMotion: reduceMotion)
        }
        return .zero
    }

    /// After a committed drag, keep the visual swap until the model positions catch up.
    private func committedDragOffset(for tile: GemTile, session: BoardDragSession, step: CGFloat) -> CGSize {
        let sign: CGFloat = session.axisTranslation < 0 ? -1 : 1
        if tile.id == session.tileID, tile.position == session.origin {
            return MotionPolicy.dragOffset(axis: session.axis, signedOffset: sign * step, reduceMotion: reduceMotion)
        }
        if tile.id == session.neighborID, tile.position == session.origin.neighbor(in: session.direction ?? .right) {
            return MotionPolicy.dragOffset(axis: session.axis, signedOffset: -sign * step, reduceMotion: reduceMotion)
        }
        return .zero
    }
}

private struct BoardDragSession {
    var tileID: UUID
    var origin: GridPosition
    var lockedAxis: BoardDragAxis?
    var axis: BoardDragAxis = .horizontal
    var axisTranslation: CGFloat = 0
    var peakDistance: CGFloat = 0
    var direction: SwipeDirection?
    var directionIsValid = false
    var neighborID: UUID?
    var step: CGFloat = 0
    var cell: CGFloat = 0
    var phase: Phase = .tracking

    enum Phase: Equatable {
        case tracking
        case returning
        case committing
        case awaitingModelSwap
    }
}

private struct BoardLayoutMetrics {
    let size: CGSize
    let rows: Int
    let cols: Int
    let theme: BoardTheme
    let cell: CGFloat
    let spacing: CGFloat
    let step: CGFloat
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
        self.step = cell + spacing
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

    var gridWidth: CGFloat {
        CGFloat(cols) * cell + CGFloat(max(cols - 1, 0)) * spacing
    }

    var gridHeight: CGFloat {
        CGFloat(rows) * cell + CGFloat(max(rows - 1, 0)) * spacing
    }

    var gridCenter: CGPoint {
        CGPoint(
            x: origin.x + gridWidth / 2,
            y: origin.y + gridHeight / 2
        )
    }

    func bombAreaSize() -> CGFloat {
        cell * 3 + spacing * 2
    }
}

/// Stripe beam or bomb ring that shows which cells a special just cleared.
private struct SpecialActivationEffectView: View {
    let event: SpecialActivationEvent
    let layout: BoardLayoutMetrics
    let color: Color
    let opacity: Double
    let reduceMotion: Bool

    @State private var progress: CGFloat = 0
    @State private var flashOpacity: Double = 0

    var body: some View {
        ZStack {
            if MotionPolicy.showsSpecialActivationStaticHighlight(reduceMotion: reduceMotion) {
                staticHighlight
            } else {
                switch event.special {
                case .stripeRow:
                    stripeBeam(vertical: false)
                case .stripeCol:
                    stripeBeam(vertical: true)
                case .bomb:
                    bombEffect
                case .none:
                    EmptyView()
                }
            }
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .allowsHitTesting(false)
        .onAppear {
            startEffect()
        }
    }

    @ViewBuilder
    private var staticHighlight: some View {
        switch event.special {
        case .stripeRow:
            highlightBand(vertical: false)
        case .stripeCol:
            highlightBand(vertical: true)
        case .bomb:
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(color.opacity(opacity))
                .frame(width: layout.bombAreaSize(), height: layout.bombAreaSize())
                .position(layout.center(for: event.position))
        case .none:
            EmptyView()
        }
    }

    private func highlightBand(vertical: Bool) -> some View {
        let rowCenter = layout.center(for: GridPosition(row: event.position.row, col: 0))
        let colCenter = layout.center(for: GridPosition(row: 0, col: event.position.col))
        return RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(color.opacity(opacity))
            .frame(
                width: vertical ? layout.cell : layout.gridWidth,
                height: vertical ? layout.gridHeight : layout.cell
            )
            .position(
                x: vertical ? colCenter.x : layout.gridCenter.x,
                y: vertical ? layout.gridCenter.y : rowCenter.y
            )
    }

    private func stripeBeam(vertical: Bool) -> some View {
        let thickness = layout.cell * MotionPolicy.specialActivationBeamThickness
        let thinned = thickness * (
            1 - progress * (1 - MotionPolicy.specialActivationBeamThinScale)
        )
        let rowCenter = layout.center(for: GridPosition(row: event.position.row, col: 0))
        let colCenter = layout.center(for: GridPosition(row: 0, col: event.position.col))
        return Capsule()
            .fill(
                LinearGradient(
                    colors: [.white, color],
                    startPoint: vertical ? .top : .leading,
                    endPoint: vertical ? .bottom : .trailing
                )
            )
            .frame(
                width: vertical ? thinned : layout.gridWidth,
                height: vertical ? layout.gridHeight : thinned
            )
            .opacity(opacity * Double(1 - progress))
            .blendMode(.plusLighter)
            .position(
                x: vertical ? colCenter.x : layout.gridCenter.x,
                y: vertical ? layout.gridCenter.y : rowCenter.y
            )
    }

    private var bombEffect: some View {
        let area = layout.bombAreaSize()
        let ringScale = MotionPolicy.specialActivationBombRingStartScale
            + (1 - MotionPolicy.specialActivationBombRingStartScale) * progress
        return ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(flashOpacity * opacity))
                .frame(width: area, height: area)
                .blendMode(.plusLighter)

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [.white, color],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 3.2
                )
                .frame(width: area, height: area)
                .scaleEffect(ringScale)
                .opacity(opacity * Double(1 - progress))
        }
        .position(layout.center(for: event.position))
    }

    private func startEffect() {
        progress = 0
        flashOpacity = 0
        if MotionPolicy.showsSpecialActivationStaticHighlight(reduceMotion: reduceMotion) {
            return
        }
        if event.special == .bomb {
            flashOpacity = MotionPolicy.specialActivationBombFlashPeakOpacity
            if let flash = MotionPolicy.specialActivationBombFlashAnimation(reduceMotion: reduceMotion) {
                withAnimation(flash) {
                    flashOpacity = 0
                }
            }
        }
        if let animation = MotionPolicy.specialActivationAnimation(reduceMotion: reduceMotion) {
            withAnimation(animation) {
                progress = 1
            }
        }
    }
}

/// Overlay on the struck cell so the hit stays readable after ice, chain, or stone art changes.
private struct ObstacleHitEffectView: View {
    let event: ObstacleHitEvent
    let cell: CGFloat
    let opacity: Double
    let reduceMotion: Bool

    @State private var progress: CGFloat = 0
    @State private var flashOpacity: Double = 0

    var body: some View {
        ZStack {
            if MotionPolicy.showsObstacleHitStaticHighlight(reduceMotion: reduceMotion) {
                staticHighlight
            } else {
                animatedEffect
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            startEffect()
        }
    }

    private var staticHighlight: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(highlightColor.opacity(opacity * 0.42))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(highlightColor.opacity(opacity), lineWidth: 2.4)
            }
            .padding(1.5)
    }

    @ViewBuilder
    private var animatedEffect: some View {
        switch (event.kind, event.outcome) {
        case (.ice, .damaged):
            iceEffect(broken: false)
        case (.ice, .broken):
            iceEffect(broken: true)
        case (.chain, .broken):
            chainEffect(broken: true)
        case (.chain, .resisted):
            chainEffect(broken: false)
        case (.stone, .destroyed):
            stoneEffect(destroyed: true)
        case (.stone, _):
            stoneEffect(destroyed: false)
        default:
            EmptyView()
        }
    }

    private func iceEffect(broken: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(red: 0.62, green: 0.88, blue: 1.0).opacity(flashOpacity * opacity))
                .blendMode(.plusLighter)
                .padding(2)

            IceCrackShape(broken: broken)
                .stroke(
                    Color.white.opacity(opacity * (broken ? 0.95 : 0.78)),
                    style: StrokeStyle(lineWidth: broken ? 1.7 : 1.15, lineCap: .round, lineJoin: .round)
                )
                .padding(cell * 0.16)
                .opacity(Double(min(1, progress * 3)))

            if broken, MotionPolicy.allowsObstacleHitFragments(reduceMotion: reduceMotion) {
                fragments(
                    count: 5,
                    color: Color(red: 0.78, green: 0.94, blue: 1.0),
                    travel: cell * MotionPolicy.obstacleHitFragmentTravel
                )
            }
        }
        .opacity(broken ? Double(1 - progress * 0.35) : 1)
    }

    private func chainEffect(broken: Bool) -> some View {
        let tremble = MotionPolicy.obstacleHitShakeOffset(
            progress: progress,
            kind: .chain,
            outcome: event.outcome,
            reduceMotion: reduceMotion
        )
        return ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(flashOpacity * opacity * 0.7))
                .blendMode(.plusLighter)
                .padding(2)

            ChainHitGlyph()
                .stroke(
                    Color(red: 0.86, green: 0.88, blue: 0.92).opacity(opacity),
                    style: StrokeStyle(lineWidth: 2.1, lineCap: .round)
                )
                .padding(cell * 0.18)
                .offset(x: tremble)
                .opacity(broken ? Double(1 - progress) : Double(1 - progress * 0.15))
        }
    }

    private func stoneEffect(destroyed: Bool) -> some View {
        let shake = MotionPolicy.obstacleHitShakeOffset(
            progress: progress,
            kind: .stone,
            outcome: event.outcome,
            reduceMotion: reduceMotion
        )
        return ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(red: 0.72, green: 0.64, blue: 0.52).opacity(flashOpacity * opacity))
                .padding(2)

            dustPuffs(destroyed: destroyed)
                .offset(x: shake)

            if destroyed, MotionPolicy.allowsObstacleHitFragments(reduceMotion: reduceMotion) {
                fragments(
                    count: 6,
                    color: Color(red: 0.62, green: 0.56, blue: 0.48),
                    travel: cell * (MotionPolicy.obstacleHitFragmentTravel + 0.08)
                )
            }
        }
        .offset(x: shake)
    }

    private func fragments(count: Int, color: Color, travel: CGFloat) -> some View {
        ForEach(0..<count, id: \.self) { index in
            let angle = (Double(index) / Double(count)) * .pi * 2 + 0.4
            RoundedRectangle(cornerRadius: 0.8, style: .continuous)
                .fill(color.opacity(opacity))
                .frame(width: cell * 0.09, height: cell * 0.13)
                .rotationEffect(.radians(angle))
                .offset(
                    x: progress * travel * CGFloat(cos(angle)),
                    y: progress * travel * CGFloat(sin(angle))
                )
                .opacity(Double(1 - progress))
        }
    }

    private func dustPuffs(destroyed: Bool) -> some View {
        let count = destroyed ? 5 : 3
        return ForEach(0..<count, id: \.self) { index in
            let angle = (Double(index) / Double(count)) * .pi * 2
            Circle()
                .fill(Color(red: 0.78, green: 0.72, blue: 0.62).opacity(opacity * 0.7))
                .frame(width: cell * (destroyed ? 0.22 : 0.16), height: cell * (destroyed ? 0.22 : 0.16))
                .offset(
                    x: progress * cell * 0.18 * CGFloat(cos(angle)),
                    y: progress * cell * 0.18 * CGFloat(sin(angle))
                )
                .opacity(Double(max(0, 0.85 - progress)))
        }
    }

    private var highlightColor: Color {
        switch event.kind {
        case .ice:
            return Color(red: 0.55, green: 0.86, blue: 1.0)
        case .chain:
            return Color(red: 0.82, green: 0.84, blue: 0.90)
        case .stone:
            return Color(red: 0.78, green: 0.62, blue: 0.42)
        }
    }

    private func startEffect() {
        progress = 0
        flashOpacity = 0
        if MotionPolicy.showsObstacleHitStaticHighlight(reduceMotion: reduceMotion) {
            return
        }
        flashOpacity = event.kind == .stone ? 0.55 : 0.62
        if let animation = MotionPolicy.obstacleHitAnimation(reduceMotion: reduceMotion) {
            withAnimation(animation) {
                progress = 1
                flashOpacity = 0
            }
        }
    }
}

private struct IceCrackShape: Shape {
    let broken: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        path.move(to: CGPoint(x: w * 0.18, y: h * 0.22))
        path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.48))
        path.addLine(to: CGPoint(x: w * 0.38, y: h * 0.78))
        path.move(to: CGPoint(x: w * 0.46, y: h * 0.48))
        path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.34))
        if broken {
            path.move(to: CGPoint(x: w * 0.22, y: h * 0.62))
            path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.56))
            path.addLine(to: CGPoint(x: w * 0.74, y: h * 0.80))
            path.move(to: CGPoint(x: w * 0.58, y: h * 0.18))
            path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.44))
        }
        return path
    }
}

private struct ChainHitGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let link = min(rect.width, rect.height) * 0.28
        let centers = [
            CGPoint(x: rect.midX - link * 0.7, y: rect.midY - link * 0.15),
            CGPoint(x: rect.midX + link * 0.15, y: rect.midY + link * 0.2),
            CGPoint(x: rect.midX + link * 0.85, y: rect.midY - link * 0.05)
        ]
        for center in centers {
            path.addRoundedRect(
                in: CGRect(x: center.x - link * 0.42, y: center.y - link * 0.28, width: link * 0.84, height: link * 0.56),
                cornerSize: CGSize(width: link * 0.28, height: link * 0.28)
            )
        }
        return path
    }
}

/// Horizontal shake for a surviving stone cell. Reduce Motion keeps the cell still.
private struct ObstacleHitShakeModifier: ViewModifier {
    let event: ObstacleHitEvent?
    let token: Int
    let reduceMotion: Bool
    @State private var progress: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(
                x: event.map {
                    MotionPolicy.obstacleHitShakeOffset(
                        progress: progress,
                        kind: $0.kind,
                        outcome: $0.outcome,
                        reduceMotion: reduceMotion
                    )
                } ?? 0
            )
            .onChange(of: token) { _, _ in
                playShakeIfNeeded()
            }
            .onAppear {
                playShakeIfNeeded()
            }
    }

    private func playShakeIfNeeded() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            progress = 0
        }
        guard event != nil, let animation = MotionPolicy.obstacleHitAnimation(reduceMotion: reduceMotion) else {
            return
        }
        withAnimation(animation) {
            progress = 1
        }
    }
}

/// Combo badge at the top of the board. A new token remounts the view so the pop retriggers.
private struct ComboBadgeView: View {
    let combo: Int
    let reduceMotion: Bool

    @State private var appeared = false
    @State private var exiting = false

    var body: some View {
        Text(L10n.trf("game.combo.badge", combo))
            .font(.system(size: MotionPolicy.comboBadgeFontSize, weight: .black, design: .serif))
            .foregroundStyle(.white)
            .monospacedDigit()
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(MotionPolicy.comboBadgeColor(combo: combo).opacity(0.92))
            )
            .shadow(color: .black.opacity(0.35), radius: 5, y: 2)
            .scaleEffect(badgeScale)
            .offset(y: exiting ? MotionPolicy.comboBadgeExitOffset(reduceMotion: reduceMotion) : 0)
            .opacity(badgeOpacity)
            .accessibilityLabel(L10n.trf("game.combo.badge", combo))
            .onAppear {
                play()
            }
    }

    private var badgeScale: CGFloat {
        let rest = MotionPolicy.comboBadgeScale(combo: combo, reduceMotion: reduceMotion)
        guard MotionPolicy.allowsComboBadgePop(reduceMotion: reduceMotion) else { return rest }
        return appeared ? rest : rest * MotionPolicy.comboBadgePopStartScale
    }

    private var badgeOpacity: Double {
        if exiting { return 0 }
        if MotionPolicy.allowsComboBadgePop(reduceMotion: reduceMotion) {
            return appeared ? 1 : 0.2
        }
        return appeared ? 1 : 0
    }

    private func play() {
        appeared = false
        exiting = false
        if let pop = MotionPolicy.comboBadgePopAnimation(reduceMotion: reduceMotion) {
            withAnimation(pop) {
                appeared = true
            }
        } else {
            withAnimation(MotionPolicy.comboBadgeFadeAnimation(reduceMotion: true)) {
                appeared = true
            }
        }

        let hold = MotionPolicy.comboBadgeHoldDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) {
            withAnimation(MotionPolicy.comboBadgeFadeAnimation(reduceMotion: reduceMotion)) {
                exiting = true
            }
        }
    }
}

/// Floating cascade points. Combo 1 stays smaller and quieter than later combos.
private struct CascadePointsView: View {
    let points: Int
    let combo: Int
    let reduceMotion: Bool

    @State private var appeared = false
    @State private var exiting = false

    var body: some View {
        Text("+\(points)")
            .font(
                .system(
                    size: MotionPolicy.comboPointsFontSize(combo: combo, reduceMotion: reduceMotion),
                    weight: combo <= 1 ? .bold : .black,
                    design: .serif
                )
            )
            .foregroundStyle(.white.opacity(MotionPolicy.comboPointsOpacity(combo: combo)))
            .monospacedDigit()
            .shadow(color: .black.opacity(0.4), radius: 3, y: 1)
            .scaleEffect(MotionPolicy.comboPointsScale(combo: combo, reduceMotion: reduceMotion))
            .offset(y: exiting ? MotionPolicy.comboPointsExitOffset(reduceMotion: reduceMotion) : 0)
            .opacity(pointsOpacity)
            .onAppear {
                play()
            }
    }

    private var pointsOpacity: Double {
        if exiting { return 0 }
        return appeared ? 1 : 0
    }

    private func play() {
        appeared = false
        exiting = false
        withAnimation(MotionPolicy.comboBadgeFadeAnimation(reduceMotion: reduceMotion)) {
            appeared = true
        }

        let hold = MotionPolicy.comboBadgeHoldDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) {
            withAnimation(MotionPolicy.comboBadgeFadeAnimation(reduceMotion: reduceMotion)) {
                exiting = true
            }
        }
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
