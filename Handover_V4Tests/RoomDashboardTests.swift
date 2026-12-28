@testable import Handover_V4
import RealityKit
import Testing

struct RoomDashboardPlacementTests {
    private func facing(_ placement: RoomDashboardPlacement) -> SIMD3<Float> {
        placement.orientation.act([0, 0, 1])
    }

    @Test func theDashboardStartsWhereTheDashboardSeatsLookAndFacesThem() {
        let home = RoomDashboardPlacement(offset: .zero, viewerStandsAtSeat: true)
        #expect(RoomSpatialTemplate.facingDashboard.focus == RoomSpatialTemplate.dashboard)
        #expect(home.position.x == Float(RoomSpatialTemplate.dashboard.metresRight))
        #expect(home.position.z == Float(RoomSpatialTemplate.dashboard.metresTowardAudience))
        #expect(simd_distance(facing(home), [0, 0, 1]) < 0.0001)
    }

    @Test func aMovedDashboardStillFacesTheFirstSeatAndStaysUpright() {
        let moved = RoomDashboardPlacement(offset: [1.5, 0.3, -0.4], viewerStandsAtSeat: true)
        var towardSeat = RoomDashboardPlacement.firstSeat - moved.position
        towardSeat.y = 0
        #expect(simd_distance(facing(moved), simd_normalize(towardSeat)) < 0.0001)
        #expect(simd_distance(moved.orientation.act([0, 1, 0]), [0, 1, 0]) < 0.0001)
    }

    @Test func aDashboardDraggedOntoTheSeatKeepsAFiniteOrientation() {
        let fromHomeToSeat = RoomDashboardPlacement.firstSeat - RoomDashboardPlacement.home
        let onSeat = RoomDashboardPlacement(offset: fromHomeToSeat, viewerStandsAtSeat: true)
        #expect(simd_distance(facing(onSeat), [0, 0, 1]) < 0.0001)
    }

    @Test func withoutASeatTheViewerAtTheRoomOriginSeesTheDashboardAsFromTheFirstSeat() {
        for offset in [SIMD3<Float>.zero, [0.5, 0.2, -0.3]] {
            let seated = RoomDashboardPlacement(offset: offset, viewerStandsAtSeat: true)
            let unseated = RoomDashboardPlacement(offset: offset, viewerStandsAtSeat: false)
            let roomOriginAtEyeHeight = SIMD3<Float>(0, RoomDashboardPlacement.eyeHeight, 0)
            let fromSeat = seated.position - RoomDashboardPlacement.firstSeat
            let fromRoomOrigin = unseated.position - roomOriginAtEyeHeight
            #expect(simd_distance(fromSeat, fromRoomOrigin) < 0.0001)
            #expect(simd_distance(facing(seated), facing(unseated)) < 0.0001)
        }
    }

    @Test func theDashboardIsScaledToReadLikeAWindowFromTheSeats() {
        let seat = RoomSpatialTemplate.facingDashboard.seats[0]
        #expect(RoomDashboardPlacement.scaleMatchingAWindowAtTheSeats == Float(seat.metresTowardAudience))
    }
}

struct RoomDashboardDragTests {
    private struct Scene {
        let controller: RoomDashboardController
        let handle: Entity
        let root: Entity
        let model: AppModel

        init() throws {
            let controller = RoomDashboardController()
            let handle = Entity()
            root = try #require(controller.install(panel: Entity(), handle: handle))
            self.controller = controller
            self.handle = handle
            model = AppModel()
            model.isSeatedBySharePlay = true
        }
    }

    @Test func theDashboardIsInstalledOnceAndShownOnlyInDashboardMode() throws {
        let scene = try Scene()
        #expect(scene.controller.install(panel: Entity(), handle: Entity()) == nil)
        scene.controller.update(appModel: scene.model)
        #expect(scene.root.isEnabled)
        #expect(scene.root.position == RoomDashboardPlacement.home)
        scene.model.presentationMode = .spatial
        scene.controller.update(appModel: scene.model)
        #expect(!scene.root.isEnabled)
    }

    @Test func aDragFollowsTheHandAndIsSharedOnlyWhenItEnds() throws {
        let scene = try Scene()
        scene.controller.dragHandle(scene.handle, from: [0, 1, 0], to: [0.2, 1, 0], appModel: scene.model)
        scene.controller.dragHandle(scene.handle, from: [0, 1, 0], to: [0.3, 1.1, 0], appModel: scene.model)
        scene.controller.update(appModel: scene.model)
        #expect(scene.model.roomDashboardOffset == .zero)
        #expect(simd_distance(scene.root.position, RoomDashboardPlacement.home + [0.3, 0.1, 0]) < 0.0001)
        scene.controller.endHandleDrag(appModel: scene.model)
        #expect(simd_distance(scene.model.roomDashboardOffset, [0.3, 0.1, 0]) < 0.0001)
    }

    @Test func theDashboardStandsInFrontOfAViewerWithoutASeatAndReturnsHomeOnceSeated() throws {
        let scene = try Scene()
        scene.model.isSeatedBySharePlay = AppModel().isSeatedBySharePlay
        scene.controller.update(appModel: scene.model)
        #expect(scene.root.position == RoomDashboardPlacement(offset: .zero, viewerStandsAtSeat: false).position)
        #expect(scene.root.position.z <= -1)
        scene.model.isSeatedBySharePlay = true
        scene.controller.update(appModel: scene.model)
        #expect(scene.root.position == RoomDashboardPlacement.home)
    }

    @Test func aDragInterruptedByASeatChangeIsDiscarded() throws {
        let scene = try Scene()
        scene.model.isSeatedBySharePlay = false
        scene.controller.dragHandle(scene.handle, from: [0, 1, 0], to: [0.2, 1, 0], appModel: scene.model)
        scene.model.isSeatedBySharePlay = true
        scene.controller.dragHandle(scene.handle, from: [0, 1, 0], to: [0.2, 1, 1.2], appModel: scene.model)
        scene.controller.update(appModel: scene.model)
        #expect(scene.root.position == RoomDashboardPlacement.home)
        scene.controller.endHandleDrag(appModel: scene.model)
        #expect(scene.model.roomDashboardOffset == .zero)
    }

    @Test func aNewDragStartsFromWhereTheDashboardWasLeft() throws {
        let scene = try Scene()
        scene.model.moveRoomDashboard(to: [0.5, 0, 0])
        scene.controller.dragHandle(scene.handle, from: [0, 1, 0], to: [0, 1.2, 0], appModel: scene.model)
        scene.controller.endHandleDrag(appModel: scene.model)
        #expect(simd_distance(scene.model.roomDashboardOffset, [0.5, 0.2, 0]) < 0.0001)
    }

    @Test func onlyTheHandleMovesTheDashboardAndOnlyInDashboardMode() throws {
        let scene = try Scene()
        scene.controller.dragHandle(Entity(), from: .zero, to: [1, 0, 0], appModel: scene.model)
        scene.controller.endHandleDrag(appModel: scene.model)
        scene.model.presentationMode = .spatial
        scene.controller.dragHandle(scene.handle, from: .zero, to: [1, 0, 0], appModel: scene.model)
        scene.controller.endHandleDrag(appModel: scene.model)
        #expect(scene.model.roomDashboardOffset == .zero)
    }

    @Test func aMovedDashboardReachesTheOtherDeviceAndResetsWhenTheRoomCloses() {
        let model = AppModel()
        model.moveRoomDashboard(to: [0.3, 0, -0.1])
        #expect(model.currentSnapshot.roomDashboardOffset == [0.3, 0, -0.1])

        let other = AppModel()
        other.apply(model.currentSnapshot)
        #expect(other.roomDashboardOffset == model.roomDashboardOffset)

        model.presentationMode = .spatial
        model.presentationMode = .dashboard
        #expect(model.roomDashboardOffset == [0.3, 0, -0.1])

        model.immersiveSpaceState = .open
        model.immersiveSpaceDidClose()
        #expect(model.roomDashboardOffset == .zero)
    }
}
