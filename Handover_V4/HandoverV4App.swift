import SwiftUI
import RealityKit
import RealityKitContent

@main
struct HandoverV4App: App {

    @State private var appModel = AppModel()

    @AppStorage("handoverUsesDarkAppearance") private var usesDarkAppearance = true

    init() {
        PointOfInterestComponent.registerComponent()
        OrbitSlotComponent.registerComponent()
        PointOfInterestRuntimeComponent.registerComponent()
    }

    private var colorScheme: ColorScheme {
        usesDarkAppearance ? .dark : .light
    }

    var body: some SwiftUI.Scene {
        // The system opens the first declared scene at launch. A `Window`, unlike a `WindowGroup`,
        // brings its single instance forward on `openWindow(id:)` instead of opening a copy.
        Window("Launcher", id: HandoverWindow.launcher.rawValue) {
            LauncherView(isRoomControls: false)
                .handoverWindow(.launcher)
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 320)

        Window("Room Controls", id: HandoverWindow.roomControls.rawValue) {
            LauncherView(isRoomControls: true)
                .handoverWindow(.roomControls)
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .defaultWindowPlacement { content, context in
            let previous = context.windows.first { $0.id == HandoverWindow.launcher.rawValue }
            return WindowPlacement(previous.map { .below($0) }, size: content.sizeThatFits(.unspecified))
        }
        .defaultLaunchBehavior(.suppressed)

        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            ImmersiveView()
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceDidClose()
                }
        }
        .immersionStyle(selection: .constant(.full), in: .full)
    }
}
