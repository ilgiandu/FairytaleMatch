import SwiftUI
import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class TutorialSkipHitTests: XCTestCase {
    private var previousLanguageCode: String!

    override func setUp() async throws {
        try await super.setUp()
        previousLanguageCode = L10n.languageCode
        L10n.languageCode = "it"
    }

    override func tearDown() async throws {
        L10n.languageCode = previousLanguageCode
        try await super.tearDown()
    }

    func testSkipHitTargetIsAtLeastFortyFourPointsAndClearsPager() {
        let poses: [(String, CGSize)] = [
            ("portraitCompact", CGSize(width: 393, height: 852)),
            ("portraitLarge", CGSize(width: 430, height: 932)),
            ("landscapeCompact", CGSize(width: 852, height: 393)),
            ("landscapeLarge", CGSize(width: 932, height: 430)),
            ("shortPhone", CGSize(width: 375, height: 667)),
            ("shortLandscape", CGSize(width: 667, height: 375)),
            ("duoClosed", CGSize(width: 418, height: 450)),
            ("duoOpenPortrait", CGSize(width: 621, height: 680)),
            ("duoOpenLandscape", CGSize(width: 890, height: 400))
        ]

        for (name, size) in poses {
            assertSkipHittable(pose: name, size: size)
        }
    }

    private func assertSkipHittable(pose: String, size: CGSize) {
        let host = UIHostingController(rootView: TutorialView(onFinish: {}))
        host.view.frame = CGRect(origin: .zero, size: size)
        let window = UIWindow(frame: host.view.frame)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        host.view.layoutIfNeeded()

        defer {
            window.isHidden = true
            window.rootViewController = nil
        }

        guard let skip = findAccessibility(in: host.view, label: L10n.tr("tutorial.skip")) else {
            return XCTFail("\(pose): missing Salta")
        }
        guard let next = findAccessibility(in: host.view, label: L10n.tr("tutorial.next")) else {
            return XCTFail("\(pose): missing Avanti")
        }

        let skipFrame = host.view.convert(skip.accessibilityFrame, from: nil)
        let nextFrame = host.view.convert(next.accessibilityFrame, from: nil)

        XCTAssertGreaterThanOrEqual(skipFrame.width, 44, "\(pose): skip width \(skipFrame.width)")
        XCTAssertGreaterThanOrEqual(skipFrame.height, 44, "\(pose): skip height \(skipFrame.height)")
        XCTAssertGreaterThanOrEqual(nextFrame.height, 44, "\(pose): next height \(nextFrame.height)")

        let pagerFrames = scrollViews(in: host.view).map { $0.convert($0.bounds, to: host.view) }
        XCTAssertFalse(pagerFrames.isEmpty, "\(pose): missing page TabView")
        for pager in pagerFrames {
            XCTAssertFalse(
                pager.intersects(skipFrame),
                "\(pose): pager \(pager) overlaps skip \(skipFrame)"
            )
        }

        let corners = [
            CGPoint(x: skipFrame.midX, y: skipFrame.midY),
            CGPoint(x: skipFrame.minX + 2, y: skipFrame.minY + 2),
            CGPoint(x: skipFrame.maxX - 2, y: skipFrame.minY + 2),
            CGPoint(x: skipFrame.minX + 2, y: skipFrame.maxY - 2),
            CGPoint(x: skipFrame.maxX - 2, y: skipFrame.maxY - 2)
        ]
        for point in corners {
            let hit = host.view.hitTest(point, with: nil)
            XCTAssertFalse(
                isPagerHit(hit),
                "\(pose): hit \(point) landed on pager \(String(describing: hit))"
            )
            XCTAssertNotNil(hit, "\(pose): hit \(point) missed the tutorial")
        }
    }

    private func findAccessibility(in view: UIView, label: String) -> NSObject? {
        if view.isAccessibilityElement, view.accessibilityLabel == label {
            return view
        }
        let count = view.accessibilityElementCount()
        if count != NSNotFound && count > 0 {
            for index in 0..<count {
                if let found = element(view.accessibilityElement(at: index), label: label) {
                    return found
                }
            }
        }
        for subview in view.subviews {
            if let found = findAccessibility(in: subview, label: label) {
                return found
            }
        }
        return nil
    }

    private func element(_ element: Any?, label: String) -> NSObject? {
        guard let object = element as? NSObject else { return nil }
        if object.accessibilityLabel == label { return object }
        let count = object.accessibilityElementCount()
        if count != NSNotFound && count > 0 {
            for index in 0..<count {
                if let found = self.element(object.accessibilityElement(at: index), label: label) {
                    return found
                }
            }
        }
        return nil
    }

    private func scrollViews(in view: UIView) -> [UIView] {
        var result: [UIView] = view is UIScrollView ? [view] : []
        for subview in view.subviews {
            result.append(contentsOf: scrollViews(in: subview))
        }
        return result
    }

    private func isPagerHit(_ view: UIView?) -> Bool {
        var current = view
        while let node = current {
            if node is UIScrollView { return true }
            let name = String(describing: type(of: node))
            if name.contains("Paging") || name.contains("ViewList_View") { return true }
            current = node.superview
        }
        return false
    }
}
