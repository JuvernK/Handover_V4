# 2. Room card positions are shared and reset with the room

Date: 2026-12-02. Status: accepted.

## Context

People move room cards in Spatial mode when one card covers another, for example Treatment Plan over Escalation. During a SharePlay handover, both nurses need to see the same layout, because card links are drawn between the cards and must land on the same items on every device.

## Decision

Each dragged card's offset from its point of interest is stored in `SharedHandoverSnapshot` and synced last-writer-wins, the same way as links. Offsets are cleared when the immersive space closes, so every session starts from the authored layout.

## Consequences

- **Every study session starts from the same layout.** A layout someone arranged earlier is lost when the room closes. Re-entering the room means moving the cards again.
- **Other devices see the card jump.** A drag moves the card only on the dragging device and is shared when the pinch ends. Other devices then see the card move in one step instead of following the hand. Sending every drag frame over SharePlay was not worth the message rate.
- **Concurrent changes can revert a drag.** A device replaces the whole snapshot when it receives a newer one, so a drag can be undone by any change made on another device at the same moment, not only by another drag. When two such changes tie, the device that joined the session first wins. This is the same loss as for links (see ADR 1).
- **Both devices need the same build.** An older build republishes snapshots without `roomCardOffsets`, which puts the cards back on the newer device.
- **Offsets are in room coordinates.** On a second device, a dragged card lands in the right place only if both devices share the scene origin, as SharePlay's group immersive space is set up to do.
