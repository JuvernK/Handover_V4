# 3. Share card link editing

2026-12-03 · Accepted.

Merge link edits independently of room state so concurrent actions such as expanding a card cannot overwrite someone's work. Track each creation independently so undo preserves another participant's contribution when both draw the same arrow.

Links already on any device when it joins are shared too, so join timing cannot drop anyone's links. A device that still holds old links brings them into the next session. This is accepted because the study app is rebuilt for each new patient.

This adds session metadata, including removal records that prevent delayed messages from restoring an undone link. Use the same build on all study devices because older builds can miss link-only updates.
