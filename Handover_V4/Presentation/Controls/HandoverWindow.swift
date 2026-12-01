import SwiftUI

enum HandoverWindow: String {
    case launcher
    case dashboard
    case spatialControls
    case spatialDetails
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
        content.onChange(of: destination, initial: true) { _, destination in
            guard let destination, destination != window else { return }
            openWindow(id: destination.rawValue)
            dismissWindow(id: window.rawValue)
        }
    }
}

extension View {
    func handoverWindow(_ window: HandoverWindow) -> some View {
        modifier(HandoverWindowTransition(window: window))
    }
}
