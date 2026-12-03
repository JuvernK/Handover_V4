import SwiftUI

struct PlanCard: View {
    let patient: Patient

    var body: some View {
        ListCardScaffold(title: "Treatment Plan", systemImage: "list.bullet.clipboard", badge: .recommendation,
                         items: patient.displayedPlan,
                         empty: EmptyCardState(systemImage: "list.bullet.clipboard", message: "No tasks set"),
                         tileMinimumWidth: 280) { item in
            PlanRow(item: item, isTile: true)
        } row: { item in
            PlanRow(item: item)
        }
    }
}

private struct PlanRow: View {
    let item: PlanItem
    var isTile = false

    var body: some View {
        if isTile {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    priorityIndicator
                    Text(item.priority == .urgent ? "Urgent" : "Routine")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DashboardTheme.secondary)
                    Spacer(minLength: 8)
                    if let dueTime = item.dueTimeDisplay {
                        Text(dueTime)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(DashboardTheme.secondary)
                    }
                }
                Text(item.task)
                    .font(.system(size: 14))
                    .foregroundStyle(DashboardTheme.foreground)
            }
        } else {
            row
        }
    }

    private var row: some View {
        HStack(alignment: .top, spacing: 10) {
            priorityIndicator
                .padding(.top, 2)
                .frame(width: 14)

            Text(item.task)
                .font(.system(size: 14))
                .foregroundStyle(DashboardTheme.foreground)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            if let dueTime = item.dueTimeDisplay {
                Text(dueTime)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(DashboardTheme.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.secondary.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var priorityIndicator: some View {
        switch item.priority {
        case .urgent:
            Image(systemName: "flame.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(DashboardTheme.warning)
                .accessibilityLabel("Urgent")
        case .routine:
            Circle()
                .fill(.secondary.opacity(0.4))
                .frame(width: 6, height: 6)
                .accessibilityLabel("Routine")
        }
    }
}

#Preview("Plan, BED-01") {
    PlanCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

extension PlanItem {
    var isBlank: Bool { !task.isNotBlank }

    private static let wardClockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = Patient.wardCalendar.timeZone
        return formatter
    }()

    var dueTimeDisplay: String? {
        dueTime.map(Self.wardClockFormatter.string(from:))
    }
}

extension Patient {
    var displayedPlan: [PlanItem] { plan.filter { !$0.isBlank } }
}
