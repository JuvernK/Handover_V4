import SwiftUI

enum HandoverWindow: String, CaseIterable {
    case launcher
    case roomControls

    static func destination(immersiveSpaceState: AppModel.ImmersiveSpaceState) -> HandoverWindow? {
        switch immersiveSpaceState {
        case .closed: .launcher
        case .inTransition: nil
        case .open: .roomControls
        }
    }

    func shouldReopenAfterClosing(immersiveSpaceState: AppModel.ImmersiveSpaceState) -> Bool {
        immersiveSpaceState == .open && Self.destination(immersiveSpaceState: immersiveSpaceState) == self
    }
}

private struct HandoverWindowTransition: ViewModifier {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    let window: HandoverWindow

    private var destination: HandoverWindow? {
        HandoverWindow.destination(immersiveSpaceState: appModel.immersiveSpaceState)
    }

    func body(content: Content) -> some View {
        content
            .onDisappear(perform: reopenIfClosedWhileNeeded)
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
        if window.shouldReopenAfterClosing(immersiveSpaceState: appModel.immersiveSpaceState) {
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
