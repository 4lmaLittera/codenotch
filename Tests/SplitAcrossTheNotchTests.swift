import XCTest
import SwiftUI
@testable import Codenotch

/// Rings split either side of the Mac's own notch by a per-provider setting,
/// and the ring size beside it.
@MainActor
final class SplitAcrossTheNotchTests: XCTestCase {
    private struct Notched: ScreenDescribing {
        var frameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var visibleFrameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var hardwareNotch: HardwareNotch? { HardwareNotch(width: 220, height: 38) }
        var displayIdentifier: String? { nil }
    }
    private struct Plain: ScreenDescribing {
        var frameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var visibleFrameValue = CGRect(x: 0, y: 0, width: 1800, height: 1169)
        var displayIdentifier: String? { nil }
    }

    private func model(_ screen: ScreenDescribing, sides: [String: NotchSide] = [:],
                       count: Int = 3, offset: CGFloat = 0) -> NotchViewModel {
        let m = NotchViewModel()
        m.edge = .top
        m.alongOffset = offset
        m.notchSides = sides
        m.snapshots = (0..<count).map {
            ProviderSnapshot(id: "p\($0)", displayName: "P", glyph: .claude,
                             fidelity: .official, status: .ok, windows: [])
        }
        m.adopt(screen: screen)
        m.isExpanded = true
        return m
    }

    private func far(_ m: NotchViewModel) throws -> NotchViewModel.Wing {
        try XCTUnwrap(m.wings.first { $0.id == 1 })
    }

    func testNoSidesChosenKeepsEveryRingOnOneCopy() {
        let m = model(Notched())
        XCTAssertFalse(m.splitsAcrossCutout)
        XCTAssertEqual(m.wings.filter(\.carriesCells).count, 1)
        XCTAssertEqual(m.carriedCellCount, 3)
    }

    func testAskingForTheSameSideAsTheNotchChangesNothing() {
        // Put down on the right, so "right" is where they already are.
        let m = model(Notched(), sides: ["p1": .right])
        XCTAssertFalse(m.cellWing.onTheLeft)
        XCTAssertFalse(m.splitsAcrossCutout)
    }

    func testOneRingAskedLeftIsDrawnOnTheLeftCopy() throws {
        let m = model(Notched(), sides: ["p1": .left])
        XCTAssertTrue(m.splitsAcrossCutout)
        XCTAssertEqual(m.wings.filter(\.carriesCells).count, 2, "both copies carry rings")
        XCTAssertEqual(m.carriedCellCount, 2)
        XCTAssertEqual(m.farCellCount, 1)

        let carrying = m.cellWing, other = try far(m)
        XCTAssertFalse(carrying.onTheLeft)
        XCTAssertTrue(other.onTheLeft)
        XCTAssertEqual(carrying.length, m.shapeLength(cellCount: 2) * m.sizeScale, accuracy: 0.001)
        XCTAssertEqual(other.length, m.shapeLength(cellCount: 1) * m.sizeScale, accuracy: 0.001)

        XCTAssertTrue(m.wing(other, draws: m.snapshots[1]))
        XCTAssertFalse(m.wing(carrying, draws: m.snapshots[1]))
        XCTAssertTrue(m.wing(carrying, draws: m.snapshots[0]))
        XCTAssertTrue(m.wing(carrying, draws: m.snapshots[2]))
        XCTAssertEqual(m.localIndex(of: 2), 1, "p2 is the second ring on its copy")

        // Every ring sits inside the copy that draws it.
        for index in m.snapshots.indices {
            let along = m.ringAlong(index: index, in: m.cellWing)
            let wing = m.isFar(index: index) ? other : carrying
            XCTAssertNotNil(m.alongWithin(along, of: wing), "ring \(index) is off its copy")
        }
    }

    /// The far copy is the mirror of the carrying one: its first ring is as far
    /// from the hole's left wall as the carrying copy's first is from the right.
    func testTheFarRingMirrorsTheNearOne() {
        let m = model(Notched(), sides: ["p1": .left], count: 2)
        let middle = (m.cutoutSpan(cellCount: m.snapshots.count) + 2 * m.slack) / 2
        let half = (m.cutout?.width ?? 0) / 2
        let near = m.ringAlong(index: 0, in: m.cellWing) - (middle + half)
        let far = (middle - half) - m.ringAlong(index: 1, in: m.cellWing)
        XCTAssertEqual(near, far, accuracy: 1, "the pair is not symmetric about the hole")
    }

    func testCarriedOnTheLeftSendsRightRingsRight() throws {
        let m = model(Notched(), sides: ["p0": .right], offset: -2 * NotchGeometry.cutoutTravel)
        XCTAssertTrue(m.cellWing.onTheLeft)
        XCTAssertTrue(m.splitsAcrossCutout)
        XCTAssertFalse(try far(m).onTheLeft)
        XCTAssertTrue(m.isFar(index: 0))
    }

    func testEveryRingOnTheFarSideStaysTogether() {
        let m = model(Notched(), sides: ["p0": .left, "p1": .left, "p2": .left])
        XCTAssertFalse(m.splitsAcrossCutout, "the carrying copy would be empty")
        XCTAssertEqual(m.carriedCellCount, 3)
    }

    func testInTheHandItIsOneBar() {
        let m = model(Notched(), sides: ["p1": .left])
        m.holdsOffTheCutout = true
        XCTAssertFalse(m.splitsAcrossCutout)
    }

    func testOffTheHardwareNothingSplits() {
        let m = model(Plain(), sides: ["p1": .left])
        XCTAssertFalse(m.splitsAcrossCutout)
        XCTAssertEqual(m.wings.count, 1)
    }

    func testFoldedTheFarCopyGoesBackIntoTheHole() throws {
        let m = model(Notched(), sides: ["p1": .left])
        m.isExpanded = false
        XCTAssertEqual(try far(m).length, 0)
    }

    func testHoverFindsTheRingOnTheFarCopy() {
        let m = model(Notched(), sides: ["p1": .left])
        let g = CursorGeometry(model: m, placement: m.placement)
        for index in m.snapshots.indices {
            XCTAssertEqual(g.cellIndex(along: m.ringAlong(index: index, in: m.cellWing)), index)
        }
    }

    func testIconScaleAppliesOnlyBesideTheHardwareAndFitsTheBar() {
        let plain = model(Plain())
        plain.notchIconScale = 1.4
        XCTAssertEqual(plain.cellIconScale, 1, "the size setting governs every other edge")

        let m = model(Notched())
        m.showsNotchReadings = false
        m.notchIconScale = 1.3
        XCTAssertEqual(m.cellIconScale, 1.3, accuracy: 0.001)
        m.notchIconScale = 5
        XCTAssertLessThanOrEqual(m.cellIconScale * NotchLayout.ringDiameter, m.contentDepth + 0.001,
                                 "a scaled ring must still fit the bar")
        m.notchIconScale = 0.1
        XCTAssertEqual(m.cellIconScale, CGFloat(NotchIconScale.range.lowerBound), accuracy: 0.001)
    }

    func testPreferencesKeepTheSidesAndTheScale() {
        let name = "SplitAcrossTheNotchTests"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        let first = Preferences(defaults: defaults)
        XCTAssertEqual(first.notchIconScale, 1)
        first.setNotchSide(.left, for: "claude")
        first.setNotchSide(.right, for: "codex")
        first.setNotchSide(nil, for: "codex")
        first.notchIconScale = 1.25

        let second = Preferences(defaults: defaults)
        XCTAssertEqual(second.notchSides, ["claude": .left])
        XCTAssertEqual(second.notchIconScale, 1.25, accuracy: 0.0001)
    }

    // MARK: The size setting, merged

    func testUpToMediumTheBarIsTheCutoutsDepth() throws {
        for requested in [CGFloat(0.5), 0.8, 1] {
            let m = model(Notched())
            m.requestedScale = requested
            let hole = try XCTUnwrap(m.cutout).depth + NotchRootView.bezelBleed
            XCTAssertEqual(m.contentDepth * m.sizeScale, hole, accuracy: 0.001,
                           "at \(requested) the bar left the cutout's depth")
        }
    }

    func testAboveMediumTheMergedNotchGrows() throws {
        let base = model(Notched(), sides: ["p1": .left])
        let big = model(Notched(), sides: ["p1": .left])
        big.requestedScale = 1.4
        XCTAssertEqual(big.sizeScale, base.sizeScale * 1.4, accuracy: 0.0001)
        // Everything but the part buried in the hole, which is fixed in points.
        let buried = try XCTUnwrap(big.cutout).overlap
        XCTAssertEqual(big.cellWing.length - buried, (base.cellWing.length - buried) * 1.4, accuracy: 0.5)
        // Both copies as deep as each other, so the far rings are not clipped.
        let far = try XCTUnwrap(big.wings.first { $0.id == 1 })
        XCTAssertEqual(far.depth, big.cellWing.depth, accuracy: 0.001)
        // Joined, the bar does not rise to the hole's depth near the wall.
        let dip = try XCTUnwrap(big.carryingDip)
        XCTAssertGreaterThanOrEqual(dip.depth, big.notchDepth - 0.001)
        // Folded it is back in the hole, so only the hole wakes it.
        let hole = try XCTUnwrap(big.cutout).depth + NotchRootView.bezelBleed
        XCTAssertEqual(big.wakeDepth, hole + big.edgeGap, accuracy: 0.001)
    }

    /// Writes PNGs for eyeballing when TEST_RUNNER_CODENOTCH_RENDER_DIR is set.
    func testRenderForInspection() throws {
        guard let dir = ProcessInfo.processInfo.environment["CODENOTCH_RENDER_DIR"] else {
            throw XCTSkip("set TEST_RUNNER_CODENOTCH_RENDER_DIR to write renders")
        }
        for (name, scale, icon) in [("medium", CGFloat(1), CGFloat(1)),
                                    ("large", 1.25, 1), ("max", 1.5, 1.2)] {
            let m = model(Notched(), sides: ["p1": .left])
            m.requestedScale = scale
            m.notchIconScale = icon
            m.accentColor = .blue
            m.surfaceStyle = .solid
            m.showsNotchReadings = true
            m.snapshots = (0..<3).map {
                ProviderSnapshot(id: "p\($0)", displayName: "P\($0)", glyph: .claude,
                                 fidelity: .official, status: .ok,
                                 windows: [LimitWindow(id: "w", label: "Session", usedFraction: 0.4)],
                                 headlineID: "w")
            }
            let size = m.panelSize
            let hole = try XCTUnwrap(m.cutout)
            let renderer = ImageRenderer(content:
                ZStack(alignment: .top) {
                    Color.gray
                    Rectangle().fill(Color.red.opacity(0.6))
                        .frame(width: hole.width, height: hole.depth)
                    NotchRootView(model: m)
                        .environment(\.codenotchHeadlessGlass, true)
                }
                .frame(width: size.width, height: min(size.height, 160))
                .environment(\.colorScheme, .dark))
            renderer.scale = 2
            let image = try XCTUnwrap(renderer.cgImage)
            let rep = NSBitmapImageRep(cgImage: image)
            let data = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
            try data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("notch-\(name).png"))
        }
    }
}
