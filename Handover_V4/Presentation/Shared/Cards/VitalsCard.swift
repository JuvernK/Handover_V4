// Flow: Patient records -> VitalsCard -> DashboardTheme + SwiftUI presentation.
//
//  VitalsCard.swift
//  Handover_V4
//
//  Created by Juvern Khor on 30/4/2026.
//

//
//  Dashboard card showing all vital signs for a patient in a 3-column grid.
//
//  This is the visual template every other card will follow:
//    1. CardHeader (grip icon + title)
//    2. Card body with content
//    3. Surrounding card chrome (background, corner radius, border)
//

import SwiftUI

struct VitalsCard: View {
    let patient: Patient

    // 2-column grid — fixed for visual consistency across the dashboard
    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 12, alignment: .top),
        count: 2
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: "Vitals (Past 12 hrs)", systemImage: "waveform.path.ecg", badge: .assessment)

            Divider()
                .padding(.horizontal, 12)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(patient.vitals) { vital in
                    VitalBox(vital: vital)
                }
            }
            .padding(16)
        }
        .dashboardCardSurface(cornerRadius: 16)
        .hoverEffect()
    }
}

// MARK: - Previews

#Preview("Vitals, BED-01 (stable)") {
    VitalsCard(patient: .preview("BED-01"))
        .frame(width: 600)
        .padding()
}

#Preview("Vitals, BED-02 (critical)") {
    VitalsCard(patient: .preview("BED-02"))
        .frame(width: 600)
        .padding()
}
