import Foundation

/// A directed link a nurse draws from one room card item to another.
/// Items are identified by their patient data id, or `<patient>.<card>.<section>.<index>` for plain text rows.
struct CardLink: Codable, Hashable, Sendable {
    let source: String
    let target: String
}

extension Patient {
    /// The room card that shows a linkable item, so a link can end at that card's title while it is collapsed.
    func card(forLinkItem item: String) -> ClinicalCard? {
        let parts = item.split(separator: ".")
        if parts.count > 1, parts[0] == id {
            let textCards: [Substring: ClinicalCard] = [
                "situation": .situation, "background": .background, "escalation": .escalation
            ]
            return textCards[parts[1]]
        }
        let dataCards: [ClinicalCard: [String]] = [
            .vitals: vitals.map(\.id), .infusions: infusions.map(\.id), .lines: lines.map(\.id),
            .labs: labs.map(\.id), .systems: systems.map(\.id), .plan: plan.map(\.id)
        ]
        return dataCards.first { $0.value.contains(item) }?.key
    }
}
