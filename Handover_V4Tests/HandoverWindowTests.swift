@testable import Handover_V4
import Testing

struct HandoverWindowTests {
    @Test func destinationFollowsTheImmersiveSpace() {
        #expect(HandoverWindow.destination(immersiveSpaceState: .closed) == .launcher)
        #expect(HandoverWindow.destination(immersiveSpaceState: .inTransition) == nil)
        #expect(HandoverWindow.destination(immersiveSpaceState: .open) == .roomControls)
    }

    @Test(arguments: [AppModel.ImmersiveSpaceState.closed, .inTransition, .open])
    func theLauncherNeverReopens(state: AppModel.ImmersiveSpaceState) {
        #expect(!HandoverWindow.launcher.shouldReopenAfterClosing(immersiveSpaceState: state))
    }

    @Test func roomControlsReopenOnlyWhileTheImmersiveSpaceIsOpen() {
        let window = HandoverWindow.roomControls
        #expect(window.shouldReopenAfterClosing(immersiveSpaceState: .open))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .inTransition))
        #expect(!window.shouldReopenAfterClosing(immersiveSpaceState: .closed))
    }
}
