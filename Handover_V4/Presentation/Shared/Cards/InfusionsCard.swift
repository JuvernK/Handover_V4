import SwiftUI

struct InfusionsCard: View {
    let patient: Patient

    var body: some View {
        CardScaffold(title: ClinicalCard.infusions.title, systemImage: "pills.fill", badge: .assessment) {
            if patient.infusions.isEmpty && patient.medications.isEmpty {
                EmptyCardState(systemImage: "pills", message: "No active infusions or scheduled medications")
                    .padding(16)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    sectionLabel("Infusions")
                    if patient.infusions.isEmpty {
                        EmptyCardState(systemImage: "drop", message: "No active infusions")
                            .padding(16)
                    } else {
                        CardItemList(items: patient.infusions) {
                            InfusionTile(item: $0)
                        } row: {
                            InfusionRow(infusion: $0)
                        }
                    }
                    if !patient.medications.isEmpty {
                        sectionLabel("Scheduled medications")
                        CardItemList(items: patient.medications) {
                            MedicationTile(item: $0)
                        } row: {
                            MedicationRow(medication: $0)
                        }
                    }
                }
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        CardSectionLabel(text: text)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .accessibilityAddTraits(.isHeader)
    }
}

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

private struct InfusionRow: View {
    let infusion: Infusion

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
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

private struct MedicationTile: View {
    let item: Medication

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.drugName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DashboardTheme.foreground)
            Text(item.dose)
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundStyle(DashboardTheme.accent)
            Text("\(item.route) · \(item.frequency)")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(DashboardTheme.secondary)
            if item.isHighAlert {
                Label("High-alert medication", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DashboardTheme.critical)
            }
            if item.purpose.isNotBlank {
                Text(item.purpose)
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardTheme.secondary)
            }
            if item.notes.isNotBlank {
                Text(item.notes)
                    .font(.system(size: 12))
                    .foregroundStyle(DashboardTheme.foreground)
            }
        }
    }
}

private struct MedicationRow: View {
    let medication: Medication

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(medication.isHighAlert ? .red : .clear)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
                .accessibilityHidden(!medication.isHighAlert)
                .accessibilityLabel("High-alert medication")

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(medication.drugName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DashboardTheme.foreground)

                    Text(medication.dose)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(DashboardTheme.foreground)

                    Spacer(minLength: 8)

                    Text(medication.route)
                        .font(.system(size: 11))
                        .foregroundStyle(DashboardTheme.secondary)
                }

                Text(medication.frequency)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DashboardTheme.secondary)

                if medication.purpose.isNotBlank {
                    Text(medication.purpose)
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if medication.notes.isNotBlank {
                    Text(medication.notes)
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardTheme.foreground)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

#Preview("Medications, BED-01") {
    InfusionsCard(patient: .preview("BED-01"))
        .frame(width: 380)
        .padding()
}

#Preview("Medications, BED-04 (one infusion)") {
    InfusionsCard(patient: .preview("BED-04"))
        .frame(width: 380)
        .padding()
}
