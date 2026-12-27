import SwiftUI
import UIKit

// MARK: - Shelf

enum LibraryShelfLayout {
    static func horizontalPadding(regularWidth: Bool) -> CGFloat {
        regularWidth ? 28 : 20
    }

    static func splitColumnWidth(canvasWidth: CGFloat, regularWidth: Bool, spacing: CGFloat = 20) -> CGFloat {
        let inner = max(0, canvasWidth - horizontalPadding(regularWidth: regularWidth) * 2)
        return max(0, (inner - spacing) / 2)
    }
}

struct StoryLibraryView: View {
    @Bindable var progress: LevelProgressStore
    let onBack: () -> Void
    let onOpenBook: (String) -> Void

    private var volumes: [LibraryVolume] {
        LibraryVolume.available(progress: progress)
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold, canvas: canvas)
                } else {
                    VStack(spacing: 0) {
                        header
                            .padding(.horizontal, LibraryShelfLayout.horizontalPadding(regularWidth: canvas.isRegularWidth))
                            .padding(.top, 8)
                            .padding(.bottom, 12)

                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 22) {
                                Text(L10n.tr("library.shelf.caption"))
                                    .font(.system(size: 14, weight: .medium, design: .serif))
                                    .foregroundStyle(.white.opacity(0.7))
                                    .padding(.horizontal, 4)

                                shelf(wide: canvas.isRegularWidth, split: canvas.usesSplitHub)
                            }
                            .padding(.horizontal, LibraryShelfLayout.horizontalPadding(regularWidth: canvas.isRegularWidth))
                            .padding(.bottom, 36)
                            .frame(width: canvas.size.width, alignment: .topLeading)
                        }
                        .frame(width: canvas.size.width)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func foldBody(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                Text(L10n.tr("library.shelf.caption"))
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 20)
                Spacer(minLength: 0)
            }
        } second: {
            ScrollView(showsIndicators: false) {
                shelf(wide: canvas.isRegularWidth, split: false)
                    .padding(.horizontal, 16)
                    .padding(.top, fold.axis == .vertical ? 18 : 8)
                    .padding(.bottom, 16)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            MapGlassHeaderButton(systemImage: "chevron.left", action: onBack)
                .accessibilityLabel(L10n.tr("a11y.back_adventures"))

            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.tr("library.title"))
                    .font(.system(size: 28, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                Text(L10n.tr("library.subtitle"))
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer(minLength: 0)
        }
    }

    private func shelf(wide: Bool, split: Bool) -> some View {
        let topRow = volumes.first.map { top in
            FantasyShelfRow(
                volumes: [top],
                progress: progress,
                onOpen: onOpenBook,
                shelfAsset: "LibraryShelfPlank",
                companion: .lira,
                wide: wide
            )
        }
        let bottomRow = volumes.count > 1
            ? FantasyShelfRow(
                volumes: Array(volumes.dropFirst()),
                progress: progress,
                onOpen: onOpenBook,
                shelfAsset: "LibraryShelfPlankShadow",
                companion: .giandu,
                wide: wide
            )
            : nil

        return VStack(spacing: 20) {
            if split, let topRow, let bottomRow {
                HStack(alignment: .top, spacing: 20) {
                    topRow
                        .frame(minWidth: 0, maxWidth: .infinity)
                    bottomRow
                        .frame(minWidth: 0, maxWidth: .infinity)
                }
            } else {
                if let topRow { topRow }
                if let bottomRow { bottomRow }
            }

            if volumes.allSatisfy({ !$0.isReadable(progress: progress) }) {
                Text(L10n.tr("library.empty"))
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .padding(.top, 8)
    }
}

private enum LibraryShelfCompanion {
    case none
    case lira
    case giandu

    /// Combined character + prop artwork (single cutout).
    var characterAsset: String? {
        switch self {
        case .none: return nil
        case .lira: return "LibraryLiraSitting"
        case .giandu: return "LibraryGianduSitting"
        }
    }

    var figureHeight: CGFloat {
        switch self {
        case .none: return 0
        case .lira: return 108  // wider profile + crystal silhouette
        case .giandu: return 118
        }
    }
}

/// Story volumes on an illustrated shelf stage.
private struct FantasyShelfRow: View {
    let volumes: [LibraryVolume]
    @Bindable var progress: LevelProgressStore
    let onOpen: (String) -> Void
    var shelfAsset: String = "LibraryShelfPlank"
    var companion: LibraryShelfCompanion = .none
    var wide: Bool = false

    private var hasCompanion: Bool { companion != .none }

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottom) {
                Image(shelfAsset)
                    .resizable()
                    .scaledToFill()
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .frame(height: stageHeight)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.92, blue: 0.65).opacity(0.35),
                                        Color.white.opacity(0.08),
                                        Color.black.opacity(0.35)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.1
                            )
                    }
                    .shadow(color: .black.opacity(0.4), radius: 16, y: 8)

                // Centered: book + companion (prop already baked into companion art).
                HStack(alignment: .bottom, spacing: wide ? 18 : 12) {
                    Spacer(minLength: 0)

                    ForEach(Array(volumes.enumerated()), id: \.element.id) { index, volume in
                        shelfBook(volume: volume, index: index)
                    }

                    if let character = companion.characterAsset {
                        companionFigure(asset: character, height: companion.figureHeight)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, wide ? 28 : 16)
                .padding(.bottom, shelfPaddingBottom)
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .frame(height: stageHeight)

            HStack(alignment: .top, spacing: 12) {
                ForEach(volumes) { volume in
                    let cleared = progress.clearedChapterCount(for: volume.adventureID)
                    let isOpen = cleared > 0
                    VStack(spacing: 3) {
                        Text(volume.title)
                            .font(.system(size: 13, weight: .heavy, design: .serif))
                            .foregroundStyle(.white.opacity(isOpen ? 0.95 : 0.45))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

                        Text(
                            isOpen
                                ? L10n.trf("library.book.chapters", cleared)
                                : L10n.tr("library.book.sealed")
                        )
                        .font(.system(size: 11, weight: .semibold, design: .serif))
                        .foregroundStyle(isOpen ? volume.accent.opacity(0.95) : .white.opacity(0.35))
                        .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private var stageHeight: CGFloat {
        let base: CGFloat = hasCompanion ? 248 : 210
        return wide ? base + 36 : base
    }
    private var shelfPaddingBottom: CGFloat { hasCompanion ? 90 : 84 }

    private func companionFigure(asset: String, height: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color.black.opacity(0.42))
                .frame(width: height * 0.55, height: 12)
                .blur(radius: 3)
                .offset(y: 3)

            Image(asset)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(height: height)
                .shadow(color: .black.opacity(0.4), radius: 6, y: 3)
        }
        .offset(y: -6)
        .accessibilityHidden(true)
    }

    private func shelfBook(volume: LibraryVolume, index: Int) -> some View {
        let cleared = progress.clearedChapterCount(for: volume.adventureID)
        let isOpen = cleared > 0
        let tilt: Double = index.isMultiple(of: 2) ? -4 : 3

        return Button {
            guard isOpen else { return }
            onOpen(volume.adventureID)
        } label: {
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(Color.black.opacity(isOpen ? 0.48 : 0.22))
                    .frame(width: 72, height: 14)
                    .blur(radius: 3.5)
                    .offset(y: 4)

                Image(volume.coverAsset)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(height: (hasCompanion ? 118 : 108) + (wide ? 16 : 0))
                    .rotationEffect(.degrees(tilt), anchor: .bottom)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                    .shadow(color: volume.accent.opacity(isOpen ? 0.28 : 0), radius: 10, y: 2)
                    .saturation(isOpen ? 1 : 0.2)
                    .brightness(isOpen ? 0 : -0.2)
                    .overlay {
                        if !isOpen {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                                .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
                        }
                    }
            }
            .offset(y: -6)
        }
        .buttonStyle(PressedButtonStyle())
        .disabled(!isOpen)
        .accessibilityLabel(volume.title)
        .accessibilityHint(
            isOpen
                ? L10n.tr("library.a11y.open_book")
                : L10n.tr("library.book.sealed")
        )
    }
}

// MARK: - Volume model

struct LibraryVolume: Identifiable {
    let adventureID: String
    let title: String
    let coverAsset: String
    let accent: Color
    let alwaysOnShelf: Bool

    var id: String { adventureID }

    @MainActor
    func isReadable(progress: LevelProgressStore) -> Bool {
        progress.clearedChapterCount(for: adventureID) > 0
    }

    @MainActor
    static func available(progress: LevelProgressStore) -> [LibraryVolume] {
        var list: [LibraryVolume] = [
            LibraryVolume(
                adventureID: AdventureID.primordial,
                title: L10n.tr("adventure.primordial.title"),
                coverAsset: "LibraryBookPrimordial",
                accent: Color(red: 0.95, green: 0.55, blue: 0.28),
                alwaysOnShelf: true
            )
        ]

        // Preview the Sea of Shadows volume even while the adventure is locked.
        list.append(
            LibraryVolume(
                adventureID: AdventureID.shadowSea,
                title: L10n.tr("adventure.shadow.title"),
                coverAsset: "LibraryBookShadowSea",
                accent: Color(red: 0.35, green: 0.55, blue: 0.95),
                alwaysOnShelf: true
            )
        )

        return list
    }
}

// MARK: - Reader

struct StoryBookReaderView: View {
    @Bindable var progress: LevelProgressStore
    let adventureID: String
    let onBack: () -> Void

    @State private var pageIndex = 0

    private var pages: [LibraryStoryPage] {
        LibraryStoryPage.build(adventureID: adventureID, progress: progress)
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldReader(fold: fold, canvas: canvas)
                } else if canvas.usesSplitHub {
                    landscapeReader(canvas: canvas)
                } else {
                    stackedReader(canvas: canvas)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background {
                ReaderPagerInsetLock(pageIndex: pageIndex)
            }
        }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-gmBookStory") {
                pageIndex = pages.count > 1 ? 1 : 0
            }
            #endif
            pageIndex = min(pageIndex, max(0, pages.count - 1))
        }
    }

    private func landscapeReader(canvas: DuoCanvas) -> some View {
        VStack(spacing: 0) {
            readerHeader
                .padding(.leading, 28)
                .padding(.trailing, 36)
                .padding(.top, 8)
                .padding(.bottom, 8)

            if pages.isEmpty {
                emptyPages
            } else {
                TabView(selection: $pageIndex) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        landscapePage(page, canvas: canvas)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 4)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                pageChrome
                    .padding(.leading, 32)
                    .padding(.trailing, 40)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
            }
        }
    }

    private func stackedReader(canvas: DuoCanvas) -> some View {
        VStack(spacing: 0) {
            readerHeader
                .padding(.horizontal, canvas.isRegularWidth ? 28 : 18)
                .padding(.top, canvas.isShort ? 4 : 8)
                .padding(.bottom, canvas.isShort ? 6 : 8)

            if pages.isEmpty {
                emptyPages
            } else {
                TabView(selection: $pageIndex) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        ScrollView(showsIndicators: false) {
                            pageContent(page, canvas: canvas)
                                .padding(.horizontal, canvas.isRegularWidth ? 28 : 18)
                                .padding(.bottom, 16)
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                pageChrome
                    .padding(.horizontal, canvas.isRegularWidth ? 32 : 22)
                    .padding(.top, 6)
                    .padding(.bottom, canvas.isShort ? 12 : 24)
            }
        }
    }

    private func foldReader(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                readerHeader
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                if pages.isEmpty {
                    emptyPages
                } else if let page = currentPage {
                    foldPrimary(page, canvas: canvas)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        } second: {
            VStack(spacing: 0) {
                if pages.isEmpty {
                    Spacer()
                } else if let page = currentPage {
                    ScrollView(showsIndicators: false) {
                        foldSecondary(page, canvas: canvas)
                            .padding(.horizontal, 12)
                            .padding(.top, fold.axis == .vertical ? 16 : 8)
                            .padding(.bottom, 8)
                    }
                    pageChrome
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 12)
                }
            }
        }
    }

    private var currentPage: LibraryStoryPage? {
        guard pages.indices.contains(pageIndex) else { return pages.first }
        return pages[pageIndex]
    }

    private var emptyPages: some View {
        VStack {
            Spacer()
            Text(L10n.tr("library.empty"))
                .font(.system(size: 15, weight: .medium, design: .serif))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var readerHeader: some View {
        HStack(spacing: 12) {
            MapGlassHeaderButton(systemImage: "chevron.left", action: onBack)
                .accessibilityLabel(L10n.tr("a11y.back_library"))

            VStack(alignment: .leading, spacing: 2) {
                Text(AdventureCatalog.adventure(id: adventureID)?.title ?? L10n.tr("library.title"))
                    .font(.system(size: 20, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                if !pages.isEmpty {
                    Text(L10n.trf("library.page_of", pageIndex + 1, pages.count))
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .foregroundStyle(.white.opacity(0.55))
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 0)
        }
    }

    private var pageChrome: some View {
        HStack(spacing: 16) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    pageIndex = max(0, pageIndex - 1)
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(pageIndex > 0 ? 0.9 : 0.25))
                    .frame(width: 46, height: 46)
                    .background(.black.opacity(0.35), in: Circle())
            }
            .buttonStyle(PressedButtonStyle())
            .disabled(pageIndex <= 0)
            .accessibilityLabel(L10n.tr("library.a11y.prev_page"))

            Spacer()

            // Soft page dots (cap at a glanceable count).
            HStack(spacing: 5) {
                ForEach(0..<min(pages.count, 9), id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(i == pageIndex ? 0.9 : 0.28))
                        .frame(width: i == pageIndex ? 14 : 6, height: 6)
                }
            }

            Spacer()

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    pageIndex = min(pages.count - 1, pageIndex + 1)
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(pageIndex < pages.count - 1 ? 0.9 : 0.25))
                    .frame(width: 46, height: 46)
                    .background(.black.opacity(0.35), in: Circle())
            }
            .buttonStyle(PressedButtonStyle())
            .disabled(pageIndex >= pages.count - 1)
            .accessibilityLabel(L10n.tr("library.a11y.next_page"))
        }
    }

    @ViewBuilder
    private func pageContent(_ page: LibraryStoryPage, canvas: DuoCanvas) -> some View {
        switch page.kind {
        case .cover(let title, let cleared, let total):
            coverPage(title: title, cleared: cleared, total: total)
        case .story(let chapter, let mode):
            storyPage(chapter: chapter, mode: mode, canvas: canvas)
        }
    }

    @ViewBuilder
    private func foldPrimary(_ page: LibraryStoryPage, canvas: DuoCanvas) -> some View {
        switch page.kind {
        case .cover(let title, let cleared, let total):
            coverPage(title: title, cleared: cleared, total: total, showsHint: false)
        case .story(let chapter, let mode):
            if StoryArt.illustration(for: chapter, mode: mode) != nil {
                splitIllustration(chapter: chapter, mode: mode, twoColumn: canvas.usesTwoColumnLayout)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { parchmentBackground }
            } else {
                storyCopy(chapter: chapter, mode: mode)
                    .background { parchmentBackground }
            }
        }
    }

    @ViewBuilder
    private func foldSecondary(_ page: LibraryStoryPage, canvas: DuoCanvas) -> some View {
        switch page.kind {
        case .cover:
            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.tr("library.cover.hint"))
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.9))
                    .lineSpacing(5)
                Image(systemName: "book.pages.fill")
                    .font(.system(size: 36, weight: .regular))
                    .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.18).opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background { parchmentBackground }
        case .story(let chapter, let mode):
            storyCopy(chapter: chapter, mode: mode)
                .background { parchmentBackground }
        }
    }

    private func coverPage(title: String, cleared: Int, total: Int, showsHint: Bool = true, framed: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.tr("library.cover.eyebrow"))
                .font(.system(size: 12, weight: .bold, design: .serif))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.85, green: 0.55, blue: 0.18),
                            Color(red: 1.0, green: 0.78, blue: 0.35)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            Text(title)
                .font(.system(size: 28, weight: .black, design: .serif))
                .foregroundStyle(Color(red: 0.16, green: 0.11, blue: 0.08))

            Text(L10n.trf("library.cover.progress", cleared, total))
                .font(.system(size: 15, weight: .medium, design: .serif))
                .monospacedDigit()
                .italic()
                .foregroundStyle(Color(red: 0.38, green: 0.28, blue: 0.18).opacity(0.85))

            if showsHint {
                Rectangle()
                    .fill(Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.35))
                    .frame(height: 1)

                Text(L10n.tr("library.cover.hint"))
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.9))
                    .lineSpacing(5)

                Spacer(minLength: 12)

                Image(systemName: "book.pages.fill")
                    .font(.system(size: 36, weight: .regular))
                    .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.18).opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: showsHint ? 280 : 0, alignment: .topLeading)
        .background {
            if framed { parchmentBackground }
        }
    }

    @ViewBuilder
    private func landscapePage(_ page: LibraryStoryPage, canvas: DuoCanvas) -> some View {
        switch page.kind {
        case .cover(let title, let cleared, let total):
            landscapeCover(title: title, cleared: cleared, total: total)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .story(let chapter, let mode):
            landscapeStory(chapter: chapter, mode: mode)
        }
    }

    private func landscapeCover(title: String, cleared: Int, total: Int) -> some View {
        let coverAsset = adventureID == AdventureID.shadowSea ? "LibraryBookShadowSea" : "LibraryBookPrimordial"
        return HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                coverPage(title: title, cleared: cleared, total: total, showsHint: false, framed: false)
                Image(coverAsset)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 22)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            Rectangle()
                .fill(Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.28))
                .frame(width: 1)
                .padding(.vertical, 22)

            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.tr("library.cover.hint"))
                    .font(.system(size: 18, weight: .regular, design: .serif))
                    .foregroundStyle(Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.9))
                    .lineSpacing(6)
                Spacer(minLength: 8)
                Image(systemName: "book.pages.fill")
                    .font(.system(size: 44, weight: .regular))
                    .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.18).opacity(0.45))
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 8)
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { parchmentBackground }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func landscapeStory(chapter: ChapterDefinition, mode: ChapterStoryMode) -> some View {
        GeometryReader { geo in
            HStack(alignment: .center, spacing: 0) {
                splitIllustration(chapter: chapter, mode: mode, twoColumn: true)
                    .frame(width: geo.size.width * 0.54, height: geo.size.height)
                Rectangle()
                    .fill(Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.28))
                    .frame(width: 1)
                    .padding(.vertical, 18)
                ScrollView(showsIndicators: false) {
                    storyCopy(chapter: chapter, mode: mode)
                }
                .frame(width: max(0, geo.size.width * 0.46 - 1), height: geo.size.height)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { parchmentBackground }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func storyPage(chapter: ChapterDefinition, mode: ChapterStoryMode, canvas: DuoCanvas) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            storyIllustration(chapter: chapter, mode: mode, canvas: canvas)
            storyCopy(chapter: chapter, mode: mode)
        }
        .background { parchmentBackground }
    }

    @ViewBuilder
    private func splitIllustration(chapter: ChapterDefinition, mode: ChapterStoryMode, twoColumn: Bool) -> some View {
        if let art = StoryArt.illustration(for: chapter, mode: mode, twoColumn: twoColumn) {
            if twoColumn {
                DissolvedStoryPlate(name: art)
            } else {
                filledIllustration(named: art)
            }
        }
    }

    private func filledIllustration(named art: String) -> some View {
        GeometryReader { geo in
            ZStack {
                Image(art)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .blur(radius: 20)
                    .overlay(Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.22))

                Image(art)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: max(0, geo.size.width - 20), height: max(0, geo.size.height - 20))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func storyIllustration(chapter: ChapterDefinition, mode: ChapterStoryMode, canvas: DuoCanvas) -> some View {
        if let art = StoryArt.illustration(for: chapter, mode: mode, twoColumn: false) {
            Color.clear
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: canvas.isShort ? min(128, canvas.size.height * 0.22) : 280)
                .overlay {
                    Image(art)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .overlay(alignment: .bottom) {
                    LinearGradient(
                        colors: [
                            .clear,
                            Color(red: 0.95, green: 0.90, blue: 0.78)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 56)
                }
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 26,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 26,
                        style: .continuous
                    )
                )
        }
    }

    private func storyCopy(chapter: ChapterDefinition, mode: ChapterStoryMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(
                mode == .intro
                    ? L10n.trf("story.chapter_n", chapter.id)
                    : L10n.tr("story.completed")
            )
            .font(.system(size: 12, weight: .bold, design: .serif))
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.85, green: 0.55, blue: 0.18),
                        Color(red: 1.0, green: 0.78, blue: 0.35)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )

            Text(chapter.title)
                .font(.system(size: 28, weight: .black, design: .serif))
                .foregroundStyle(Color(red: 0.16, green: 0.11, blue: 0.08))

            Text(chapter.subtitle)
                .font(.system(size: 15, weight: .medium, design: .serif))
                .italic()
                .foregroundStyle(Color(red: 0.38, green: 0.28, blue: 0.18).opacity(0.85))

            Rectangle()
                .fill(Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.35))
                .frame(height: 1)
                .padding(.vertical, 2)

            Text(mode == .intro ? chapter.introStory : chapter.outroStory)
                .font(.system(size: 16, weight: .regular, design: .serif))
                .foregroundStyle(Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.92))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 22)
    }

    private var parchmentBackground: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.97, green: 0.93, blue: 0.84),
                        Color(red: 0.93, green: 0.87, blue: 0.74),
                        Color(red: 0.90, green: 0.82, blue: 0.66)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.92, blue: 0.65).opacity(0.7),
                                Color(red: 0.55, green: 0.38, blue: 0.18).opacity(0.45),
                                Color(red: 0.35, green: 0.24, blue: 0.12).opacity(0.35)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            }
            .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
    }
}

struct LibraryStoryPage: Identifiable {
    enum Kind {
        case cover(title: String, cleared: Int, total: Int)
        case story(ChapterDefinition, ChapterStoryMode)
    }

    let id: String
    let kind: Kind

    @MainActor
    static func build(adventureID: String, progress: LevelProgressStore) -> [LibraryStoryPage] {
        let chapters = LevelCatalog.chapters(for: adventureID)
        let cleared = chapters.filter { progress.isChapterCleared($0.id, adventureID: adventureID) }
        guard !cleared.isEmpty else { return [] }

        let title = AdventureCatalog.adventure(id: adventureID)?.title ?? L10n.tr("library.title")
        var pages: [LibraryStoryPage] = [
            LibraryStoryPage(
                id: "cover-\(adventureID)",
                kind: .cover(title: title, cleared: cleared.count, total: chapters.count)
            )
        ]

        for chapter in cleared {
            pages.append(
                LibraryStoryPage(
                    id: "\(adventureID)-\(chapter.id)-intro",
                    kind: .story(chapter, .intro)
                )
            )
            pages.append(
                LibraryStoryPage(
                    id: "\(adventureID)-\(chapter.id)-outro",
                    kind: .story(chapter, .outro)
                )
            )
        }
        return pages
    }
}

/// Duo's trailing camera inset can stick on the page TabView while the reader slides in.
/// The reader is already laid out inside the safe canvas, so the pager must ignore that inset
/// and rest on page 0 instead of keeping the leftover offset.
private struct ReaderPagerInsetLock: UIViewRepresentable {
    var pageIndex: Int

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        scheduleLock(from: view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        scheduleLock(from: uiView)
    }

    private func scheduleLock(from view: UIView) {
        for delay in [0.0, 0.05, 0.3, 0.8, 1.4] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                lockPager(from: view)
            }
        }
    }

    private func lockPager(from view: UIView) {
        guard var root = view.superview ?? view.window else { return }
        while let parent = root.superview, parent is UIWindow == false {
            root = parent
        }
        lock(in: root)
    }

    private func lock(in view: UIView) {
        if let scroll = view as? UIScrollView, scroll.isPagingEnabled, scroll.bounds.width > 1 {
            scroll.contentInsetAdjustmentBehavior = .never
            scroll.contentInset = .zero
            let pageWidth = scroll.bounds.width
            let leftover = scroll.contentOffset.x
            if pageIndex == 0,
               !scroll.isTracking, !scroll.isDragging, !scroll.isDecelerating,
               leftover > 0.5, leftover < pageWidth * 0.5 {
                scroll.contentOffset = .zero
            }
        }
        for child in view.subviews {
            lock(in: child)
        }
    }
}


