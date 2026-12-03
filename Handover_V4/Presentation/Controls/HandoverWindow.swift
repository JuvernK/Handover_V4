import SwiftUI

enum HandoverWindow: String, CaseIterable {
    case launcher
    case dashboard
    case spatialControls
}

private struct HandoverWindowTransition: ViewModifier {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    let window: HandoverWindow

    private var destination: HandoverWindow? {
        switch appModel.immersiveSpaceState {
        case .closed: .launcher
        case .inTransition: nil
        case .open: appModel.presentationMode == .dashboard ? .dashboard : .spatialControls
        }
    }

    // The destination closes the other windows once it is on screen. visionOS ignores a window
    // dismissing itself while its replacement is still opening and no immersive space is open.
    func body(content: Content) -> some View {
        content.onChange(of: destination, initial: true) { previous, destination in
            guard let destination else { return }
            if destination == window {
                for other in HandoverWindow.allCases where other != window {
                    dismissWindow(id: other.rawValue)
                }
            } else {
                openWindow(id: destination.rawValue)
                // On the initial call this window appeared after the handover moved on, so the
                // destination tried to close it too early and it closes itself.
                if previous == destination {
                    dismissWindow(id: window.rawValue)
                }
            }
        }
    }
}

extension View {
    func handoverWindow(_ window: HandoverWindow) -> some View {
        modifier(HandoverWindowTransition(window: window))
    }
}
