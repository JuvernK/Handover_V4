import SwiftUI
import RealityKit
import RealityKitContent
import GroupActivities

@main
struct HandoverV4App: App {

    @State private var appModel = AppModel()

    @AppStorage("handoverUsesDarkAppearance") private var usesDarkAppearance = true

    // register so RealityKit can use it at runtime
    init() {
        PointOfInterestComponent.registerComponent()
        OrbitSlotComponent.registerComponent()
        PointOfInterestRuntimeComponent.registerComponent()
    }

    private var colorScheme: ColorScheme {
        usesDarkAppearance ? .dark : .light
    }

    var body: some SwiftUI.Scene {
        // Declared first so it's the window the system opens automatically at launch.
        // `Window` (not WindowGroup) so re-opening it via openWindow(id:) brings the
        // same single instance forward instead of stacking a new copy each time.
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

        // One window per card: opening the same card again fronts the existing window.
        WindowGroup("Card Details", id: HandoverWindow.spatialDetails.rawValue, for: ClinicalCard.self) { $card in
            if let card {
                SpatialCardDetailsView(card: card)
                    .environment(appModel)
                    .environment(\.colorScheme, colorScheme)
            }
        }
        .defaultSize(width: 720, height: 480)
        .windowResizability(.contentMinSize)
        .defaultWindowPlacement { _, context in
            let size = CGSize(width: 720, height: 480)
            if let lastDetail = context.windows.last(where: { $0.id == HandoverWindow.spatialDetails.rawValue }) {
                return WindowPlacement(.trailing(lastDetail), size: size)
            }
            let controls = context.windows.first { $0.id == HandoverWindow.spatialControls.rawValue }
            return WindowPlacement(controls.map { .above($0) }, size: size)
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
