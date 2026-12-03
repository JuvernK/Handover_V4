# 1. Card links ride the shared snapshot

Date: 2026-12-02. Status: superseded by [ADR 0003](0003-share-card-link-editing.md) for SharePlay link editing and undo.

## Context

The outgoing nurse draws directed links between room card items while talking through the handover. Other devices in the SharePlay session must see the same links. The nurse draws every link by hand; the app never suggests or creates links. In the study, usually one nurse draws.

## Decision

Links are a list in `SharedHandoverSnapshot` and sync last-writer-wins with the rest of the snapshot. We chose this over a separate, union-merged event log because it reuses the existing sync with no new message type.

## Consequences

- **Concurrent edits can lose links.** A device replaces the whole snapshot when it receives a newer one. A link drawn at the same moment another device changes anything, even collapsing a card, can disappear. Links drawn before SharePlay starts can be lost: a joining device always adopts the group's snapshot, which drops links it drew on its own, and the first device loses its links if the joiner changes anything before its catch-up arrives.
- **Both devices need the same build.**
  - The new decoder accepts snapshots without `links`, so a device on this build can still sync with one on an older build.
  - But an older build republishes snapshots that carry no links, which clears them on the newer device.
- **Plain-text items use positional IDs**, for example `p2.escalation.trigger.1`. Reordering, adding or blanking those strings in the patient data moves existing links to other items.
- **Endpoint positions are computed by the app.** `BillboardComponent` turns cards toward the viewer at render time but never writes the rotation back to the entity. So the app repeats the same look-at from the head position, which it reads through ARKit world tracking. If the two ever disagree, line ends drift off their rows.
- **Deferred:** named stories, undo, deleting a single link, research logging. If several people draw at once, move links to an event log that merges by union instead of replacing.
