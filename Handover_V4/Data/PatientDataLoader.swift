import Foundation

struct PatientDataFile: Codable {
    let patients: [Patient]
}

enum PatientDataLoader {

    static func load() throws -> [Patient] {
        guard let url = Bundle.main.url(forResource: "PatientData", withExtension: "json") else {
            throw LoaderError.fileNotFound
        }

        let data = try Data(contentsOf: url)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let file = try decoder.decode(PatientDataFile.self, from: data)
        return file.patients
    }

    static func loadOrEmpty() -> [Patient] {
        (try? load()) ?? []
    }

    enum LoaderError: Error {
        case fileNotFound
    }
}
