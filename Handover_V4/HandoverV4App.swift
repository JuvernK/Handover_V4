import SwiftUI
import RealityKit
import RealityKitContent
import GroupActivities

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
            LauncherView(isSpatialControls: false)
                .handoverWindow(.launcher)
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 320)

        Window("Dashboard", id: HandoverWindow.dashboard.rawValue) {
            DashboardView()
                .handoverWindow(.dashboard)
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
                .groupActivityAssociation(.primary("dashboard"))
        }
        .windowStyle(.plain)
        .defaultSize(width: 1440, height: 860)
        .defaultLaunchBehavior(.suppressed)

        Window("Spatial Controls", id: HandoverWindow.spatialControls.rawValue) {
            LauncherView(isSpatialControls: true)
                .handoverWindow(.spatialControls)
                .environment(appModel)
                .environment(\.colorScheme, colorScheme)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .defaultWindowPlacement { content, context in
            let previous = context.windows.first {
                $0.id == HandoverWindow.dashboard.rawValue || $0.id == HandoverWindow.launcher.rawValue
            }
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
