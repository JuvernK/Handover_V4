---
status: accepted
---

# Orbit is a view inside Spatial mode

The launcher offers two presentation modes, Dashboard and Spatial. Orbit is no
longer a third mode: in Spatial mode an "Orbit view" toggle moves the cards from
their equipment onto the Orbit carousel, and the launcher shows the Orbit
controls in place of the SBAR rail. `AppModel.isOrbitViewEnabled` holds the
toggle, `AppModel.isOrbitActive` is true only in Spatial mode with the toggle on,
and the carousel starts and stops on changes to `isOrbitActive`.

The user chose this on 1 December 2026 so participants pick between a window
and the room, and treat Orbit as another way to read the room's cards. Both
Spatial layouts keep the same card disclosure, so turning Orbit view off returns
to the room as it was.

## Considered options

- **Keep three modes.** Rejected because Orbit and Spatial show the same cards
  in the same immersive space.
- **A second segmented picker under Spatial.** Rejected because two stacked
  segmented controls read as one choice; a single toggle is enough for two
  layouts.

## Consequences

- `PresentationMode` has two wire values, and the snapshot gains the required
  `isOrbitViewEnabled` and `dashboard.expandedConcerns` keys, so devices running
  an older build cannot share a session with this one.
- The Orbit view toggle stays on when leaving Spatial mode, so returning to
  Spatial resumes the carousel.
