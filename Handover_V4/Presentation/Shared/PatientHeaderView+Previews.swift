import SwiftUI

#if DEBUG
extension Patient {
    static var mockHeaderAhmad: Patient {
        Patient(
            id: "p1",
            bedNumber: "BED-01",
            mrn: "MRN-202400341",
            name: "Ahmad bin Razali",
            age: 62,
            gender: .male,
            acuity: .stable,
            codeStatus: .fullCode,
            allergies: [Allergy(substance: "Penicillin", reaction: "Rash")],
            diagnosis: "Post-CABG x3",
            avatarImageName: nil,
            icuAdmissionDate: Date().addingTimeInterval(-86400),  // 1 day ago
            vitals: [], infusions: [], lines: [], labs: [], systems: [], plan: [],
            family: FamilyInfo(primaryContact: "Wife", presentAtBedside: true, notes: ""),
            escalation: EscalationInfo(mainConcerns: [], triggers: [], escalateTo: "ICU Reg")
        )
    }

    static var mockHeaderSiti: Patient {
        Patient(
            id: "p2",
            bedNumber: "BED-02",
            mrn: "MRN-202401187",
            name: "Siti Norzahra bt Hamdan",
            age: 47,
            gender: .female,
            acuity: .critical,
            codeStatus: .fullCode,
            allergies: [
                Allergy(substance: "Sulphonamides", reaction: "Anaphylaxis"),
                Allergy(substance: "NSAIDs", reaction: "GI bleed")
            ],
            diagnosis: "Septic shock — RLL pneumonia",
            avatarImageName: nil,
            icuAdmissionDate: Date().addingTimeInterval(-86400 * 4),
            vitals: [], infusions: [], lines: [], labs: [], systems: [], plan: [],
            family: FamilyInfo(primaryContact: "Husband", presentAtBedside: true, notes: ""),
            escalation: EscalationInfo(mainConcerns: [], triggers: [], escalateTo: "ICU Reg")
        )
    }

    static var mockHeaderMariam: Patient {
        Patient(
            id: "p6",
            bedNumber: "BED-06",
            mrn: "MRN-202400123",
            name: "Datin Mariam bt Osman",
            age: 71,
            gender: .female,
            acuity: .stable,
            codeStatus: .custom("Full Code (Advance Directive: no CPR if primary graft non-function)"),
            allergies: [
                Allergy(substance: "Vancomycin", reaction: "Red Man Syndrome"),
                Allergy(substance: "Latex", reaction: "Contact reaction")
            ],
            diagnosis: "Orthotopic liver transplant",
            avatarImageName: nil,
            icuAdmissionDate: Date().addingTimeInterval(-86400 * 3),
            vitals: [], infusions: [], lines: [], labs: [], systems: [], plan: [],
            family: FamilyInfo(primaryContact: "Husband", presentAtBedside: false, notes: ""),
            escalation: EscalationInfo(mainConcerns: [], triggers: [], escalateTo: "Transplant Surgeon")
        )
    }

    static var mockHeaderNoAllergies: Patient {
        let patient = mockHeaderAhmad
        return Patient(
            id: patient.id,
            bedNumber: patient.bedNumber,
            mrn: patient.mrn,
            name: "Lim Wei Jian",
            age: 29,
            gender: .male,
            acuity: .critical,
            codeStatus: .fullCode,
            allergies: [],   // NKDA
            diagnosis: "Severe DKA + AKI Stage 3",
            avatarImageName: nil,
            icuAdmissionDate: Date(),  // admitted today → "Admission day"
            vitals: [], infusions: [], lines: [], labs: [], systems: [], plan: [],
            family: FamilyInfo(primaryContact: "Parents", presentAtBedside: false, notes: ""),
            escalation: EscalationInfo(mainConcerns: [], triggers: [], escalateTo: "ICU Reg")
        )
    }
}
#endif

#Preview("patient header") {
    let patients = PatientDataLoader.loadOrEmpty()

    return Group {
        if let patient = patients.first(where: { $0.bedNumber == "BED-02" }) {
            VStack(spacing: 16) {
                LinesAccessCard(patient: patient)
                LabsCard(patient: patient)
                InfusionsCard(patient: patient)
            }
            .padding()
                } else {
            Text("No patients loaded")
        }
    }
}
