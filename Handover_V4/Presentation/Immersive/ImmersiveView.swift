import SwiftUI
import RealityKit
import RealityKitContent

struct ImmersiveView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var runtime = ImmersiveSceneController()
    @State private var frameSubscription: EventSubscription?
    @State private var ringDrag = OrbitRingDrag()
    @State private var loadError: String?

    private let playsBackgroundAmbience = false

    var body: some View {
        RealityView { content, _ in
            do {
                let room = try await Entity(named: "Immersive", in: realityKitContentBundle)
                content.add(room)
                content.add(runtime.prepare(room))
                appModel.immersiveSceneDidLoad()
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
            runtime.update(deltaTime: 0, appModel: appModel)
        } attachments: {
            if let patient = appModel.patient {
                ForEach(runtime.pointsOfInterest, id: \.id) { point in
                    if let component = point.components[PointOfInterestRuntimeComponent.self] {
                        Attachment(id: component.attachmentTag) {
                            SpatialCardView(poiName: component.cardName, patient: patient)
                        }
                    }
                }
            }
        }
        .gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { value in
            guard !ringDrag.isDragging,
                  let component = value.entity.components[PointOfInterestRuntimeComponent.self],
                  let card = ClinicalCard(rawValue: component.cardName) else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                if appModel.isOrbitActive {
                    appModel.orbit.select(card)
                } else if appModel.presentationMode == .spatial {
                    appModel.toggleRoomCard(card)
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
        .onChange(of: appModel.isOrbitActive) { _, _ in ringDrag = OrbitRingDrag() }
        .onChange(of: appModel.roomCardsForReading, initial: true) { old, cards in
            // One window per card. Opening an already open card only fronts it.
            for card in cards where !old.contains(card) {
                openWindow(id: HandoverWindow.spatialDetails.rawValue, value: card)
            }
            for card in old where !cards.contains(card) {
                dismissWindow(id: HandoverWindow.spatialDetails.rawValue, value: card)
            }
        }
        .onDisappear {
            for card in ClinicalCard.allCases {
                dismissWindow(id: HandoverWindow.spatialDetails.rawValue, value: card)
            }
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
