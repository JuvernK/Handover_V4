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
    /// Ids of the system assessments whose concerns are disclosed in the systems sidebar.
    var expandedConcerns: Set<String> = []

    var allExpanded: Bool {
        expandedSections == Set(ISBARSectionID.detailSections)
    }

    mutating func focus(_ section: ISBARSectionID) {
        guard section != .introduction else {
            focusedSection = section
            return
        }
        if isExpanded(section) {
            setExpanded(false, for: section)
        } else {
            setExpanded(true, for: section)
            focusedSection = section
        }
    }

    mutating func toggleAll() {
        if allExpanded {
            expandedSections.removeAll()
            focusedSection = nil
        } else {
            expandedSections = Set(ISBARSectionID.detailSections)
        }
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
