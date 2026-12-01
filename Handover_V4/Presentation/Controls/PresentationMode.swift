import Foundation

enum PresentationMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case dashboard
    case spatial

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .spatial: return "Spatial"
        }
    }
}
