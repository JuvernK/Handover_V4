// Flow: Patient records -> EscalationCard -> DashboardTheme + SwiftUI presentation.
//
//  EscalationCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card showing the patient's main concerns and clinical thresholds
//  that trigger an escalation call.
//
//  This is the most safety-critical card on the dashboard. It uses warning
//  and phone iconography to keep escalation triggers visually distinct, and
//  structures content as:
//    - Main concerns (what to watch for)
//    - "Call X if..." (specific trigger thresholds)
//

import SwiftUI

struct EscalationCard: View {
    let patient: Patient

    private var escalation: EscalationInfo {
        patient.escalation.displayed
    }

    var body: some View {
        CardScaffold(title: "Escalation", systemImage: "phone.arrow.up.right.fill", badge: .recommendation) {
            if escalation.isEmpty {
                EmptyCardState(systemImage: "phone.arrow.up.right", message: "No escalation criteria recorded")
                    .padding(16)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    if !escalation.mainConcerns.isEmpty {
                        MarkedList(label: "Main concerns", items: escalation.mainConcerns,
                                   systemImage: "exclamationmark.triangle.fill", iconSize: 11, iconTopPadding: 3,
                                   tint: DashboardTheme.warning)
                    }

                    if !escalation.triggers.isEmpty {
                        MarkedList(label: "Call \(escalation.escalateTo) if:", items: escalation.triggers,
                                   systemImage: "phone.fill", iconSize: 10, iconTopPadding: 4,
                                   tint: DashboardTheme.critical)
                    }
                }
                .padding(16)
            }
        }
    }
}

private struct MarkedList: View {
    let label: String
    let items: [String]
    let systemImage: String
    let iconSize: CGFloat
    let iconTopPadding: CGFloat
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardSectionLabel(text: label)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: systemImage)
                            .font(.system(size: iconSize, weight: .semibold))
                            .foregroundStyle(tint)
                            .padding(.top, iconTopPadding)

                        Text(item)
                            .font(.system(size: 13))
                            .foregroundStyle(DashboardTheme.foreground)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("Escalation, BED-01 (stable)") {
    EscalationCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

#Preview("Escalation, BED-02 (critical)") {
    EscalationCard(patient: .preview("BED-02"))
        .frame(width: 420)
        .padding()
}

extension EscalationInfo {
    var displayed: EscalationInfo {
        EscalationInfo(
            mainConcerns: mainConcerns.filter(\.isNotBlank),
            triggers: triggers.filter(\.isNotBlank),
            escalateTo: escalateTo
        )
    }

    var isEmpty: Bool {
        let shown = displayed
        return shown.mainConcerns.isEmpty && shown.triggers.isEmpty
    }
}
