@testable import Handover_V4
import Testing

struct HandoverWindowTests {
    @Test func destinationFollowsTheImmersiveSpaceAndMode() {
        #expect(HandoverWindow.destination(immersiveSpaceState: .closed, presentationMode: .dashboard) == .launcher)
        #expect(HandoverWindow.destination(immersiveSpaceState: .closed, presentationMode: .spatial) == .launcher)
        #expect(HandoverWindow.destination(immersiveSpaceState: .inTransition, presentationMode: .dashboard) == nil)
        #expect(HandoverWindow.destination(immersiveSpaceState: .open, presentationMode: .dashboard) == .dashboard)
        #expect(HandoverWindow.destination(immersiveSpaceState: .open, presentationMode: .spatial) == .spatialControls)
    }

    @Test(arguments: PresentationMode.allCases)
    func theLauncherNeverReopens(mode: PresentationMode) {
        for state in [AppModel.ImmersiveSpaceState.closed, .inTransition, .open] {
            let window = HandoverWindow.launcher
            #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: state, presentationMode: mode))
        }
    }

    @Test func theDashboardReopensOnlyInDashboardModeWhileOpen() {
        let window = HandoverWindow.dashboard
        #expect(window.shouldReopenAfterClosing(immersiveSpaceState: .open, presentationMode: .dashboard))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .open, presentationMode: .spatial))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .inTransition, presentationMode: .dashboard))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .closed, presentationMode: .dashboard))
    }

    @Test func theSpatialControlsReopenOnlyInSpatialModeWhileOpen() {
        let window = HandoverWindow.spatialControls
        #expect(window.shouldReopenAfterClosing(immersiveSpaceState: .open, presentationMode: .spatial))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .open, presentationMode: .dashboard))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .inTransition, presentationMode: .spatial))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .closed, presentationMode: .spatial))
    }
}
