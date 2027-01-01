@testable import Handover_V4
import CoreGraphics
import RealityKit
import Testing

struct SpatialCardInputAreaTests {
    private let bounds = BoundingBox(min: [-0.4, -0.5, 0], max: [0.4, 0.5, 0])
    private let centredTitle = CGRect(x: 0.25, y: 0.45, width: 0.5, height: 0.1)

    private func accepts(_ point: SIMD2<Float>, _ area: SpatialCardInputArea) -> Bool {
        area.boxes.contains { box in
            box.min.x <= point.x && point.x <= box.max.x && box.min.y <= point.y && point.y <= box.max.y
        }
    }

    @Test func anOpenCardTakesInputOnItsTitleAndContentOnly() {
        let area = SpatialCardInputArea(bounds: bounds, title: centredTitle)
        #expect(accepts([0, 0], area))
        #expect(accepts([0.39, -0.3], area))
        #expect(accepts([0, -0.49], area))
        #expect(!accepts([0, 0.1], area))
        #expect(!accepts([0, 0.49], area))
        #expect(!accepts([0.3, 0], area))
    }

    @Test func aCollapsedCardTakesInputOnItsWholeTitle() {
        let area = SpatialCardInputArea(bounds: bounds, title: CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(area.boxes == [bounds])
    }

    @Test func aCardWithoutAMeasuredTitleKeepsItsWholeBounds() {
        #expect(SpatialCardInputArea(bounds: bounds, title: nil).boxes == [bounds])
    }

    @Test func aMachineDragFindsItsCardOnlyOverTheTitleOrContent() {
        let anchors = CardLinkAnchors()
        #expect(!anchors.covers(CGPoint(x: 200, y: 500), on: "Infusions"))
        anchors.recordRoot("Infusions", size: CGSize(width: 400, height: 1000))
        anchors.recordTitle("Infusions", rect: CGRect(x: 100, y: 450, width: 200, height: 100))
        #expect(anchors.covers(CGPoint(x: 200, y: 500), on: "Infusions"))
        #expect(anchors.covers(CGPoint(x: 20, y: 900), on: "Infusions"))
        #expect(!anchors.covers(CGPoint(x: 20, y: 500), on: "Infusions"))
        #expect(!anchors.covers(CGPoint(x: 200, y: 200), on: "Infusions"))
        #expect(!anchors.covers(CGPoint(x: 450, y: 900), on: "Infusions"))
    }

    @Test func theTitleIsMeasuredRelativeToItsCard() throws {
        let anchors = CardLinkAnchors()
        #expect(anchors.titleInUnitSpace(of: "Plan") == nil)
        anchors.recordRoot("Plan", size: CGSize(width: 400, height: 1000))
        anchors.recordTitle("Plan", rect: CGRect(x: 100, y: 450, width: 200, height: 100))
        let title = try #require(anchors.titleInUnitSpace(of: "Plan"))
        #expect(abs(title.minX - 0.25) < 0.0001 && abs(title.maxX - 0.75) < 0.0001)
        #expect(abs(title.minY - 0.45) < 0.0001 && abs(title.maxY - 0.55) < 0.0001)
    }
}
