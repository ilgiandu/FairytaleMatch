import SwiftUI

// MARK: - Shelf

struct StoryLibraryView: View {
    @Bindable var progress: LevelProgressStore
    let onBack: () -> Void
    let onOpenBook: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var coversAppeared = false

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
                    let inset: CGFloat = canvas.isRegularWidth ? 28 : 20
                    VStack(spacing: 0) {
                        header
                            .padding(.horizontal, inset)
                            .padding(.top, 8)
                            .padding(.bottom, 12)

                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 22) {
                                Text(L10n.tr("library.shelf.caption"))
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                                    .padding(.horizontal, 4)

                                shelf(contentWidth: max(0, geo.size.width - inset * 2))
                            }
                            .padding(.horizontal, inset)
                            .padding(.bottom, 36)
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            coversAppeared = true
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
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 20)
                Spacer(minLength: 0)
            }
        } second: {
            ScrollView(showsIndicators: false) {
                shelf(contentWidth: max(0, fold.second.width - 32))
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
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.tr("library.subtitle"))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func shelf(contentWidth: CGFloat) -> some View {
        let columns = LibraryCoverLayout.columnCount(
            width: contentWidth,
            volumeCount: volumes.count
        )
        let rows = LibraryCoverLayout.rows(volumes: volumes, columns: columns)

        return VStack(spacing: 22) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 16) {
                    ForEach(row) { volume in
                        LibraryStoryCover(
                            volume: volume,
                            progress: progress,
                            index: volumes.firstIndex(where: { $0.id == volume.id }) ?? 0,
                            appeared: coversAppeared,
                            reduceMotion: reduceMotion,
                            onOpen: onOpenBook
                        )
                        .frame(maxWidth: .infinity)
                    }

                    if row.count < columns {
                        ForEach(0..<(columns - row.count), id: \.self) { _ in
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }

            if volumes.allSatisfy({ !$0.isReadable(progress: progress) }) {
                Text(L10n.tr("library.empty"))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
    }
}

/// Places two covers as a pair and leaves a third story on the same grid.
enum LibraryCoverLayout {
    static func columnCount(width: CGFloat, volumeCount: Int) -> Int {
        let count = max(volumeCount, 1)
        if width >= 980, count >= 3 {
            return min(3, count)
        }
        if width >= 340 {
            return min(2, count)
        }
        return 1
    }

    static func rows(volumes: [LibraryVolume], columns: Int) -> [[LibraryVolume]] {
        let size = max(columns, 1)
        return stride(from: 0, to: volumes.count, by: size).map { start in
            Array(volumes[start..<min(start + size, volumes.count)])
        }
    }
}

/// One story as a fairy-tale book: existing cover art, title, and progress.
private struct LibraryStoryCover: View {
    let volume: LibraryVolume
    @Bindable var progress: LevelProgressStore
    let index: Int
    let appeared: Bool
    let reduceMotion: Bool
    let onOpen: (String) -> Void

    private var clearedChapters: Int {
        progress.clearedChapterCount(for: volume.adventureID)
    }

    private var totalChapters: Int {
        LevelCatalog.chapters(for: volume.adventureID).count
    }

    private var isOpen: Bool {
        volume.isReadable(progress: progress)
    }

    private var isAdventureLocked: Bool {
        !progress.isAdventurePlayable(id: volume.adventureID)
    }

    var body: some View {
        Button {
            guard isOpen else { return }
            onOpen(volume.adventureID)
        } label: {
            VStack(spacing: 10) {
                coverArt

                Text(volume.title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white.opacity(isOpen ? 0.96 : 0.55))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)

                progressBlock
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .buttonStyle(PressedButtonStyle())
        .disabled(!isOpen)
        .opacity(MotionPolicy.libraryCoverOpacity(appeared: appeared, reduceMotion: reduceMotion))
        .animation(
            MotionPolicy.libraryCoverAnimation(index: index, reduceMotion: reduceMotion),
            value: appeared
        )
        .accessibilityLabel(volume.title)
        .accessibilityHint(
            isOpen
                ? L10n.tr("library.a11y.open_book")
                : L10n.tr("library.book.sealed")
        )
        .accessibilityValue(accessibilityProgress)
    }

    private var coverArt: some View {
        Image(volume.coverAsset)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .shadow(color: .black.opacity(isOpen ? 0.28 : 0.16), radius: 8, y: 4)
            .saturation(isOpen ? 1 : 0.2)
            .brightness(isOpen ? 0 : -0.2)
            .overlay {
                if !isOpen {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.55), radius: 3, y: 1)
                }
            }
            .accessibilityHidden(true)
    }

    private var progressBlock: some View {
        VStack(spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: "star.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isOpen ? Color.yellow : Color.white.opacity(0.4))
                Text("\(progress.totalStars(for: volume.adventureID))/\(progress.maxStars(for: volume.adventureID))")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(isOpen ? 0.9 : 0.45))
            }

            Text(L10n.trf("library.cover.progress", clearedChapters, totalChapters))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(isOpen ? volume.accent.opacity(0.95) : .white.opacity(0.4))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let status = statusText {
                Text(status)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var statusText: String? {
        if isAdventureLocked, volume.adventureID == AdventureID.shadowSea {
            return L10n.tr("adventure.shadow.coming")
        }
        if !isOpen {
            return L10n.tr("library.book.sealed")
        }
        return nil
    }

    private var accessibilityProgress: String {
        let stars = "\(progress.totalStars(for: volume.adventureID))/\(progress.maxStars(for: volume.adventureID))"
        let chapters = L10n.trf("library.cover.progress", clearedChapters, totalChapters)
        if let status = statusText {
            return "\(stars), \(chapters), \(status)"
        }
        return "\(stars), \(chapters)"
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
                .font(.system(size: 15, weight: .medium, design: .rounded))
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
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                if !pages.isEmpty {
                    Text(L10n.trf("library.page_of", pageIndex + 1, pages.count))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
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
                .font(.system(size: 12, weight: .bold, design: .rounded))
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
            .font(.system(size: 12, weight: .bold, design: .rounded))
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
