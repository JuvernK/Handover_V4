import SwiftUI

struct SystemsAssessmentCard: View {
    let patient: Patient
    var isHandoverSidebar = false
    var collapsedConcerns: Binding<Set<String>> = .constant([])

    var body: some View {
        if isHandoverSidebar {
            assessmentContent
        } else {
            assessmentContent.dashboardCardSurface(cornerRadius: 16)
        }
    }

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
                EmptyCardState(systemImage: "stethoscope", message: "No systems assessment recorded")
                    .padding(16)
            } else if isHandoverSidebar {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(BodySystem.allCases, id: \.self) { bodySystem in
                        ForEach(patient.systems.filter { $0.system == bodySystem }) { assessment in
                            SystemRow(assessment: assessment, collapsesConcerns: true,
                                      isConcernsExpanded: concernsExpanded(for: assessment))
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
                            .linkableItem(system.id)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func concernsExpanded(for assessment: SystemAssessment) -> Binding<Bool> {
        Binding {
            !collapsedConcerns.wrappedValue.contains(assessment.id)
        } set: { isExpanded in
            if isExpanded {
                collapsedConcerns.wrappedValue.remove(assessment.id)
            } else {
                collapsedConcerns.wrappedValue.insert(assessment.id)
            }
        }
    }
}

private struct SystemRow: View {
    let assessment: SystemAssessment
    var collapsesConcerns = false
    var isConcernsExpanded: Binding<Bool> = .constant(false)

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: assessment.system.iconName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(DashboardTheme.accent)
                .frame(width: 28, height: 28)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                Text(assessment.system.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DashboardTheme.foreground)

                Text(assessment.summary.isNotBlank ? assessment.summary : "No assessment recorded.")
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardTheme.foreground)
                    .fixedSize(horizontal: false, vertical: true)

                if !concernItems.isEmpty {
                    if collapsesConcerns {
                        DisclosureGroup(isExpanded: isConcernsExpanded) {
                            concerns
                        } label: {
                            Text("\(concernItems.count) concern\(concernItems.count == 1 ? "" : "s")")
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

    private var concernItems: [String] {
        assessment.displayedConcerns
    }

    private var concerns: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(concernItems.enumerated()), id: \.offset) { _, concern in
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

private extension BodySystem {
    var iconName: String {
        switch self {
        case .neuro:            return "brain.head.profile"
        case .respiratory:      return "lungs.fill"
        case .cardiovascular:   return "heart.fill"
        case .renal:            return "drop.fill"
        case .gastrointestinal: return "fork.knife"
        case .endocrine:        return "syringe.fill"
        case .skin:             return "hand.raised.fill"
        case .infection:        return "bandage.fill"
        }
    }
}

#Preview("Systems, BED-01") {
    SystemsAssessmentCard(patient: .preview("BED-01"))
        .frame(width: 600)
        .padding()
}

#Preview("Systems, BED-04") {
    SystemsAssessmentCard(patient: .preview("BED-04"))
        .frame(width: 600)
        .padding()
}

extension SystemAssessment {
    var displayedConcerns: [String] { concerns.filter(\.isNotBlank) }
}
