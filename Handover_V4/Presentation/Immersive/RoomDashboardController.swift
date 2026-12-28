import RealityKit

enum RoomDashboardAttachment: Hashable {
    case panel
    case handle
}

@MainActor
final class RoomDashboardController {
    private struct Parts {
        let root: Entity
        let panel: Entity
        let handle: Entity
    }

    private struct Drag {
        let startPoint: SIMD3<Float>
        let startOffset: SIMD3<Float>
        let startedAtSeat: Bool
        var offset: SIMD3<Float>
    }

    private let handleGap: Float = 0.03
    private var parts: Parts?
    private var handleBounds: BoundingBox?
    private var activeDrag: Drag?

    func install(panel: Entity, handle: Entity) -> Entity? {
        guard parts == nil else { return nil }
        let root = Entity()
        root.scale = SIMD3<Float>(repeating: RoomDashboardPlacement.scaleMatchingAWindowAtTheSeats)
        root.addChild(panel)
        root.addChild(handle)
        handle.components.set(InputTargetComponent())
        handle.components.set(HoverEffectComponent())
        parts = Parts(root: root, panel: panel, handle: handle)
        return root
    }

    func update(appModel: AppModel) {
        guard let parts else { return }
        let isShown = appModel.presentationMode == .dashboard
        parts.root.isEnabled = isShown
        guard isShown else {
            activeDrag = nil
            return
        }
        let placement = RoomDashboardPlacement(offset: validDrag(appModel)?.offset ?? appModel.roomDashboardOffset,
                                               viewerStandsAtSeat: appModel.isSeatedBySharePlay)
        parts.root.position = placement.position
        parts.root.orientation = placement.orientation
        hangHandleBelowPanel(parts)
    }

    private func hangHandleBelowPanel(_ parts: Parts) {
        let panel = parts.panel.visualBounds(relativeTo: parts.panel)
        let handle = parts.handle.visualBounds(relativeTo: parts.handle)
        guard panel.extents.y > 0, handle.extents.x > 0, handle.extents.y > 0,
              panel.extents.y.isFinite, handle.extents.x.isFinite, handle.extents.y.isFinite else { return }
        parts.handle.position = [0, panel.min.y - handleGap - handle.extents.y / 2, 0]
        guard handleBounds != handle else { return }
        let shape = ShapeResource.generateBox(size: SIMD3<Float>(handle.extents.x, handle.extents.y, 0.05))
            .offsetBy(translation: handle.center)
        parts.handle.components.set(CollisionComponent(shapes: [shape]))
        handleBounds = handle
    }

    func dragHandle(_ entity: Entity, from start: SIMD3<Float>, to point: SIMD3<Float>, appModel: AppModel) {
        guard appModel.presentationMode == .dashboard, let parts, parts.handle === entity else { return }
        let movement = point - start
        guard movement.x.isFinite, movement.y.isFinite, movement.z.isFinite else { return }
        var drag = activeDrag.flatMap { $0.startPoint == start ? $0 : nil }
            ?? Drag(startPoint: start, startOffset: appModel.roomDashboardOffset,
                    startedAtSeat: appModel.isSeatedBySharePlay, offset: .zero)
        drag.offset = drag.startOffset + movement
        activeDrag = drag
    }

    func endHandleDrag(appModel: AppModel) {
        let drag = validDrag(appModel)
        activeDrag = nil
        guard let drag, appModel.presentationMode == .dashboard else { return }
        appModel.moveRoomDashboard(to: drag.offset)
    }

    private func validDrag(_ appModel: AppModel) -> Drag? {
        activeDrag.flatMap { $0.startedAtSeat == appModel.isSeatedBySharePlay ? $0 : nil }
    }

    func clear() {
        parts = nil
        handleBounds = nil
        activeDrag = nil
    }
}
