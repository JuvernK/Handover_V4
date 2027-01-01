import SwiftUI
import RealityKit
import RealityKitContent

struct ImmersiveView: View {
    @Environment(AppModel.self) private var appModel
    @State private var runtime = ImmersiveSceneController()
    @State private var frameSubscription: EventSubscription?
    @State private var ringDrag = OrbitRingDrag()
    @State private var loadError: String?
    #if DEBUG
    @State private var readySignal = RoomReadySignal()
    #endif

    private let playsBackgroundAmbience = false

    var body: some View {
        RealityView { content, _ in
            do {
                let room = try await Entity(named: "Immersive", in: realityKitContentBundle)
                content.add(room)
                content.add(runtime.prepare(room))
                appModel.immersiveSceneDidLoad()
                Task { await runtime.equipment.prepare(in: room) }
                Task { await runtime.startTrackingHead() }
                frameSubscription = content.subscribe(to: SceneEvents.Update.self) { event in
                    MainActor.assumeIsolated {
                        runtime.update(deltaTime: event.deltaTime, appModel: appModel)
                    }
                }
                if playsBackgroundAmbience {
                    await playBackgroundAmbience(in: room)
                }
            } catch {
                loadError = error.localizedDescription
            }
        } update: { content, attachments in
            for point in runtime.pointsOfInterest {
                guard let component = point.components[PointOfInterestRuntimeComponent.self],
                      let attachment = attachments.entity(for: component.attachmentTag) else { continue }
                if attachment.parent == nil {
                    content.add(attachment)
                    attachment.components.set(component)
                    runtime.register(attachment, name: component.cardName)
                }
            }
            if let panel = attachments.entity(for: RoomDashboardAttachment.panel),
               let handle = attachments.entity(for: RoomDashboardAttachment.handle),
               let dashboard = runtime.dashboard.install(panel: panel, handle: handle) {
                content.add(dashboard)
            }
            runtime.update(deltaTime: 0, appModel: appModel)
            #if DEBUG
            let cardTags = runtime.pointsOfInterest.compactMap {
                $0.components[PointOfInterestRuntimeComponent.self]?.attachmentTag
            }
            if !cardTags.isEmpty, attachments.entity(for: RoomDashboardAttachment.panel)?.parent != nil,
               cardTags.allSatisfy({ attachments.entity(for: $0)?.parent != nil }) {
                readySignal.roomAttached()
            }
            #endif
        } attachments: {
            Attachment(id: RoomDashboardAttachment.panel) { RoomDashboardPanel() }
            Attachment(id: RoomDashboardAttachment.handle) { RoomDashboardHandle() }
            if let patient = appModel.patient {
                ForEach(runtime.pointsOfInterest, id: \.id) { point in
                    if let component = point.components[PointOfInterestRuntimeComponent.self] {
                        Attachment(id: component.attachmentTag) {
                            SpatialCardView(poiName: component.cardName, patient: patient)
                                .environment(\.cardLinkAnchors, runtime.linkAnchors)
                        }
                    }
                }
            }
        }
        .gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { value in
            guard !ringDrag.isDragging, !runtime.isDraggingCard else { return }
            let equipmentCard = value.entity.components[EquipmentInputComponent.self]?.card
            let tappedCard = value.entity.components[PointOfInterestRuntimeComponent.self]
                .flatMap { ClinicalCard(rawValue: $0.cardName) }
            guard let card = equipmentCard ?? tappedCard else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                if equipmentCard == nil, appModel.canLinkItems, appModel.isLinkingItems {
                    let point = value.convert(value.location3D, from: .local, to: .scene)
                    switch runtime.linkHit(at: point, on: value.entity, appModel: appModel) {
                    case .title: appModel.toggleRoomCard(card)
                    case .item(let item): appModel.selectLinkItem(item)
                    case nil: break
                    }
                } else {
                    appModel.selectCard(card)
                }
            }
        })
        .simultaneousGesture(DragGesture(minimumDistance: 0).targetedToAnyEntity()
            .onChanged { value in
                guard appModel.isOrbitActive, OrbitGeometry.isRing(value.entity) else { return }
                let point = value.convert(value.location3D, from: .local, to: .scene)
                if let pathPosition = runtime.ringPosition(nearest: point),
                   let position = ringDrag.update(pathPosition: pathPosition, position: appModel.orbit.state.position) {
                    appModel.orbit.scrub(to: position)
                }
            }
            .onEnded { _ in
                if ringDrag.isDragging && appModel.isOrbitActive { appModel.orbit.snap() }
                ringDrag = OrbitRingDrag()
            })
        .simultaneousGesture(DragGesture().targetedToAnyEntity()
            .onChanged { value in
                let start = value.convert(value.startLocation3D, from: .local, to: .scene)
                let point = value.convert(value.location3D, from: .local, to: .scene)
                runtime.dragCard(value.entity, from: start, to: point, appModel: appModel)
                runtime.dashboard.dragHandle(value.entity, from: start, to: point, appModel: appModel)
            }
            .onEnded { _ in
                runtime.endCardDrag(appModel: appModel)
                runtime.dashboard.endHandleDrag(appModel: appModel)
            })
        .onChange(of: appModel.isOrbitActive) { _, _ in ringDrag = OrbitRingDrag() }
        .onDisappear {
            frameSubscription?.cancel()
            frameSubscription = nil
            appModel.orbit.leave()
            runtime.clear()
        }
        .alert("Unable to load ICU", isPresented: Binding(
            get: { loadError != nil }, set: { if !$0 { loadError = nil } }
        )) {
            Button("OK") { loadError = nil }
        } message: { Text(loadError ?? "") }
    }

    private func playBackgroundAmbience(in room: Entity) async {
        do {
            let audioEntity = Entity()
            let resource = try await AudioFileResource(
                named: "icu_ambience", configuration: .init(shouldLoop: true)
            )
            audioEntity.components.set(AmbientAudioComponent())
            room.addChild(audioEntity)
            audioEntity.prepareAudio(resource).play()
        } catch {
            print("ICU audio unavailable: \(error.localizedDescription)")
        }
    }
}
