# 3. Share card link editing

Date: 2026-12-03. Status: accepted.

## Context

During a collaborative handover, participants need to see which item someone has selected as a start, which arrow they draw, and when they undo it. A participant can expand a folded destination card mid-selection and can only connect items on different cards.

## Decision

Share each participant's selected start and each completed link through `SharedHandoverSnapshot`. Merge changes to start items by participant and changes to link creations by their identity. Use `SharedHandoverVersion` to order changes to one key. Keep versioned removals for the session so delayed snapshots cannot restore a cancelled start or an undone arrow. Other snapshot fields retain their existing whole-snapshot merge and version.

Assign each creation a unique identity and display one arrow per directed pair of endpoints. Undo removes the participant's latest creation if it is still present and publishes the restored start with the removal. If two participants draw the same arrow concurrently, undoing one creation keeps the other's arrow visible. The input mode and undo history stay with the person operating the controls. Closing and reopening the ICU in the same app run keeps completed links.

## Consequences

- Participants can select different starts and draw different links at the same time. A concurrent card expansion can arrive without replacing a link edit.
- Messages carry one versioned entry per changed link creation or participant for the session, including removals. Use the same build on each study device. Existing snapshots still decode, and older builds miss some link-only updates.
- Clear links removes the links currently visible to the participant using it. A concurrently added link on different endpoints can survive because it was absent from that view.
