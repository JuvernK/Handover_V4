import Foundation

/// A directed link a nurse draws from one room card item to another.
/// Items are identified by their patient data id, or `<patient>.<card>.<section>.<index>` for plain text rows.
struct CardLink: Codable, Hashable, Sendable {
    let source: String
    let target: String
}

struct CardLinkItem {
    let card: ClinicalCard
    let title: String
}

extension Patient {
    var cardLinkItems: [String: CardLinkItem] {
        var items: [String: CardLinkItem] = [:]
        func add(_ itemID: String, _ card: ClinicalCard, _ title: String) {
            items[itemID] = CardLinkItem(card: card, title: title)
        }
        func addRows(_ rows: [String], _ card: ClinicalCard, prefix: String) {
            for (index, title) in rows.enumerated() {
                add("\(id).\(prefix).\(index)", card, title)
            }
        }

        vitals.forEach { add($0.id, .vitals, $0.label) }
        infusions.forEach { add($0.id, .infusions, $0.drugName) }
        displayedLines.forEach { add($0.id, .lines, $0.type) }
        abnormalLabs.forEach { add($0.id, .labs, $0.name) }
        systems.forEach { add($0.id, .systems, $0.system.displayName) }
        displayedPlan.forEach { add($0.id, .plan, $0.task) }

        let escalation = escalation.displayed
        add("\(id).situation.diagnosis", .situation, diagnosis)
        addRows(escalation.mainConcerns, .situation, prefix: "situation.concern")
        addRows(escalation.mainConcerns, .escalation, prefix: "escalation.concern")
        addRows(escalation.triggers, .escalation, prefix: "escalation.trigger")

        let background = relatedBackground.displayed
        if !background.presentingComplaint.isEmpty {
            add("\(id).background.complaint", .background, background.presentingComplaint)
        }
        addRows(background.pastMedicalHistory, .background, prefix: "background.history")
        addRows(background.socialHistory, .background, prefix: "background.social")
        addRows(background.relevantContext, .background, prefix: "background.context")
        return items
    }
}
