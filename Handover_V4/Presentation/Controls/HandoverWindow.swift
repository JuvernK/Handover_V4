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

    func body(content: Content) -> some View {
        content.onChange(of: destination, initial: true) { previous, destination in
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
