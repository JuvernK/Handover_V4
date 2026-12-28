import SwiftUI

struct ToggleImmersiveSpaceButton: View {

    @Environment(AppModel.self) private var appModel

    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace

    var body: some View {
        Button {
            appModel.toggleImmersion()
            Task { await matchImmersiveSpace() }
        } label: {
            Text(appModel.immersiveSpaceState == .open ? "Exit ICU Immersive Space" : "Enter ICU Immersive Space")
        }
        .disabled(appModel.immersiveSpaceState == .inTransition)
        .animation(.none, value: 0)
        .fontWeight(.semibold)
        .onChange(of: appModel.wantsImmersion) {
            Task { await matchImmersiveSpace() }
        }
        .onChange(of: appModel.immersiveSpaceState) {
            Task { await matchImmersiveSpace() }
        }
    }

    private func matchImmersiveSpace() async {
        switch (appModel.wantsImmersion, appModel.immersiveSpaceState) {
        case (true, .closed) where !appModel.failedToFollowPartner:
            appModel.immersiveSpaceState = .inTransition
            switch await openImmersiveSpace(id: appModel.immersiveSpaceID) {
            case .opened:
                break
            case .userCancelled, .error:
                fallthrough
            @unknown default:
                appModel.immersiveSpaceDidFailToOpen()
            }

        case (false, .open):
            appModel.immersiveSpaceState = .inTransition
            await dismissImmersiveSpace()

        default:
            break
        }
    }
}
