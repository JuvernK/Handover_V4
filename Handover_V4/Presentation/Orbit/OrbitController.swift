import Foundation
import Observation

@MainActor @Observable
final class OrbitController {
    private(set) var state = OrbitPresentationState()
    @ObservationIgnored private var completion: Task<Void, Never>?
    static let settleDuration: TimeInterval = 0.35

    func enter() { state.enter(); scheduleCompletion() }
    func leave() { completion?.cancel(); completion = nil; state.leave() }
    func scrub(to position: Double) {
        guard position.isFinite else { return }
        completion?.cancel()
        completion = nil
        state.scrub(to: position)
    }
    func snap() { state.snap(); scheduleCompletion() }
    func step(_ offset: Int) { state.step(offset); scheduleCompletion() }
    func select(_ card: ClinicalCard) {
        if state.frontCard == card && state.phase == .settled {
            state.toggleFront()
        } else {
            state.focus(card)
            scheduleCompletion()
        }
    }

    func adopt(_ target: OrbitTarget) {
        if state.adopt(target) { scheduleCompletion() }
    }

    private func scheduleCompletion() {
        completion?.cancel()
        let revision = state.revision
        completion = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(Self.settleDuration))
            } catch {
                return
            }
            self?.state.finish(revision: revision)
            self?.completion = nil
        }
    }
}
