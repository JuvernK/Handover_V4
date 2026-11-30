// Flow: Patient records -> InfusionsCard -> DashboardTheme + SwiftUI presentation.
//
//  InfusionsCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card listing all active drug infusions.
//
//  High-alert medications (per ISMP definition — vasopressors, insulin,
//  paralytics, anticoagulants) are marked with a small red indicator dot.
//  This is decorative-but-meaningful: it supports safer handover by drawing
//  the eye to drugs that carry the highest risk of harm if mismanaged.
//

import SwiftUI

struct InfusionsCard: View {
    let patient: Patient

    var body: some View {
        ListCardScaffold(title: "Active Infusions", systemImage: "drop.fill", badge: .assessment,
                         items: patient.infusions,
                         empty: EmptyCardState(systemImage: "drop", message: "No active infusions")) { item in
            InfusionTile(item: item)
        } row: { infusion in
            InfusionRow(infusion: infusion)
        }
    }
}

/// Keeps each drug's dose, route and purpose together without truncating instructions.
private struct InfusionTile: View {
    let item: Infusion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.drugName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DashboardTheme.foreground)
            Text(item.dose)
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundStyle(DashboardTheme.accent)
            Text(item.route)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(DashboardTheme.secondary)
            if item.isHighAlert {
                Label("High-alert medication", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DashboardTheme.critical)
            }
            if !item.purpose.isEmpty {
                Text(item.purpose)
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardTheme.secondary)
            }
        }
    }
}

// MARK: - Single infusion row

private struct InfusionRow: View {
    let infusion: Infusion

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // High-alert indicator (or invisible spacer for alignment)
            if infusion.isHighAlert {
                Circle()
                    .fill(.red)
                    .frame(width: 8, height: 8)
                    .padding(.top, 6)
                    .accessibilityLabel("High-alert medication")
            } else {
                Color.clear
                    .frame(width: 8, height: 8)
                    .padding(.top, 6)
            }

            VStack(alignment: .leading, spacing: 3) {
                // Top line: drug name + dose
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(infusion.drugName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DashboardTheme.foreground)

                    Text(infusion.dose)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(DashboardTheme.foreground)

                    Spacer(minLength: 8)

                    Text(infusion.route)
                        .font(.system(size: 11))
                        .foregroundStyle(DashboardTheme.secondary)
                }

                // Purpose (optional, smaller, secondary)
                if !infusion.purpose.isEmpty {
                    Text(infusion.purpose)
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardTheme.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Previews

#Preview("Infusions, BED-01") {
    InfusionsCard(patient: .preview("BED-01"))
        .frame(width: 380)
        .padding()
}

#Preview("Infusions, BED-02 (7 drugs, mixed)") {
    InfusionsCard(patient: .preview("BED-02"))
        .frame(width: 380)
        .padding()
}

#Preview("Infusions, BED-05 (none)") {
    InfusionsCard(patient: .preview("BED-05"))
        .frame(width: 380)
        .padding()
}
