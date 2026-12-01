# Read one room card in a movable window

## Context

The launcher could obscure content in the immersive room. The Dashboard also opened beside a separate controller, and the resulting footprint could extend outside the default view. Expanding clinical cards at their equipment could cause overlapping text and interactive targets.

## Decision

- Put Dashboard controls in a bottom ornament. Place the compact Spatial controls below the previous window on entry and open details above the controls. Keep the Orbit toggle with the Spatial controls.
- Keep compact clinical cards at their equipment in the room. Selecting a card there or in the SBAR menus opens its details in one movable window. Selecting another card updates the same window. The patient introduction stays visible in the room.
- Use the existing SharePlay disclosure field to share which room card is selected. The system manages the local reading window position. Turning Orbit off restores the room selection.

## Consequences

The default room view leaves more space around equipment and other interactive targets. During a study session, room participants can read one detailed card at a time and use Dashboard for simultaneous comparisons. Earlier SharePlay snapshots with multiple expanded room cards show the first card in SBAR order on updated clients.
