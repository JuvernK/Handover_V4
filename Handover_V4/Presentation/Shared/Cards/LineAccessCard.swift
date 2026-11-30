// Flow: Patient records -> LineAccessCard -> DashboardTheme + SwiftUI presentation.
//
//  LineAccessCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card listing all lines and access devices currently in the patient.
//  Simple two-column layout: type on left, location on right.
//

import SwiftUI

struct LinesAccessCard: View {
    let patient: Patient

    var body: some View {
        ListCardScaffold(title: "Lines & Access", systemImage: "cable.connector", badge: .assessment,
                         items: patient.displayedLines,
                         empty: EmptyCardState(systemImage: "checkmark.circle", message: "No lines or access in situ",
                                               spacing: nil)) { item in
            LineTile(item: item)
        } row: { line in
            LineRow(line: line)
        }
    }
}

/// Associates the device with its location in a single compact visual group.
private struct LineTile: View {
    let item: LineAccess

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.displayedType)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(item.type.isNotBlank ? DashboardTheme.foreground : DashboardTheme.secondary)
            Text(item.location)
                .font(.system(size: 13))
                .foregroundStyle(DashboardTheme.secondary)
        }
    }
}

// MARK: - Single line row

private struct LineRow: View {
    let line: LineAccess

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "circle.fill")
                .font(.system(size: 6))
                .foregroundStyle(DashboardTheme.secondary)

            Text(line.displayedType)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(line.type.isNotBlank ? DashboardTheme.foreground : DashboardTheme.secondary)

            Spacer(minLength: 12)

            Text(line.location)
                .font(.system(size: 13))
                .foregroundStyle(DashboardTheme.secondary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Previews

#Preview("Lines, BED-01") {
    LinesAccessCard(patient: .preview("BED-01"))
        .frame(width: 360)
        .padding()
}

extension LineAccess {
    var isBlank: Bool { !type.isNotBlank && !location.isNotBlank }
    var displayedType: String { type.isNotBlank ? type : "Type not recorded" }
}

extension Patient {
    var displayedLines: [LineAccess] { lines.filter { !$0.isBlank } }
}
