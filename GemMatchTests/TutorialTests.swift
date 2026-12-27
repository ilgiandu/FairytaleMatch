import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class TutorialTests: XCTestCase {
    private var previousLanguageCode: String!

    override func setUp() async throws {
        try await super.setUp()
        previousLanguageCode = L10n.languageCode
    }

    override func tearDown() async throws {
        L10n.languageCode = previousLanguageCode
        try await super.tearDown()
    }

    func testTutorialIconsAreBundledWithAlpha() {
        let names = [
            "IconTutorialSwap",
            "IconTutorialSpecial",
            "IconTutorialObstacle",
            "IconTutorialStory"
        ]
        for name in names {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing tutorial icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testTutorialCopyIsLocalizedInItalianAndEnglish() {
        let expected: [(String, String, String)] = [
            ("tutorial.p1.title", "Scorri e abbina", "Swipe and match"),
            ("tutorial.p1.text", "Trascina una gemma verso una vicina e allinea 3 o più dello stesso colore. Ogni livello ha un obiettivo: raggiungilo prima di finire le mosse.", "Drag a gem onto a neighbor and match 3 or more of the same color. Every level has a goal: reach it before you run out of moves."),
            ("tutorial.p2.title", "Crea le speciali", "Create specials"),
            ("tutorial.p2.text", "4 in fila crea una freccia, 5 una bomba. Scambiale tra loro per effetti ancora più grandi.", "Match 4 to create an arrow, 5 for a bomb. Swap specials together for even bigger effects."),
            ("tutorial.p3.title", "Ostacoli e aiuti", "Obstacles and helpers"),
            ("tutorial.p3.text", "Ghiaccio, catene e gli ostacoli del mare bloccano la board: rompili abbinando vicino a loro. Gli aiuti sotto la board ti salvano quando sei in difficoltà.", "Ice, chains and sea obstacles block the board: break them by matching next to them. The helpers below the board save you when you are stuck."),
            ("tutorial.p4.title", "Due storie da vivere", "Two stories to live"),
            ("tutorial.p4.text", "Completa i capitoli di Lira per sbloccare l'avventura in mare di Giandu. Ogni ostacolo nuovo ti verrà presentato quando compare.", "Complete Lira's chapters to unlock Giandu's sea adventure. Every new obstacle will be introduced when it appears."),
            ("tutorial.skip", "Salta", "Skip"),
            ("tutorial.next", "Avanti", "Next"),
            ("tutorial.start", "Inizia a giocare", "Start playing")
        ]

        for (key, italian, english) in expected {
            L10n.languageCode = "it"
            XCTAssertEqual(L10n.tr(key), italian, key)
            L10n.languageCode = "en"
            XCTAssertEqual(L10n.tr(key), english, key)
        }
    }
}
