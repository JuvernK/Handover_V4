import SwiftUI

struct RoomDashboardPanel: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        if appModel.presentationMode == .dashboard {
            DashboardView()
                .frame(width: 1440, height: 860)
        }
    }
}

struct RoomDashboardHandle: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        if appModel.presentationMode == .dashboard {
            Capsule()
                .fill(.white.opacity(0.55))
                .frame(width: 200, height: 14)
                .frame(width: 280, height: 60)
                .contentShape(.rect)
                .accessibilityElement()
                .accessibilityLabel("Move Dashboard")
                .accessibilityHint("Drag to move the Dashboard for everyone")
        }
    }
}
