import Foundation

struct SharedHandoverReplica {
    private(set) var shared = SharedHandoverSnapshot()
    private(set) var version: SharedHandoverVersion?
    private var participant: UUID?
    private var joinedAt = Date.distantPast

    var isActive: Bool { participant != nil }

    mutating func begin(participant: UUID, joinedAt: Date, snapshot: SharedHandoverSnapshot) {
        self.participant = participant
        self.joinedAt = joinedAt
        shared = snapshot
        version = SharedHandoverVersion(count: 0, joinedAt: joinedAt, participant: participant)
    }

    mutating func end() {
        participant = nil
        version = nil
    }

    mutating func localChange(_ snapshot: SharedHandoverSnapshot) -> SharedHandoverMessage? {
        guard let participant, let version, snapshot != shared else { return nil }
        let next = version.next(joinedAt: joinedAt, participant: participant)
        shared = snapshot
        self.version = next
        return SharedHandoverMessage(snapshot: snapshot, version: next)
    }

    mutating func receive(_ message: SharedHandoverMessage) -> SharedHandoverSnapshot? {
        guard isActive, let version, message.version > version else { return nil }
        self.version = message.version
        shared = message.snapshot
        return message.snapshot
    }

    var catchUp: SharedHandoverMessage? {
        version.map { SharedHandoverMessage(snapshot: shared, version: $0) }
    }
}
