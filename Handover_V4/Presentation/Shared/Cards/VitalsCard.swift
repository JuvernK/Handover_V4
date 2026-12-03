import SwiftUI

struct VitalsCard: View {
    let patient: Patient

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 12, alignment: .top),
        count: 2
    )

    var body: some View {
        CardScaffold(title: "Vitals (Past 12 hrs)", systemImage: "waveform.path.ecg", badge: .assessment) {
            VStack(alignment: .leading, spacing: 0) {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(patient.vitals) { vital in
                        VitalBox(vital: vital)
                            .linkableItem(vital.id)
                    }
                }
                .padding(16)
                if let balance = patient.fluidBalance {
                    Divider().padding(.horizontal, 16)
                    FluidBalanceSummary(balance: balance)
                        .padding(16)
                        .linkableItem(patient.fluidBalanceLinkID)
                }
            }
        }
        .hoverEffect()
    }
}

#Preview("Vitals, BED-01 (stable)") {
    VitalsCard(patient: .preview("BED-01"))
        .frame(width: 600)
        .padding()
}

#Preview("Vitals, BED-04") {
    VitalsCard(patient: .preview("BED-04"))
        .frame(width: 600)
        .padding()
}
