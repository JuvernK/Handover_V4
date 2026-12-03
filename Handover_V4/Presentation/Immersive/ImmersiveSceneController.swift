import CoreGraphics
import QuartzCore
import RealityKit
import RealityKitContent
import Observation

@MainActor @Observable
final class ImmersiveSceneController {
    private(set) var pointsOfInterest: [Entity] = []
    @ObservationIgnored private var cards: [String: Entity] = [:]
    @ObservationIgnored private var homes: [String: SIMD3<Float>] = [:]
    @ObservationIgnored private var collisionBounds: [String: BoundingBox] = [:]
    @ObservationIgnored private var ring: Entity?
    @ObservationIgnored private var geometry: OrbitGeometry?
    @ObservationIgnored private var outlines = SourceOutlineController()
    @ObservationIgnored private var displayedPosition: Double = 0
    @ObservationIgnored private var movementStart: Double = 0
    @ObservationIgnored private var movementTime: Double = 0
    @ObservationIgnored private var lastRevision = -1
    @ObservationIgnored let linkAnchors = CardLinkAnchors()
    @ObservationIgnored private let linkRenderer = CardLinkRenderer()
    @ObservationIgnored private let headTracker = HeadTracker()
    @ObservationIgnored private var cardDrag: CardDrag?
    @ObservationIgnored private var lastCardDragEnd: CFTimeInterval = 0
    /// Standing eye height in the room, used until world tracking reports the head.
    private let defaultEye = SIMD3<Float>(0, 1.6, 0)

    func prepare(_ root: Entity) -> Entity {
        ICURoomLighting.install(in: root)
        var pending = [root]
        var points = [Entity]()
        while let entity = pending.popLast() {
            if let poi = entity.components[PointOfInterestComponent.self] {
                entity.components.set(PointOfInterestRuntimeComponent(attachmentTag: entity.id, cardName: poi.name))
                points.append(entity)
                homes[poi.name] = entity.position(relativeTo: nil)
            }
            pending.append(contentsOf: entity.children)
        }
        pointsOfInterest = points
        outlines.prepare(in: root)
        root.addChild(linkRenderer.root)
        let geometry = OrbitGeometry(in: root)
        self.geometry = geometry
        let ring = geometry.makeRing()
        self.ring = ring
        return ring
    }

    func register(_ attachment: Entity, name: String) {
        guard cards[name] == nil else { return }
        cards[name] = attachment
        attachment.components.set(BillboardComponent())
        attachment.components.set(InputTargetComponent())
        attachment.components.set(HoverEffectComponent())
        attachment.position = homes[name] ?? .zero
    }

    func update(deltaTime: Double, appModel: AppModel) {
        guard let geometry else { return }
        let state = appModel.orbit.state
        let isOrbit = appModel.isOrbitActive
        ring?.isEnabled = isOrbit
        if state.revision != lastRevision {
            lastRevision = state.revision
            movementStart = displayedPosition
            let count = Double(ClinicalCard.allCases.count)
            movementStart += ((state.position - movementStart) / count).rounded() * count
            movementTime = 0
        }
        movementTime += deltaTime
        if state.phase == .scrubbing {
            displayedPosition = state.position
        } else {
            let progress = min(1, movementTime / OrbitController.settleDuration)
            let eased = progress * progress * (3 - 2 * progress)
            displayedPosition = movementStart + (state.position - movementStart) * eased
        }
        if !appModel.canLinkItems || appModel.isLinkingItems { cardDrag = nil }
        for (name, card) in cards {
            card.isEnabled = appModel.presentationMode != .dashboard
            if name == ClinicalCard.basicInformationName {
                card.components[InputTargetComponent.self]?.isEnabled = !isOrbit
            }
            guard card.isEnabled else { continue }
            if isOrbit, let clinicalCard = ClinicalCard(rawValue: name),
               let index = ClinicalCard.allCases.firstIndex(of: clinicalCard) {
                card.position = geometry.path.point(at: Double(index) - displayedPosition) + SIMD3<Float>(0, 0.08, 0)
                let focused = state.frontCard == clinicalCard
                card.scale = SIMD3<Float>(repeating: focused ? 1 : 0.72)
                card.components.set(OpacityComponent(opacity: state.expandedCard == nil || focused ? 1 : 0.3))
            } else {
                card.position = isOrbit ? geometry.patientPosition : (homes[name] ?? .zero) + offset(of: name, appModel)
                card.scale = .one
                card.components.set(OpacityComponent(opacity: 1))
            }
            updateCollisionBounds(for: card, name: name)
        }
        updateLinks(appModel)
        if appModel.presentationMode == .dashboard {
            outlines.show([])
        } else if isOrbit {
            outlines.show(abs(displayedPosition - state.position) < 0.001 ? state.sourceNames : [])
        } else {
            outlines.show(appModel.selectedRoomCards.reduce(into: Set<String>()) { $0.formUnion($1.equipmentNames) })
        }
    }

    private func updateCollisionBounds(for card: Entity, name: String) {
        let bounds = card.visualBounds(relativeTo: card)
        guard bounds.extents.x > 0, bounds.extents.y > 0,
              bounds.extents.x.isFinite, bounds.extents.y.isFinite else { return }
        if collisionBounds[name] != bounds {
            let shape = ShapeResource.generateBox(size: SIMD3<Float>(bounds.extents.x, bounds.extents.y, 0.05))
                .offsetBy(translation: bounds.center)
            card.components.set(CollisionComponent(shapes: [shape]))
            collisionBounds[name] = bounds
        }
    }

    /// Moves a room card with the pinch. The new place is shared only when the drag ends.
    func dragCard(_ entity: Entity, from start: SIMD3<Float>, to point: SIMD3<Float>, appModel: AppModel) {
        guard appModel.canLinkItems, !appModel.isLinkingItems,
              let name = entity.components[PointOfInterestRuntimeComponent.self]?.cardName,
              cards[name] === entity else { return }
        let offset = point - start
        guard offset.x.isFinite, offset.y.isFinite, offset.z.isFinite else { return }
        let isSameDrag = cardDrag?.name == name && cardDrag?.startPoint == start
        let base = (isSameDrag ? cardDrag?.startOffset : nil) ?? appModel.roomCardOffsets[name] ?? .zero
        cardDrag = CardDrag(name: name, startPoint: start, startOffset: base, offset: base + offset)
    }

    func endCardDrag(appModel: AppModel) {
        guard let cardDrag else { return }
        self.cardDrag = nil
        lastCardDragEnd = CACurrentMediaTime()
        guard appModel.canLinkItems, !appModel.isLinkingItems else { return }
        appModel.moveRoomCard(cardDrag.name, to: cardDrag.offset)
    }

    /// True during a card drag and just after it, so releasing the pinch does not also count as a tap.
    var isDraggingCard: Bool {
        cardDrag != nil || CACurrentMediaTime() - lastCardDragEnd < 0.3
    }

    private func offset(of name: String, _ appModel: AppModel) -> SIMD3<Float> {
        if let cardDrag, cardDrag.name == name { return cardDrag.offset }
        return appModel.roomCardOffsets[name] ?? .zero
    }

    func startTrackingHead() async {
        await headTracker.run()
    }

    private func updateLinks(_ appModel: AppModel) {
        linkRenderer.root.isEnabled = appModel.canLinkItems
        guard appModel.canLinkItems else { return }
        linkRenderer.root.setTransformMatrix(matrix_identity_float4x4, relativeTo: nil)
        let eye = headTracker.position ?? defaultEye
        var endpoints = [CardLink: CardLinkRenderer.Endpoints]()
        for link in appModel.cardLinks {
            guard let roughTarget = linkPoint(link.target, toward: nil, eye: eye, appModel: appModel),
                  let start = linkPoint(link.source, toward: roughTarget, eye: eye, appModel: appModel),
                  let end = linkPoint(link.target, toward: start, eye: eye, appModel: appModel) else { continue }
            endpoints[link] = CardLinkRenderer.Endpoints(start: start, end: end)
        }
        linkRenderer.show(endpoints)
    }

    /// The room position of an item: the end of its row nearer `other`, or its card title while the card is collapsed.
    private func linkPoint(_ id: String, toward other: SIMD3<Float>?, eye: SIMD3<Float>,
                           appModel: AppModel) -> SIMD3<Float>? {
        let item = linkAnchors.items[id]
        guard let cardName = item?.card ?? appModel.card(forLinkItem: id)?.rawValue,
              let card = cards[cardName] else { return nil }
        let position = card.position(relativeTo: nil)
        guard appModel.isCardExpanded(cardName) else { return position }
        guard let item, let surface = surface(of: cardName, eye: eye) else { return nil }
        let ends = [item.rect.minX, item.rect.maxX].map {
            surface.roomPoint(CGPoint(x: $0, y: item.rect.midY))
        }
        guard let other else { return (ends[0] + ends[1]) / 2 }
        return ends.min { simd_distance($0, other) < simd_distance($1, other) }
    }

    /// A pinch in link mode can select a row or toggle the compact title on the same attachment.
    func linkHit(at point: SIMD3<Float>, on entity: Entity, appModel: AppModel) -> CardLinkAnchors.Hit? {
        let eye = headTracker.position ?? defaultEye
        guard let name = entity.components[PointOfInterestRuntimeComponent.self]?.cardName,
              cards[name] === entity,
              let surface = surface(of: name, eye: eye) else { return nil }
        let hit = surface.cardPoint(point, viewedFrom: eye)
        return linkAnchors.hit(at: hit, on: name, isExpanded: appModel.isCardExpanded(name))
    }

    private func surface(of name: String, eye: SIMD3<Float>) -> CardSurface? {
        guard let card = cards[name], let size = linkAnchors.rootSizes[name], size.width > 0 else { return nil }
        let bounds = card.visualBounds(relativeTo: card)
        guard bounds.extents.x > 0 else { return nil }
        let position = card.position(relativeTo: nil)
        return CardSurface(position: position, rotation: facing(from: position, toward: eye),
                           scale: card.scale(relativeTo: nil), origin: SIMD2(bounds.min.x, bounds.max.y),
                           metresPerPoint: bounds.extents.x / Float(size.width))
    }

    /// The rotation `BillboardComponent` gives a card: its +Z toward the eye, with world up.
    /// The component never writes it back to the entity, so it is recomputed here.
    private func facing(from position: SIMD3<Float>, toward eye: SIMD3<Float>) -> simd_quatf {
        let forward = simd_normalize(eye - position)
        let right = simd_normalize(simd_cross(SIMD3<Float>(0, 1, 0), forward))
        let upward = simd_cross(forward, right)
        return simd_quatf(simd_float3x3(columns: (right, upward, forward)))
    }

    func ringPosition(nearest point: SIMD3<Float>) -> Double? {
        geometry?.path.position(nearest: point)
    }

    func clear() {
        cardDrag = nil
        outlines.clear()
        linkRenderer.clear()
        headTracker.stop()
        cards.removeAll()
        homes.removeAll()
        collisionBounds.removeAll()
        pointsOfInterest.removeAll()
        ring = nil
        geometry = nil
        lastRevision = -1
    }
}

private struct CardDrag {
    let name: String
    let startPoint: SIMD3<Float>
    let startOffset: SIMD3<Float>
    var offset: SIMD3<Float>
}

/// Maps between SwiftUI points in a room card attachment and room positions, using the card's billboard rotation.
struct CardSurface {
    let position: SIMD3<Float>
    let rotation: simd_quatf
    let scale: SIMD3<Float>
    /// The attachment's top-left corner in the card's local metres.
    let origin: SIMD2<Float>
    let metresPerPoint: Float

    func roomPoint(_ point: CGPoint) -> SIMD3<Float> {
        let local = SIMD3<Float>(origin.x + Float(point.x) * metresPerPoint,
                                 origin.y - Float(point.y) * metresPerPoint, 0)
        return position + rotation.act(local * scale)
    }

    func cardPoint(_ room: SIMD3<Float>, viewedFrom eye: SIMD3<Float>) -> CGPoint {
        var local = rotation.inverse.act(room - position) / scale
        let localEye = rotation.inverse.act(eye - position) / scale
        let ray = local - localEye
        // The collision box is thicker than the view. Continue the hit ray to the row plane.
        if abs(ray.z) > 0.0001 {
            local -= ray * (local.z / ray.z)
        }
        return CGPoint(x: CGFloat((local.x - origin.x) / metresPerPoint),
                       y: CGFloat((origin.y - local.y) / metresPerPoint))
    }
}
