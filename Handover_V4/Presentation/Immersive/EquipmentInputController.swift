import OSLog
import RealityKit

struct EquipmentInputComponent: Component {
    let card: ClinicalCard
}

@MainActor
final class EquipmentInputController {
    private var surfaces: [Entity] = []
    private var isEnabled = false

    func prepare(in root: Entity) async {
        clear()
        for name in ClinicalCard.allCases.flatMap(\.equipmentNames) {
            guard let card = ClinicalCard(equipmentName: name) else { continue }
            for entity in modelEntities(named: name, in: root) {
                await addInput(to: entity, opening: card, equipmentName: name)
            }
        }
    }

    func setEnabled(_ isEnabled: Bool) {
        guard self.isEnabled != isEnabled else { return }
        self.isEnabled = isEnabled
        for surface in surfaces { surface.components[InputTargetComponent.self]?.isEnabled = isEnabled }
    }

    func clear() {
        surfaces.removeAll()
        isEnabled = false
    }

    private func addInput(to entity: Entity, opening card: ClinicalCard, equipmentName: String) async {
        guard let mesh = entity.components[ModelComponent.self]?.mesh else { return }
        do {
            let exactShape = try await ShapeResource.generateStaticMesh(from: mesh)
            var input = InputTargetComponent()
            input.isEnabled = isEnabled
            entity.components.set(CollisionComponent(shapes: [exactShape]))
            entity.components.set(EquipmentInputComponent(card: card))
            entity.components.set(HoverEffectComponent())
            entity.components.set(input)
            surfaces.append(entity)
        } catch {
            Logger(subsystem: "com.monash.Handover-V4", category: "EquipmentInput")
                .error("Equipment input unavailable: \(equipmentName, privacy: .public)")
        }
    }

    private func modelEntities(named name: String, in root: Entity) -> [Entity] {
        var models: [Entity] = []
        var pending = [(entity: root, isInside: false)]
        while let (entity, isInsideParent) = pending.popLast() {
            let isInside = isInsideParent || entity.name == name
            let isOutline = entity.name.hasPrefix(SourceOutlineController.shellPrefix)
            if isInside, !isOutline, entity.components.has(ModelComponent.self) { models.append(entity) }
            pending.append(contentsOf: entity.children.map { ($0, isInside) })
        }
        return models
    }
}
