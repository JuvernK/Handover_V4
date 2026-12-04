import Foundation

enum ISBARSectionID: String, CaseIterable, Identifiable, Codable, Sendable {
    case introduction
    case situation
    case background
    case assessment
    case recommendation

    var id: String { rawValue }

    static let detailSections: [Self] = [.situation, .background, .assessment, .recommendation]
}

struct DashboardPresentationState: Codable, Equatable, Sendable {
    private(set) var expandedSections: Set<ISBARSectionID> = Set(ISBARSectionID.detailSections)
    private(set) var focusedSection: ISBARSectionID? = .introduction
    var collapsedConcerns: Set<String> = []

    mutating func focus(_ section: ISBARSectionID) {
        setExpanded(true, for: section)
        focusedSection = section
    }

    func isExpanded(_ section: ISBARSectionID) -> Bool {
        expandedSections.contains(section)
    }

    mutating func setExpanded(_ expanded: Bool, for section: ISBARSectionID) {
        guard section != .introduction else { return }
        if expanded {
            expandedSections.insert(section)
        } else {
            expandedSections.remove(section)
            if focusedSection == section { focusedSection = nil }
        }
    }
}
