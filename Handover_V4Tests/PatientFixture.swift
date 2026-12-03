import Foundation
@testable import Handover_V4

extension Patient {
    /// The first bundled case with one top-level JSON key replaced, for tests that need edge-case data.
    static func fixture(replacing key: String, with value: Any) throws -> Patient {
        guard let patient = try PatientDataLoader.load().first else { throw FixtureError.noBundledPatient }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard var record = try JSONSerialization.jsonObject(with: encoder.encode(patient)) as? [String: Any] else {
            throw FixtureError.notAnObject
        }
        record[key] = value
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Patient.self, from: JSONSerialization.data(withJSONObject: record))
    }

    private enum FixtureError: Error {
        case noBundledPatient, notAnObject
    }
}
