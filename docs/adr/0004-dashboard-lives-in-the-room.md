# 4. The Dashboard lives in the room, not in a window

2026-12-28 · Accepted.

Show the Dashboard as content of the ICU immersive space, at a position shared through `SharedHandoverSnapshot`, so both participants see one Dashboard in one place and either can move it for everyone. For everyone SharePlay has seated, its pose is derived from the shared offset alone, so every device shows the same position and facing. A viewer without a seat stands at the room origin instead, so on that device alone the Dashboard shifts to appear as it does from the first seat.

As a window it could be shared or movable, not both. As the activity's primary scene visionOS pins it to the shared origin and offers to stop SharePlay when it is dragged. Without the association each participant gets a private copy whose position is not shared.

This gives up the system window bar, resize control and ornaments. A handle under the Dashboard moves it, and the mode picker, Exit and options live in the Room Controls window in both modes. Like room cards, the position is sent when the drag ends and resets when the ICU closes (ADR 2).

With the Dashboard in the room no window carries shared content, so the activity associates with no scene (`sceneAssociationBehavior = .none`). Otherwise the system picks an open window, places it at the shared origin where the Dashboard starts, and that window inherits the pinning. The cost is that the Launcher is no longer a shared window before entering the ICU.
