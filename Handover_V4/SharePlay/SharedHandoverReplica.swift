import Foundation

struct SharedHandoverReception {
    let snapshot: SharedHandoverSnapshot?
    let reply: SharedHandoverMessage?
    let isPartnerImmersed: Bool
}

struct SharedHandoverReplica {
    private(set) var shared = SharedHandoverSnapshot()
    private(set) var version: SharedHandoverVersion?
    private var immersionVersion: SharedHandoverVersion?
    private var participant: UUID?
    private var joinedAt = Date.distantPast
    private var cardLinkEdits = SharedCardLinkEdits()
    private var metParticipants: Set<UUID> = []

    var isActive: Bool { participant != nil }

    mutating func begin(participant: UUID, joinedAt: Date, snapshot: SharedHandoverSnapshot) {
        self.participant = participant
        self.joinedAt = joinedAt
        metParticipants.removeAll()
        let initial = SharedHandoverVersion(count: 0, joinedAt: joinedAt, participant: participant)
        version = initial
        immersionVersion = initial
        cardLinkEdits = SharedCardLinkEdits()
        cardLinkEdits.record(from: snapshot.withoutCardLinks, to: snapshot, version: initial)
        shared = snapshot
        cardLinkEdits.apply(to: &shared)
    }

    mutating func end() {
        participant = nil
        version = nil
        immersionVersion = nil
    }

    mutating func localChange(_ snapshot: SharedHandoverSnapshot) -> SharedHandoverMessage? {
        var snapshot = snapshot
        snapshot.links.sort { ($0.source, $0.target) < ($1.source, $1.target) }
        guard let participant, let version, snapshot != shared else { return nil }
        let next = version.next(joinedAt: joinedAt, participant: participant, after: cardLinkEdits.clock)
        cardLinkEdits.record(from: shared, to: snapshot, version: next)
        if snapshot.withoutCardLinks != shared.withoutCardLinks {
            self.version = next
        }
        if snapshot.isImmersed != shared.isImmersed {
            immersionVersion = next
        }
        shared = snapshot
        return catchUp
    }

    mutating func receive(_ message: SharedHandoverMessage, from sender: UUID,
                          isInsideICU: Bool) -> SharedHandoverReception {
        let isFirstContact = metParticipants.insert(sender).inserted
        let mayStayInside = isFirstContact || message.snapshot.hasFailedEntry
        let staysInside = mayStayInside && isInsideICU && keepImmersion(over: message)
        let snapshot = receive(message)
        return SharedHandoverReception(snapshot: snapshot, reply: staysInside ? catchUp : nil,
                                       isPartnerImmersed: message.snapshot.isImmersed)
    }

    private mutating func keepImmersion(over message: SharedHandoverMessage) -> Bool {
        guard let participant, let version, shared.isImmersed, !message.snapshot.isImmersed,
              message.version > version || hasNewerImmersion(message) else { return false }
        let next = max(message.version, version).next(joinedAt: joinedAt, participant: participant,
                                                      after: cardLinkEdits.clock)
        self.version = next
        immersionVersion = next
        return true
    }

    private func hasNewerImmersion(_ message: SharedHandoverMessage) -> Bool {
        guard let version, let immersionVersion else { return false }
        guard let received = message.immersionVersion else { return message.version > version }
        return received > immersionVersion
    }

    mutating func receive(_ message: SharedHandoverMessage) -> SharedHandoverSnapshot? {
        guard isActive, let version else { return nil }
        let previous = shared
        let isNewer = message.version > version
        let isImmersionNewer = hasNewerImmersion(message)
        if isNewer {
            self.version = message.version
            shared = message.snapshot
            shared.isImmersed = previous.isImmersed
            shared.hasFailedEntry = previous.hasFailedEntry
        }
        if isImmersionNewer {
            immersionVersion = message.immersionVersion ?? message.version
            shared.isImmersed = message.snapshot.isImmersed
            shared.hasFailedEntry = message.snapshot.hasFailedEntry
        }
        if let edits = message.cardLinkEdits {
            cardLinkEdits.merge(edits)
        } else if isNewer {
            shared.linkSources = previous.linkSources
            shared.linkCreations = previous.linkCreations.filter { shared.links.contains($0.key) }
            cardLinkEdits.record(from: previous, to: shared, version: message.version)
        }
        cardLinkEdits.apply(to: &shared)
        return isNewer || shared != previous ? shared : nil
    }

    var catchUp: SharedHandoverMessage? {
        version.map {
            SharedHandoverMessage(snapshot: shared, version: $0, cardLinkEdits: cardLinkEdits,
                                  immersionVersion: immersionVersion)
        }
    }
}
