import SwiftUI

enum HandoverWindow: String, CaseIterable {
    case launcher
    case dashboard
    case spatialControls

    static func destination(
        immersiveSpaceState: AppModel.ImmersiveSpaceState,
        presentationMode: PresentationMode
    ) -> HandoverWindow? {
        switch immersiveSpaceState {
        case .closed: .launcher
        case .inTransition: nil
        case .open: presentationMode == .dashboard ? .dashboard : .spatialControls
        }
    }

    func shouldReopenAfterClosing(
        immersiveSpaceState: AppModel.ImmersiveSpaceState,
        presentationMode: PresentationMode
    ) -> Bool {
        immersiveSpaceState == .open
            && Self.destination(immersiveSpaceState: .open, presentationMode: presentationMode) == self
    }
}

private struct HandoverWindowTransition: ViewModifier {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.scenePhase) private var scenePhase

    let window: HandoverWindow

    private var destination: HandoverWindow? {
        HandoverWindow.destination(
            immersiveSpaceState: appModel.immersiveSpaceState,
            presentationMode: appModel.presentationMode
        )
    }

    func body(content: Content) -> some View {
        content
            .onDisappear(perform: reopenIfClosedWhileNeeded)
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    reopenIfClosedWhileNeeded()
                }
            }
            .onChange(of: destination, initial: true) { previous, destination in
                guard let destination else { return }
                if destination == window {
                    closeWindowsThatHandedOverToThisOne()
                } else {
                    openWindow(id: destination.rawValue)
                    let appearedAfterHandoverMovedOn = previous == destination
                    if appearedAfterHandoverMovedOn {
                        dismissWindow(id: window.rawValue)
                    }
                }
            }
    }

    private func reopenIfClosedWhileNeeded() {
        let shouldReopen = window.shouldReopenAfterClosing(
            immersiveSpaceState: appModel.immersiveSpaceState,
            presentationMode: appModel.presentationMode
        )
        if shouldReopen {
            openWindow(id: window.rawValue)
        }
    }

    private func closeWindowsThatHandedOverToThisOne() {
        for other in HandoverWindow.allCases where other != window {
            dismissWindow(id: other.rawValue)
        }
    }
}

extension View {
    func handoverWindow(_ window: HandoverWindow) -> some View {
        modifier(HandoverWindowTransition(window: window))
    }
}
