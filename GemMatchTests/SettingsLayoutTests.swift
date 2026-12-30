import XCTest
@testable import GemMatch

@MainActor
final class SettingsLayoutTests: XCTestCase {
    func testPoseFamiliesMatchTheDeclaredCanvases() {
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 402, height: 778)), .compactPortrait)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 382, height: 644)), .compactPortrait)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 669, height: 835)), .largePortrait)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 834, height: 1194)), .largePortrait)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 778, height: 402)), .compactLandscape)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 874, height: 402)), .compactLandscape)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 951, height: 553)), .largeLandscape)
        XCTAssertEqual(SettingsLayout.family(for: CGSize(width: 1194, height: 834)), .largeLandscape)
    }

    func testDeclaredPosesKeepTheRequestedColumnFamilies() {
        let poses: [(String, CGSize, SettingsPlacement)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), .singleColumn),
            ("duoClosed", CGSize(width: 382, height: 644), .singleColumn),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), .centeredColumn),
            ("iPadPortrait", CGSize(width: 834, height: 1194), .centeredColumn),
            ("classicLandscape", CGSize(width: 778, height: 402), .twoColumns),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), .twoColumns),
            ("iPadLandscape", CGSize(width: 1194, height: 834), .twoColumns)
        ]

        for (name, canvas, placement) in poses {
            let metrics = SettingsLayout.metrics(for: canvas)
            XCTAssertEqual(
                SettingsLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: false),
                placement,
                name
            )
            XCTAssertEqual(
                SettingsLayout.placement(for: canvas, verticalHinge: true, horizontalHinge: false),
                .hingePanes,
                name
            )
            XCTAssertEqual(
                SettingsLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: true),
                .hingePanes,
                name
            )
            XCTAssertGreaterThanOrEqual(
                metrics.panelPaddingHorizontal,
                DailyLayout.panelOrnamentHorizontal + 28,
                name
            )
            XCTAssertGreaterThanOrEqual(
                metrics.panelPaddingVertical,
                DailyLayout.panelOrnamentVertical + 24,
                name
            )

            switch metrics.family {
            case .compactPortrait:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertEqual(metrics.columnMaxWidth, canvas.width - metrics.contentPadding * 2, accuracy: 0.5, name)
            case .largePortrait:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertLessThanOrEqual(metrics.columnMaxWidth, SettingsLayout.largePortraitColumnCap, name)
                XCTAssertLessThanOrEqual(metrics.columnMaxWidth, canvas.width - metrics.contentPadding * 2 + 0.5, name)
                if canvas.width >= 800 {
                    XCTAssertLessThan(metrics.columnMaxWidth + metrics.contentPadding * 2, canvas.width, name)
                }
            case .compactLandscape, .largeLandscape:
                XCTAssertTrue(metrics.usesTwoColumns, name)
                XCTAssertTrue(metrics.columnsScrollIndependently, name)
                let leading = metrics.columnMaxWidth
                let trailing = max(0, (metrics.contentWidth - metrics.columnGap) / 2)
                XCTAssertEqual(leading, trailing, accuracy: 0.5, name)
                XCTAssertGreaterThan(leading - metrics.panelPaddingHorizontal * 2, 100, name)
            }
        }
    }

    func testSettingsSourcesDeclareNoSystemSymbolsAndKeepExistingCopy() throws {
        let files = ["SettingsView.swift", "SettingsLayout.swift"]
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("GemMatch")

        for file in files {
            let source = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            XCTAssertFalse(source.contains("systemName"), file)
            XCTAssertFalse(source.contains("Image(systemName"), file)
            XCTAssertFalse(source.contains(".orange"), file)
            XCTAssertFalse(source.contains("Color.orange"), file)
            XCTAssertFalse(source.contains("Color.green"), file)
            XCTAssertFalse(source.contains("lineLimit"), file)
            XCTAssertFalse(source.contains("IconGuide"), file)
            XCTAssertFalse(source.contains("IconRestart"), file)
        }

        let view = try String(contentsOf: root.appendingPathComponent("SettingsView.swift"), encoding: .utf8)
        XCTAssertTrue(view.contains("StorybookPanel"))
        XCTAssertTrue(view.contains("StorybookIconAsset.sealCheck"))
        XCTAssertTrue(view.contains("SettingsLanguageSeal"))
        XCTAssertEqual(SettingsLayout.languageSealVisibleSide, 30)
        XCTAssertEqual(
            SettingsLayout.languageSealDrawnSide * SettingsLayout.languageSealArtworkFill,
            SettingsLayout.languageSealVisibleSide,
            accuracy: 0.01
        )
        XCTAssertLessThanOrEqual(SettingsLayout.languageSealVisibleSide, 44)
        XCTAssertTrue(view.contains("StorybookIconAsset.gameCenter"))
        XCTAssertTrue(view.contains("StorybookIconAsset.chevron"))
        XCTAssertTrue(view.contains("SettingsGoldToggleStyle"))
        XCTAssertTrue(view.contains("fixedSize(horizontal: false, vertical: true)"))
        XCTAssertTrue(view.contains("isPrivacyOptionsRequired"))
        XCTAssertTrue(view.contains("settings.privacy"))
        XCTAssertTrue(view.contains("settings.game_center.leaderboards"))
        XCTAssertTrue(view.contains("actionRow("))
        XCTAssertTrue(view.contains("foldBody(fold:"))
        XCTAssertTrue(view.contains("sections(.leading"))
        XCTAssertTrue(view.contains("sections(.trailing"))
        XCTAssertTrue(view.contains("#if DEBUG"))
        XCTAssertTrue(view.contains("design: .serif"))
        XCTAssertFalse(view.contains("centeredFoldBody"))
    }

    func testSettingsCopyStaysOnTheExistingLocalizedKeys() {
        let previous = L10n.languageCode
        defer { L10n.languageCode = previous }

        L10n.languageCode = "it"
        XCTAssertEqual(L10n.tr("settings.title"), "Impostazioni")
        XCTAssertEqual(L10n.tr("settings.done"), "Fine")
        XCTAssertEqual(L10n.tr("settings.audio"), "Audio")
        XCTAssertEqual(L10n.tr("settings.language"), "Lingua")
        XCTAssertEqual(L10n.tr("settings.notifications"), "Notifiche")
        XCTAssertEqual(L10n.tr("settings.privacy"), "Privacy")
        XCTAssertEqual(L10n.tr("settings.game_center"), "Game Center")
        XCTAssertEqual(L10n.tr("settings.game_center.leaderboards"), "Classifiche")

        L10n.languageCode = "en"
        XCTAssertEqual(L10n.tr("settings.title"), "Settings")
        XCTAssertEqual(L10n.tr("settings.done"), "Done")
        XCTAssertEqual(L10n.tr("settings.audio"), "Audio")
        XCTAssertEqual(L10n.tr("settings.language"), "Language")
        XCTAssertEqual(L10n.tr("settings.notifications"), "Notifications")
        XCTAssertEqual(L10n.tr("settings.privacy"), "Privacy")
        XCTAssertEqual(L10n.tr("settings.game_center"), "Game Center")
        XCTAssertEqual(L10n.tr("settings.game_center.leaderboards"), "Leaderboards")
    }
}
