import Foundation

/// Retains the latest change to each link creation and each participant's start item for the session.
/// Removed values keep their version so older messages cannot bring them back.
struct SharedCardLinkEdits: Codable, Sendable {
    private struct LinkInstance: Codable, Hashable, Sendable {
        let link: CardLink
        let creation: UUID?
    }

    private struct LinkEdit: Codable, Sendable {
        let version: SharedHandoverVersion
        let isPresent: Bool
    }

    private struct SourceEdit: Codable, Sendable {
        let version: SharedHandoverVersion
        let item: String?
    }

    private var links: [LinkInstance: LinkEdit] = [:]
    private var sources: [UUID: SourceEdit] = [:]
    private(set) var clock = 0

    mutating func record(from previous: SharedHandoverSnapshot, to next: SharedHandoverSnapshot,
                         version: SharedHandoverVersion) {
        clock = max(clock, version.count)
        let added = instances(in: next)
        let existing = instances(in: previous)
        for link in existing.subtracting(added) {
            links[link] = LinkEdit(version: version, isPresent: false)
        }
        for link in added.subtracting(existing) {
            links[link] = LinkEdit(version: version, isPresent: true)
        }
        for participant in Set(previous.linkSources.keys).union(next.linkSources.keys)
        where previous.linkSources[participant] != next.linkSources[participant] {
            sources[participant] = SourceEdit(version: version, item: next.linkSources[participant])
        }
    }

    mutating func merge(_ received: Self) {
        clock = max(clock, received.clock)
        links.merge(received.links) { current, incoming in current.version < incoming.version ? incoming : current }
        sources.merge(received.sources) { current, incoming in current.version < incoming.version ? incoming : current }
    }

    func apply(to snapshot: inout SharedHandoverSnapshot) {
        var active = instances(in: snapshot)
        for (instance, change) in links {
            if change.isPresent {
                active.insert(instance)
            } else {
                active.remove(instance)
            }
        }
        snapshot.links = Set(active.map(\.link)).sorted { ($0.source, $0.target) < ($1.source, $1.target) }
        snapshot.linkCreations.removeAll()
        for instance in active {
            if let creation = instance.creation {
                snapshot.linkCreations[instance.link, default: []].insert(creation)
            }
        }
        for (participant, change) in sources {
            snapshot.linkSources[participant] = change.item
        }
    }

    private func instances(in snapshot: SharedHandoverSnapshot) -> Set<LinkInstance> {
        Set(snapshot.links.flatMap { link in
            if let creations = snapshot.linkCreations[link], !creations.isEmpty {
                return creations.map { LinkInstance(link: link, creation: $0) }
            }
            return [LinkInstance(link: link, creation: nil)]
        })
    }
}
