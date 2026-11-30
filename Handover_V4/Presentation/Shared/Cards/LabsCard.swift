// Flow: Patient records -> LabsCard -> DashboardTheme + SwiftUI presentation.
//
//  LabsCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card showing ONLY abnormal lab results (status != .normal).
//
//  Rationale: a patient may have 30+ lab values. Showing all of them is noise.
//  Nurses scan for what's wrong and trending the wrong way — this card surfaces
//  exactly that.
//
//  If all labs are normal, shows "All within normal limits".
//

import SwiftUI

struct LabsCard: View {
    let patient: Patient

    var body: some View {
        ListCardScaffold(title: "Abnormal Labs", systemImage: "testtube.2", badge: .assessment,
                         items: patient.abnormalLabs,
                         empty: EmptyCardState(systemImage: "checkmark.circle.fill",
                                               message: "All labs within normal limits",
                                               iconColor: DashboardTheme.normal),
                         tileMinimumWidth: 220) { lab in
            LabTile(lab: lab)
        } row: { lab in
            LabRow(lab: lab)
        }
    }
}

/// Keeps the measurement prominent, with an explicit severity label alongside color.
private struct LabTile: View {
    let lab: LabResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(lab.name.uppercased())
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(DashboardTheme.secondary)
                Spacer(minLength: 8)
                if let trend = lab.trend {
                    Image(systemName: trend.symbolName)
                        .foregroundStyle(lab.status.color)
                        .accessibilityLabel(trend.spokenDescription)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .lastTextBaseline, spacing: 6) { value; unit }
                VStack(alignment: .leading, spacing: 4) { value; unit }
            }
            Text(lab.hasValue ? lab.status.rawValue.uppercased() : "NO RESULT")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .tracking(1)
                .foregroundStyle(DashboardTheme.secondary)
        }
        .frame(minHeight: 108, alignment: .topLeading)
    }

    @ViewBuilder
    private var value: some View {
        if lab.hasValue {
            Text(lab.value)
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .foregroundStyle(lab.status.color)
        } else {
            Text(LabResult.missingValueText)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(DashboardTheme.secondary)
        }
    }

    @ViewBuilder
    private var unit: some View {
        if lab.hasValue {
            Text(lab.unit)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(DashboardTheme.secondary)
        }
    }
}

// MARK: - Single lab row

private struct LabRow: View {
    let lab: LabResult

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Status indicator dot
            Circle()
                .fill(lab.hasValue ? lab.status.color : DashboardTheme.secondary)
                .frame(width: 8, height: 8)

            // Lab name
            Text(lab.name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DashboardTheme.foreground)

            Spacer(minLength: 8)

            // Value + unit
            if lab.hasValue {
                HStack(alignment: .lastTextBaseline, spacing: 2) {
                    Text(lab.value)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(lab.status.color)
                    Text(lab.unit)
                        .font(.system(size: 11))
                        .foregroundStyle(DashboardTheme.secondary)
                }
            } else {
                Text(LabResult.missingValueText)
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardTheme.secondary)
            }

            // Trend arrow (if present)
            trendArrow
                .frame(width: 14)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var trendArrow: some View {
        if let trend = lab.trend {
            Image(systemName: trend.symbolName)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(trend.neutralTint)
        } else {
            Color.clear
        }
    }
}

// MARK: - Previews

#Preview("Labs, BED-01 (mixed)") {
    LabsCard(patient: .preview("BED-01"))
        .frame(width: 360)
        .padding()
}

#Preview("Labs, BED-02 (critical)") {
    LabsCard(patient: .preview("BED-02"))
        .frame(width: 360)
        .padding()
}

#Preview("Labs, BED-05 (all normal)") {
    LabsCard(patient: .preview("BED-05"))
        .frame(width: 360)
        .padding()
}

extension Patient {
    var abnormalLabs: [LabResult] { labs.filter(\.needsAttention) }
}

extension LabResult {
    static let missingValueText = "Not recorded"
    var hasValue: Bool { value.isNotBlank }
    /// A missing result is never reported as within normal limits.
    var needsAttention: Bool { status != .normal || !hasValue }
}
