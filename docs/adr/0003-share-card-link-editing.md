# 3. Share card link editing

2026-12-03 · Accepted.

Merge link edits independently of room state so concurrent actions such as expanding a card cannot overwrite someone's work. Track each creation independently so undo preserves another participant's contribution when both draw the same arrow.

This adds session metadata, including removal records that prevent delayed messages from restoring an undone link. Use the same build on all study devices because older builds can miss link-only updates.
