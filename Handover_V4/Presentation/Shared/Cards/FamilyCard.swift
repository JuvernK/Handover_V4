// Flow: Patient records -> FamilyCard -> DashboardTheme + SwiftUI presentation.
//
//  FamilyCard.swift
//  Handover_V4
//
//  Dashboard card showing family contact and bedside presence, part of the
//  ISBAR "Recommendation" section.
//

import SwiftUI

struct FamilyCard: View {
    let patient: Patient

    private var family: FamilyInfo {
        patient.family
    }

    var body: some View {
        CardScaffold(title: "Family", systemImage: "person.2.fill") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(family.displayedContact)
                        .font(.system(size: 13, weight: family.primaryContact.isNotBlank ? .semibold : .regular))
                        .foregroundStyle(family.primaryContact.isNotBlank
                                         ? DashboardTheme.foreground : DashboardTheme.secondary)

                    BedsidePill(presentAtBedside: family.presentAtBedside)
                }

                if family.notes.isNotBlank {
                    Text(family.notes)
                        .font(.system(size: 13))
                        .foregroundStyle(DashboardTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
        }
    }
}

private struct BedsidePill: View {
    let presentAtBedside: Bool

    var body: some View {
        Text(presentAtBedside ? "At bedside" : "Not at bedside")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(presentAtBedside ? DashboardTheme.normal : DashboardTheme.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background((presentAtBedside ? DashboardTheme.normal : Color.secondary).opacity(0.15))
            .clipShape(Capsule())
    }
}

// MARK: - Previews

#Preview("Family, BED-01") {
    FamilyCard(patient: .preview("BED-01"))
        .frame(width: 420)
        .padding()
}

extension FamilyInfo {
    var displayedContact: String { primaryContact.isNotBlank ? primaryContact : "No contact recorded" }
}
