import SwiftUI

struct DashboardView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        Group {
            if let patient = appModel.patient {
                PatientDashboardView(patient: patient)
            } else {
                EmptyDashboardState()
                    .dashboardPanel(cornerRadius: 32)
            }
        }
        .tint(DashboardTheme.accent)
        .dynamicTypeSize(.medium)
        .toolbar {
            ToolbarItem(placement: .bottomOrnament) {
                HStack(spacing: 16) {
                    PresentationModePicker()
                        .frame(width: 260)
                    ToggleImmersiveSpaceButton()
                    HandoverOptionsMenu()
                }
            }
        }
        .handoverSharePlaySupport()
    }
}

private struct EmptyDashboardState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "bed.double")
                .font(.system(size: 40))
                .foregroundStyle(DashboardTheme.secondary)
            Text("No patient selected")
                .font(.title3)
                .foregroundStyle(DashboardTheme.secondary)
            Text("PatientData.json may not have loaded.")
                .font(.caption)
                .foregroundStyle(DashboardTheme.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

#Preview("Dashboard, BED-01") {
    let appModel = AppModel(initialBedNumber: "BED-01")
    DashboardView()
        .environment(appModel)
}

#Preview("Dashboard, BED-02") {
    let appModel = AppModel(initialBedNumber: "BED-02")
    DashboardView()
        .environment(appModel)
}

#Preview("Dashboard, BED-04") {
    let appModel = AppModel(initialBedNumber: "BED-04")
    DashboardView()
        .environment(appModel)
}
