@testable import Handover_V4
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
}
