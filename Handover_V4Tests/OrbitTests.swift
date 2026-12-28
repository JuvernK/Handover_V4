@testable import Handover_V4
import CoreGraphics
import RealityKit
import simd
import Testing

struct OrbitPresentationStateTests {
    private func settled(on card: ClinicalCard) -> OrbitPresentationState {
        var state = OrbitPresentationState()
        state.enter()
        state.focus(card)
        state.finish(revision: state.revision)
        return state
    }

    @Test func entryStartsCollapsedOnSituationThenDiscloses() {
        var state = OrbitPresentationState()
        state.enter()
        #expect(state.frontCard == .situation && state.expandedCard == nil)
        state.finish(revision: state.revision)
        #expect(state.phase == .settled && state.expandedCard == .situation)
    }

    @Test func steppingWrapsAcrossBothEnds() {
        var state = settled(on: .situation)
        state.step(-1)
        #expect(state.frontCard == .family)
        state.step(2)
        #expect(state.frontCard == .background)
    }

    @Test(arguments: [(9.6, 0.0), (-0.3, 0.0), (9.4, 9.0), (3.25, 3.25), (-2.0, 8.0), (-0.5, 9.0), (9.5, 0.0)])
    func sliderFollowsTheFrontCardAcrossTheWrap(scrubbedTo position: Double, expectedSlider: Double) {
        var state = OrbitPresentationState()
        state.enter()
        state.scrub(to: position)
        #expect(state.sliderPosition == expectedSlider)
        #expect(Int(state.sliderPosition.rounded()) == state.frontIndex)
    }

    @Test(arguments: [0.0, 0.4, 0.5, 0.50001, 8.6, 9.0])
    func draggingTheSliderKeepsItsThumbWhereItWasDropped(value: Double) {
        var state = OrbitPresentationState()
        state.enter()
        state.scrub(to: value)
        #expect(state.sliderPosition == value)
    }

    @Test func familyIsTheLastStopBeforeTheOrbitWrapsToSituation() {
        var state = settled(on: .family)
        #expect(state.frontIndex == ClinicalCard.allCases.count - 1)
        #expect(state.phase == .settled && state.expandedCard == .family)
        state.step(1)
        state.finish(revision: state.revision)
        #expect(state.frontCard == .situation && state.expandedCard == .situation)
    }

    @Test func aStaleCompletionCannotExpandANewerCard() {
        var state = OrbitPresentationState()
        state.enter()
        state.focus(.vitals)
        let stale = state.revision
        state.focus(.labs)
        state.finish(revision: stale)
        #expect(state.expandedCard == nil)
    }

    @Test(arguments: ClinicalCard.allCases)
    func equipmentHighlightsOnlyOnceSettledAndExpanded(card: ClinicalCard) {
        var state = OrbitPresentationState()
        state.enter()
        state.focus(card)
        #expect(state.sourceNames.isEmpty)
        state.finish(revision: state.revision)
        #expect(state.sourceNames == card.equipmentNames)
        state.toggleFront()
        #expect(state.sourceNames.isEmpty)
    }

    @Test func scrubbingHidesDisclosureAndSnapsToTheNearestCard() {
        var state = settled(on: .labs)
        state.scrub(to: 1.6)
        #expect(state.expandedCard == nil && state.target == nil)
        state.snap()
        state.finish(revision: state.revision)
        #expect(state.frontCard == .vitals && state.expandedCard == .vitals)
    }

    @Test func nonFiniteInputIsIgnored() {
        var state = settled(on: .plan)
        let before = state
        for value in [Double.nan, .infinity, -.infinity] { state.scrub(to: value) }
        #expect(state == before)
    }

    @Test func aPeerTargetSettlesWithThePeersDisclosure() {
        var state = settled(on: .situation)
        let moved = state.adopt(OrbitTarget(card: .labs, isExpanded: false))
        state.finish(revision: state.revision)
        #expect(moved && state.frontCard == .labs && state.expandedCard == nil)
        let movedAgain = state.adopt(OrbitTarget(card: .labs, isExpanded: true))
        #expect(!movedAgain && state.expandedCard == .labs)
    }

    @Test func aDragSharesTheTargetItStartedFromUntilRelease() {
        var state = settled(on: .labs)
        let start = state.sharedTarget
        state.scrub(to: 1.6)
        state.scrub(to: 2.2)
        #expect(start != nil && state.target == nil && state.sharedTarget == start)
    }

    @Test func aDragAfterAPeerTargetSharesThePeerTarget() {
        var state = settled(on: .labs)
        state.scrub(to: 1.6)
        let peer = OrbitTarget(card: .plan, isExpanded: false)
        _ = state.adopt(peer)
        state.scrub(to: 3.1)
        #expect(state.sharedTarget == peer)
    }

    @Test func leavingKeepsTheSharedTarget() {
        var state = settled(on: .labs)
        let start = state.sharedTarget
        state.scrub(to: 1.6)
        state.leave()
        #expect(start != nil && state.target == nil && state.sharedTarget == start)
    }

    @Test func anInactiveCarouselSharesTheAdoptedPeerTarget() {
        var state = settled(on: .labs)
        state.leave()
        let peer = OrbitTarget(card: .plan, isExpanded: true)
        let moved = state.adopt(peer)
        #expect(!moved && state.target == nil && state.sharedTarget == peer)
    }

    @Test func inactiveCarouselIgnoresInput() {
        var state = settled(on: .vitals)
        state.leave()
        state.step(1)
        let adopted = state.adopt(OrbitTarget(card: .plan, isExpanded: true))
        #expect(!adopted && state.phase == .inactive && state.expandedCard == nil && state.target == nil)
    }

    @Test func controllerDisclosesAfterSettlingAndCancelsOnLeave() async throws {
        let controller = OrbitController()
        controller.enter()
        controller.step(2)
        try await Task.sleep(for: .seconds(OrbitController.settleDuration * 3))
        #expect(controller.state.expandedCard == .vitals)
        controller.step(1)
        controller.leave()
        try await Task.sleep(for: .seconds(OrbitController.settleDuration * 3))
        #expect(controller.state.phase == .inactive && controller.state.expandedCard == nil)
    }
}

struct OrbitPathTests {
    private let path = OrbitPath(
        points: (0..<8).map { index in
            let angle = Float(index) * 2 * .pi / 8
            return SIMD3<Float>(-sin(angle), 1.2, cos(angle))
        },
        cardCount: ClinicalCard.allCases.count
    )

    @Test func pathIsClosedAcrossTheSeam() {
        let count = Double(ClinicalCard.allCases.count)
        #expect(simd_distance(path.point(at: 0), path.point(at: count)) < 0.0001)
        #expect(simd_distance(path.point(at: -1), path.point(at: count - 1)) < 0.0001)
    }

    @Test(arguments: ClinicalCard.allCases.indices)
    func everyCardPositionProjectsBackToItself(index: Int) {
        let point = path.point(at: Double(index))
        #expect(abs(path.position(nearest: point) - Double(index)) < 0.02)
    }

    @Test func ringDragIgnoresJitterAndUnwrapsTheSeam() throws {
        var drag = OrbitRingDrag()
        let start = drag.update(pathPosition: 9.95, position: 0)
        let jitter = drag.update(pathPosition: 9.98, position: 0)
        #expect(start == nil && jitter == nil && !drag.isDragging)
        let crossed = drag.update(pathPosition: 0.1, position: 0)
        let moved = try #require(crossed)
        #expect(drag.isDragging)
        #expect(abs(moved + 0.15) < 0.001)
    }
}

struct OrbitCardClearanceTests {
    private let geometry: OrbitGeometry = {
        let anchor = Entity()
        anchor.name = "OrbitAnchor"
        anchor.position = [-0.82, 1.357, -2]
        let room = Entity()
        room.addChild(anchor)
        return OrbitGeometry(in: room)
    }()
    private let ringSamples = stride(from: 0.0, to: Double(ClinicalCard.allCases.count), by: 0.05)

    private func bounds(width: Float, height: Float) -> BoundingBox {
        BoundingBox(min: [-width / 2, -height / 2, 0], max: [width / 2, height / 2, 0])
    }

    @Test(arguments: [Float(0.03), 0.2, 0.5, 0.9], [Float(0.72), 1])
    func everyCardRestsAboveTheWholeRing(height: Float, scale: Float) {
        let card = geometry.cardPosition(at: 0, bounds: bounds(width: 0.5, height: height), scale: scale)
        let bottom = card.y - height * scale / 2
        for sample in ringSamples {
            #expect(bottom - geometry.path.point(at: sample).y > OrbitGeometry.cardClearance - 0.0001)
        }
    }

    @Test func onlyACardTooTallForTheReadingHeightIsRaised() {
        let short = geometry.cardPosition(at: 0, bounds: bounds(width: 0.5, height: 0.04), scale: 0.72)
        let tall = geometry.cardPosition(at: 0, bounds: bounds(width: 0.5, height: 0.9), scale: 1)
        #expect(abs(short.y - geometry.readingHeight(at: 0)) < 0.0001)
        #expect(tall.y > geometry.readingHeight(at: 0))
    }

    @Test func theRingsGrabAreaStopsBelowTheCards() throws {
        for segment in geometry.makeRing().children {
            let shape = try #require(segment.components[CollisionComponent.self]?.shapes.first)
            let half = shape.bounds.extents / 2
            for horizontal in [-half.x, half.x] {
                for along in [-half.y, half.y] {
                    for depth in [-half.z, half.z] {
                        let corner = segment.position + segment.orientation.act([horizontal, along, depth])
                        #expect(corner.y < OrbitGeometry.ringHeight + OrbitGeometry.cardClearance)
                    }
                }
            }
        }
    }

    @Test(arguments: [SIMD3<Float>(0, 1.6, 0), [0, 1.2, 0], [0.8, 1.75, -0.6], [-1, 1.4, 0.4], [0.1, 1.5, -1.4]])
    func theRingNeverCrossesInFrontOfACard(eye: SIMD3<Float>) {
        let width: Float = 0.56, height: Float = 0.48, metresPerPoint: Float = 0.001
        for index in 0..<ClinicalCard.allCases.count {
            let position = geometry.cardPosition(at: Double(index), bounds: bounds(width: width, height: height),
                                                 scale: 1)
            let toEye = eye - position
            let surface = CardSurface(position: position,
                                      rotation: simd_quatf(angle: atan2(toEye.x, toEye.z), axis: [0, 1, 0]),
                                      scale: .one, origin: [-width / 2, height / 2], metresPerPoint: metresPerPoint)
            let card = CGRect(x: 0, y: 0, width: CGFloat(width / metresPerPoint),
                              height: CGFloat(height / metresPerPoint))
            for sample in ringSamples {
                let ring = geometry.path.point(at: sample)
                let depth = simd_dot(eye - ring, surface.rotation.act([0, 0, 1]))
                let cardDepth = simd_dot(toEye, surface.rotation.act([0, 0, 1]))
                guard depth > 0, depth < cardDepth else { continue }
                #expect(!card.contains(surface.cardPoint(ring, viewedFrom: eye)))
            }
        }
    }
}
