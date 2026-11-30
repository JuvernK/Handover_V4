// Flow: Patient records -> PlanCard -> DashboardTheme + SwiftUI presentation.
//
//  PlanCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card listing the treatment plan / tasks for the upcoming shift.
//
//  Items are shown in JSON order (which reflects clinical priority as authored
//  by the outgoing nurse — not sorted automatically).
//
//  Urgent tasks get a flame icon prefix; routine tasks no icon.
//  Due times appear on the right when present.
//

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

// MARK: - Single plan item row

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
                    if let dueTime = item.dueTime {
                        Text(formatTime(dueTime))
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
            // Priority indicator (flame for urgent; subtle dot for routine)
            priorityIndicator
                .padding(.top, 2)
                .frame(width: 14)

            // Task text
            Text(item.task)
                .font(.system(size: 14))
                .foregroundStyle(DashboardTheme.foreground)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            // Due time (if present)
            if let dueTime = item.dueTime {
                Text(formatTime(dueTime))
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

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Previews

#Preview("Plan, BED-01") {
    PlanCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

extension PlanItem {
    var isBlank: Bool { !task.isNotBlank }
}

extension Patient {
    var displayedPlan: [PlanItem] { plan.filter { !$0.isBlank } }
}
