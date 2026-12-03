import SwiftUI

struct SituationCard: View {
    let patient: Patient

    var body: some View {
        CardScaffold(title: "Working Diagnosis", systemImage: "waveform.path.ecg.rectangle", badge: .situation) {
            VStack(alignment: .leading, spacing: 12) {
                Text(patient.diagnosis)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DashboardTheme.foreground)
                    .fixedSize(horizontal: false, vertical: true)
                    .linkableItem("\(patient.id).situation.diagnosis")

                HStack(spacing: 8) {
                    StatusPill(text: patient.acuity.displayText, color: patient.acuity.statusColor)
                    StatusPill(text: patient.trajectory.displayText, color: patient.trajectory.statusColor)
                }

                if patient.escalation.displayed.mainConcerns.isEmpty {
                    Text("No main concerns recorded")
                        .foregroundStyle(DashboardTheme.secondary)
                } else {
                    ForEach(Array(patient.escalation.displayed.mainConcerns.enumerated()),
                            id: \.offset) { index, concern in
                        Label(concern, systemImage: "exclamationmark.triangle")
                            .font(.system(size: 14))
                            .fixedSize(horizontal: false, vertical: true)
                            .linkableItem("\(patient.id).situation.concern.\(index)")
                    }
                }
            }
            .padding(16)
        }
    }
}

#Preview("Situation, BED-01") {
    SituationCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

#Preview("Situation, BED-04") {
    SituationCard(patient: .preview("BED-04"))
        .frame(width: 420)
        .padding()
}
