@testable import Handover_V4
import CoreGraphics
import RealityKit
import Testing

struct CardDragTests {
    private struct Scene {
        let controller: ImmersiveSceneController
        let card: Entity
        let model: AppModel
    }

    private func scene() -> Scene {
        PointOfInterestRuntimeComponent.registerComponent()
        let controller = ImmersiveSceneController()
        let card = Entity()
        card.components.set(PointOfInterestRuntimeComponent(attachmentTag: ObjectIdentifier(card), cardName: "Plan"))
        controller.register(card, name: "Plan")
        let model = AppModel()
        model.presentationMode = .spatial
        return Scene(controller: controller, card: card, model: model)
    }

    @Test func aDragIsSharedOnlyWhenItEnds() {
        let scene = scene()
        let controller = scene.controller, card = scene.card, model = scene.model
        controller.dragCard(card, from: [0, 1, 0], to: [0.2, 1, 0], appModel: model)
        controller.dragCard(card, from: [0, 1, 0], to: [0.3, 1.1, 0], appModel: model)
        #expect(model.roomCardOffsets.isEmpty)
        #expect(controller.isDraggingCard)
        controller.endCardDrag(appModel: model)
        let offset = model.roomCardOffsets["Plan"] ?? .zero
        #expect(simd_distance(offset, [0.3, 0.1, 0]) < 0.0001)
    }

    @Test func aNewDragStartsFromWhereTheCardWasLeft() {
        let scene = scene()
        let controller = scene.controller, card = scene.card, model = scene.model
        model.moveRoomCard("Plan", to: [0.5, 0, 0])
        controller.dragCard(card, from: [0, 1, 0], to: [0, 1.2, 0], appModel: model)
        controller.endCardDrag(appModel: model)
        let offset = model.roomCardOffsets["Plan"] ?? .zero
        #expect(simd_distance(offset, [0.5, 0.2, 0]) < 0.0001)
    }

    @Test func cardsDoNotMoveInOrbitOrForUnknownEntities() {
        let scene = scene()
        let controller = scene.controller, card = scene.card, model = scene.model
        controller.dragCard(Entity(), from: .zero, to: [1, 0, 0], appModel: model)
        model.isOrbitViewEnabled = true
        controller.dragCard(card, from: .zero, to: [1, 0, 0], appModel: model)
        controller.endCardDrag(appModel: model)
        #expect(model.roomCardOffsets.isEmpty)
    }

    @Test func cardsStayPutWhileLinkingSoAPinchPicksARow() {
        let scene = scene()
        scene.model.isLinkingItems = true
        scene.controller.dragCard(scene.card, from: .zero, to: [0.4, 0, 0], appModel: scene.model)
        scene.controller.endCardDrag(appModel: scene.model)
        #expect(scene.model.roomCardOffsets.isEmpty)
    }
}

struct CardLinkHitTests {
    @Test func aPinchPicksTheRowUnderItOrTheNearestWithinSlack() {
        let anchors = CardLinkAnchors()
        anchors.record("lactate", card: "Labs", rect: CGRect(x: 300, y: 100, width: 480, height: 34))
        anchors.record("creatinine", card: "Labs", rect: CGRect(x: 300, y: 134, width: 480, height: 34))
        anchors.record("map", card: "Vitals", rect: CGRect(x: 300, y: 100, width: 200, height: 135))
        #expect(anchors.item(at: CGPoint(x: 500, y: 120), on: "Labs") == "lactate")
        #expect(anchors.item(at: CGPoint(x: 500, y: 150), on: "Labs") == "creatinine")
        #expect(anchors.item(at: CGPoint(x: 296, y: 150), on: "Labs") == "creatinine")
        #expect(anchors.item(at: CGPoint(x: 500, y: 300), on: "Labs") == nil)
        #expect(anchors.item(at: CGPoint(x: 100, y: 120), on: "Labs") == nil)
    }

    @Test func roomAndCardPointsRoundTripOnATurnedCard() {
        let surface = CardSurface(position: [-1, 1.5, -2], rotation: simd_quatf(angle: 0.7, axis: [0, 1, 0]),
                                  scale: .one, origin: [-0.6, 0.15], metresPerPoint: 0.000735)
        let point = CGPoint(x: 640, y: 117)
        let back = surface.cardPoint(surface.roomPoint(point))
        #expect(abs(back.x - point.x) < 0.01 && abs(back.y - point.y) < 0.01)
    }
}
