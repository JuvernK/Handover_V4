import Foundation

enum PresentationMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case dashboard
    case spatial
    case orbit

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .spatial: return "Spatial"
        case .orbit: return "Orbit"
        }
    }
}
