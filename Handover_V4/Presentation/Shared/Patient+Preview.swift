import SwiftUI

#if DEBUG
extension Patient {
    /// An authored case from PatientData.json, so previews show the same records as the app.
    /// BED-05 covers the empty states: no infusions, all labs normal and no recorded concerns.
    static func preview(_ bedNumber: String) -> Patient {
        guard let patient = PatientDataLoader.loadOrEmpty().first(where: { $0.bedNumber == bedNumber }) else {
            preconditionFailure("PatientData.json has no patient in \(bedNumber)")
        }
        return patient
    }
}
#endif

#Preview("Header, BED-01 (one allergy)") {
    PatientHeaderView(patient: .preview("BED-01"))
        .frame(width: 720)
        .padding()
}

#Preview("Header, BED-03 (NKDA)") {
    PatientHeaderView(patient: .preview("BED-03"))
        .frame(width: 720)
        .padding()
}

#Preview("Header, BED-04 (custom code status)") {
    PatientHeaderView(patient: .preview("BED-04"))
        .frame(width: 720)
        .padding()
}
