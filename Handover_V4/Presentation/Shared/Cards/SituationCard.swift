// Flow: Patient records -> SituationCard -> DashboardTheme + SwiftUI presentation.
//
//  SituationCard.swift
//  Handover_V4
//
//  Dashboard card answering the ISBAR "Situation" question: why the patient
//  is here right now, and what is currently going wrong.
//

import SwiftUI

struct SituationCard: View {
    let patient: Patient

    var body: some View {
        CardScaffold(title: "Working Diagnosis", systemImage: "waveform.path.ecg.rectangle", badge: .situation) {
            VStack(alignment: .leading, spacing: 12) {
                Text(patient.diagnosis)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DashboardTheme.foreground)

                HStack(spacing: 8) {
                    StatusPill(text: patient.acuity.displayText, color: patient.acuity.statusColor)
                    StatusPill(text: patient.trajectory.displayText, color: patient.trajectory.statusColor)
                }

                if patient.escalation.displayed.mainConcerns.isEmpty {
                    Text("No main concerns recorded")
                        .foregroundStyle(DashboardTheme.secondary)
                } else {
                    ForEach(Array(patient.escalation.displayed.mainConcerns.enumerated()), id: \.offset) { _, concern in
                        Label(concern, systemImage: "exclamationmark.triangle")
                            .font(.system(size: 14))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
        }
    }
}

// MARK: - Previews

#Preview("Situation, BED-01") {
    SituationCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

#Preview("Situation, BED-02") {
    SituationCard(patient: .preview("BED-02"))
        .frame(width: 420)
        .padding()
}
