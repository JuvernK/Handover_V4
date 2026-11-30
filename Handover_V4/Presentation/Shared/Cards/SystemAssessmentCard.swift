// Flow: Patient records -> SystemAssessmentCard -> DashboardTheme + SwiftUI presentation.
//
//  SystemAssessmentCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//
//  Dashboard card showing the head-to-toe assessment, one row per body system.
//
//  Each system has:
//    - SF Symbol icon (visual scannability)
//    - System name
//    - Summary text
//    - Optional concerns list (small warning lines beneath)
//
//  The handover sidebar uses a single head-to-toe column. Spatial cards retain
//  their adaptive grid and fully visible concerns.
//

import SwiftUI

struct SystemsAssessmentCard: View {
    let patient: Patient
    /// Keeps narration in anatomical order and reveals additional concerns on demand.
    var isHandoverSidebar = false

    var body: some View {
        if isHandoverSidebar {
            assessmentContent
        } else {
            assessmentContent.dashboardCardSurface(cornerRadius: 16)
        }
    }

    /// The sidebar pane supplies its own surface; individual rows provide scan boundaries.
    private var assessmentContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isHandoverSidebar {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Systems assessment")
                        .font(.system(size: 21, weight: .semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Head-to-toe review")
                        .font(.system(size: 13))
                        .foregroundStyle(DashboardTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
                .padding(.top, 8)
                .padding(.bottom, 16)
            } else {
                CardHeader(title: "Systems Assessment", systemImage: "stethoscope", badge: .assessment)
            }

            if !isHandoverSidebar { Divider().padding(.horizontal, 12) }

            if patient.systems.isEmpty {
                EmptyState()
                    .padding(16)
            } else if isHandoverSidebar {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(BodySystem.allCases, id: \.self) { bodySystem in
                        ForEach(patient.systems.filter { $0.system == bodySystem }) { assessment in
                            SystemRow(assessment: assessment, collapsesConcerns: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .dashboardCardSurface(cornerRadius: 16)
                        }
                    }
                }
            } else {
                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: 360), spacing: 12, alignment: .top)
                    ],
                    alignment: .leading,
                    spacing: 4
                ) {
                    ForEach(patient.systems) { system in
                        SystemRow(assessment: system)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - Single system row

private struct SystemRow: View {
    let assessment: SystemAssessment
    var collapsesConcerns = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // System icon
            Image(systemName: assessment.system.iconName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(DashboardTheme.accent)
                .frame(width: 28, height: 28)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                // System name
                Text(assessment.system.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DashboardTheme.foreground)

                // Summary text
                Text(assessment.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                     ? "No assessment recorded." : assessment.summary)
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardTheme.foreground)
                    .fixedSize(horizontal: false, vertical: true)

                // Concerns (if any)
                if !assessment.concerns.isEmpty {
                    if collapsesConcerns {
                        DisclosureGroup {
                            concerns
                        } label: {
                            Text("\(assessment.concerns.count) concern\(assessment.concerns.count == 1 ? "" : "s")")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(DashboardTheme.warning)
                                .frame(minHeight: 44)
                        }
                    } else {
                        concerns
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var concerns: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(assessment.concerns, id: \.self) { concern in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(DashboardTheme.warning)
                        .padding(.top, 3)

                    Text(concern)
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.top, 2)
    }

}

// MARK: - Empty state

private struct EmptyState: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "stethoscope")
                .foregroundStyle(DashboardTheme.secondary)
            Text("No systems assessment recorded")
                .font(.system(size: 13))
                .foregroundStyle(DashboardTheme.secondary)
            Spacer()
        }
    }
}

// MARK: - BodySystem icon mapping
// Provides an SF Symbol for each body system; the theme owns icon color.

private extension BodySystem {
    var iconName: String {
        switch self {
        case .neuro:            return "brain.head.profile"
        case .respiratory:      return "lungs.fill"
        case .cardiovascular:   return "heart.fill"
        case .renal:            return "drop.fill"
        case .gastrointestinal: return "fork.knife"
        case .skin:             return "hand.raised.fill"
        case .infection:        return "bandage.fill"
        }
    }
}

// MARK: - Previews

#Preview("Systems, BED-01") {
    SystemsAssessmentCard(patient: .preview("BED-01"))
        .frame(width: 600)
        .padding()
}

#Preview("Systems, BED-02") {
    SystemsAssessmentCard(patient: .preview("BED-02"))
        .frame(width: 600)
        .padding()
}
