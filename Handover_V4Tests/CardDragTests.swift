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
        controller.dragCard(card, from: [0, 1, 0], to: [1, 1, 0], appModel: model)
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

struct MachineDragTests {
    private let pointOnMachine = SIMD3<Float>(0, 1.6, -1)
    private let released = SIMD3<Float>(0.3, 1.6, -1)
    private let behindMachine = SIMD3<Float>(0, 1.6, -2)

    private struct Scene {
        let controller = ImmersiveSceneController()
        let machine = Entity()
        let card = ModelEntity(mesh: .generatePlane(width: 0.4, height: 0.4))
        let model = AppModel()

        func drag(from start: SIMD3<Float>, to end: SIMD3<Float>) {
            controller.dragCard(machine, from: start, to: end, appModel: model)
        }
    }

    private func scene(cardAt position: SIMD3<Float>) -> Scene {
        PointOfInterestRuntimeComponent.registerComponent()
        EquipmentInputComponent.registerComponent()
        let scene = Scene()
        scene.machine.components.set(EquipmentInputComponent(card: .vitals))
        scene.card.components.set(PointOfInterestRuntimeComponent(attachmentTag: ObjectIdentifier(scene.card),
                                                                  cardName: "Plan"))
        scene.controller.register(scene.card, name: "Plan")
        scene.card.position = position
        scene.controller.linkAnchors.recordRoot("Plan", size: CGSize(width: 400, height: 400))
        scene.controller.linkAnchors.recordTitle("Plan", rect: CGRect(x: 0, y: 0, width: 400, height: 100))
        scene.model.presentationMode = .spatial
        return scene
    }

    @Test func aDragOnAMachineMovesAnyCardBehindIt() {
        let scene = scene(cardAt: behindMachine)
        scene.drag(from: pointOnMachine, to: released)
        scene.controller.endCardDrag(appModel: scene.model)
        let offset = scene.model.roomCardOffsets["Plan"] ?? .zero
        #expect(simd_distance(offset, [0.3, 0, 0]) < 0.0001)
    }

    @Test(arguments: [SIMD3<Float>(0, 1.6, 2), SIMD3<Float>(0, 1.6, -0.5), SIMD3<Float>(1, 1.6, -2)])
    func aDragOnAMachineLeavesCardsThatAreNotBehindIt(position: SIMD3<Float>) {
        let scene = scene(cardAt: position)
        scene.drag(from: pointOnMachine, to: released)
        #expect(!scene.controller.isDraggingCard)
        scene.controller.endCardDrag(appModel: scene.model)
        #expect(scene.model.roomCardOffsets.isEmpty)
    }

    @Test func aCardThatMovesBehindAMachineMidDragWaitsForTheNextDrag() {
        let scene = scene(cardAt: [1, 1.6, -2])
        scene.drag(from: pointOnMachine, to: released)
        scene.card.position = behindMachine
        scene.drag(from: pointOnMachine, to: released)
        #expect(!scene.controller.isDraggingCard)
        scene.controller.endCardDrag(appModel: scene.model)
        scene.drag(from: pointOnMachine, to: released)
        #expect(scene.controller.isDraggingCard)
    }
}

struct CardLinkHitTests {
    @Test func pinchingTheTitleTargetsItWithTheCardOpenOrClosed() {
        let anchors = CardLinkAnchors()
        anchors.recordTitle("Labs", rect: CGRect(x: 10, y: 10, width: 100, height: 45))
        anchors.record("lactate", card: "Labs", rect: CGRect(x: 120, y: 30, width: 180, height: 35))
        let title = CGPoint(x: 40, y: 30)
        let row = CGPoint(x: 160, y: 40)
        #expect(anchors.hit(at: title, on: "Labs", isExpanded: false) == .title)
        #expect(anchors.hit(at: row, on: "Labs", isExpanded: false) == nil)
        #expect(anchors.hit(at: title, on: "Labs", isExpanded: true) == .title)
        #expect(anchors.hit(at: row, on: "Labs", isExpanded: true) == .item("lactate"))
        #expect(anchors.hit(at: CGPoint(x: 40, y: 100), on: "Labs", isExpanded: true) == nil)
    }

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
        let back = surface.cardPoint(surface.roomPoint(point), viewedFrom: [0, 1.6, 0])
        #expect(abs(back.x - point.x) < 0.01 && abs(back.y - point.y) < 0.01)
    }

    @Test func anOffCentrePinchUsesTheRayIntersectionWithTheVisibleRow() {
        let surface = CardSurface(position: .zero, rotation: simd_quatf(angle: 0, axis: [0, 1, 0]),
                                  scale: .one, origin: .zero, metresPerPoint: 0.001)
        let row = CGPoint(x: 550, y: 110)
        let eye = SIMD3<Float>(0, 0, 1)
        let rowPosition = surface.roomPoint(row)
        let collisionHit = rowPosition + (eye - rowPosition) * 0.025
        let picked = surface.cardPoint(collisionHit, viewedFrom: eye)
        #expect(abs(picked.x - row.x) < 0.01 && abs(picked.y - row.y) < 0.01)
    }
}
