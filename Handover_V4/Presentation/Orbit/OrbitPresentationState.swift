import Foundation

struct OrbitTarget: Codable, Equatable, Sendable {
    let card: ClinicalCard
    let isExpanded: Bool
}

struct OrbitPresentationState: Equatable {
    enum Phase { case inactive, scrubbing, settling, settled }
    private(set) var phase: Phase = .inactive
    private(set) var position: Double = 0
    private(set) var expandedCard: ClinicalCard?
    private(set) var revision = 0
    private var expandsOnFinish = true
    private var heldTarget: OrbitTarget?

    var frontIndex: Int {
        let count = ClinicalCard.allCases.count
        return (Int(position.rounded()) % count + count) % count
    }
    var frontCard: ClinicalCard { ClinicalCard.allCases[frontIndex] }
    var isMoving: Bool { phase == .scrubbing || phase == .settling }
    var sourceNames: Set<String> {
        phase == .settled ? (expandedCard?.equipmentNames ?? []) : []
    }

    var target: OrbitTarget? {
        switch phase {
        case .inactive, .scrubbing: nil
        case .settling: OrbitTarget(card: frontCard, isExpanded: expandsOnFinish)
        case .settled: OrbitTarget(card: frontCard, isExpanded: expandedCard != nil)
        }
    }

    /// The target to share with others. A drag keeps the target it started from until release,
    /// and an inactive carousel (immersion closed in Orbit mode) keeps the last or adopted target.
    var sharedTarget: OrbitTarget? { target ?? heldTarget }

    mutating func enter() {
        position = 0
        begin(.settling)
    }

    mutating func leave() {
        heldTarget = sharedTarget
        begin(.inactive)
    }

    mutating func scrub(to value: Double) {
        guard phase != .inactive, value.isFinite else { return }
        heldTarget = sharedTarget
        position = value.truncatingRemainder(dividingBy: Double(ClinicalCard.allCases.count))
        begin(.scrubbing)
    }

    mutating func snap() {
        guard phase != .inactive else { return }
        position = position.rounded()
        begin(.settling)
    }

    mutating func step(_ offset: Int) {
        guard phase != .inactive else { return }
        position = position.rounded() + Double(offset % ClinicalCard.allCases.count)
        begin(.settling)
    }

    mutating func focus(_ card: ClinicalCard) {
        guard phase != .inactive, let index = ClinicalCard.allCases.firstIndex(of: card) else { return }
        let count = Double(ClinicalCard.allCases.count)
        position = Double(index) + ((position - Double(index)) / count).rounded() * count
        begin(.settling)
    }

    mutating func finish(revision completedRevision: Int) {
        guard revision == completedRevision, phase == .settling else { return }
        phase = .settled
        expandedCard = expandsOnFinish ? frontCard : nil
    }

    mutating func toggleFront() {
        guard phase == .settled else { return }
        expandedCard = expandedCard == nil ? frontCard : nil
    }

    mutating func adopt(_ target: OrbitTarget) -> Bool {
        guard phase != .inactive else {
            heldTarget = target
            return false
        }
        guard self.target != target else { return false }
        if phase == .settled && frontCard == target.card {
            expandedCard = target.isExpanded ? frontCard : nil
            return false
        }
        focus(target.card)
        expandsOnFinish = target.isExpanded
        return true
    }

    private mutating func begin(_ phase: Phase) {
        revision += 1
        self.phase = phase
        expandedCard = nil
        expandsOnFinish = true
    }
}
