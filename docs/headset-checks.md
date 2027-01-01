# Headset checks

Nothing in this list has been confirmed on a physical headset. The changes were checked only by code review, automated tests and the visionOS Simulator, which cannot show two people in SharePlay.

## Run these first

Before the next study session, run S1 to S3, H1, H2 and H3. They decide whether the shared Dashboard works at all, and whether participants can use Dashboard reordering and the Orbit ring.

Use a build of `main` at bea4842 or later. Change each Result to Pass or Fail as you go, and add what happened if something fails.

**Between study participants, quit and relaunch the app on both headsets.** Links, the Dashboard order, the presentation mode and Orbit view otherwise carry over into the next session.

## One headset (H1 to H16)

Start each check from the Launcher with **Enter ICU Immersive Space**. For H2 and H4, ask someone who has not seen the prototype, because you already know where the ring is and what the cards contain.

| Check | What to do | What should happen | PR | Result |
| --- | --- | --- | --- | --- |
| H1 | In Dashboard mode, drag a section by its three-line handle onto another section. | The section takes that position. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| H2 | In Spatial mode, turn on **Orbit view** while standing. Do not mention the ring. | The person notices the ring without a hint. | [78](https://github.com/JuvernK/Handover_V4/pull/78) | Not tested |
| H3 | In Orbit view, step through every card with **Next**, first standing, then seated on the chair used in the study. | The ring never crosses a card's text. The likely failure is a low seat, with eyes below about 1.1 m. | [78](https://github.com/JuvernK/Handover_V4/pull/78) | Not tested |
| H4 | In Spatial mode, look around all 10 cards, then step through them in Orbit view. Do this standing and seated. | Cards are readable, not crowded and clear of the ring, and the person does not find them overwhelming. | [76](https://github.com/JuvernK/Handover_V4/pull/76) | Not tested |
| H5 | Read the Dashboard from where you start, standing and then seated. Look down at Room Controls. | The text is comfortable to read without tilting your head back. The white move handle is easy to find, and Room Controls is easy to reach. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| H6 | In Spatial mode, view the Family card from several places around the bed, with Systems Assessment expanded. | The Family card does not overlap Systems Assessment. From the right side of the bed, Vitals is known to cover a little of its left edge, so check that Family is still readable there. | [76](https://github.com/JuvernK/Handover_V4/pull/76) | Not tested |
| H7 | Close the Room Controls window inside the ICU, once in Dashboard mode and once in Spatial mode. | It reopens once each time, within reach. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| H8 | Inside the ICU, take the headset off and put it back on. | No window appears by itself. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| H9 | Choose **Exit ICU Immersive Space**, once from each mode. | Exactly one Launcher is open and Room Controls is gone. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| H10 | Start entering the ICU, then cancel before it opens, if visionOS offers a way to cancel. | The Launcher stays open and you can enter again. This could not be tested in the Simulator. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| H11 | On BED-04 in Spatial mode, open Plan. Look at the left part of the Family card and pinch, then pinch and drag it. | Family responds, not Plan. | [80](https://github.com/JuvernK/Handover_V4/pull/80) | Not tested |
| H12 | In Spatial mode with the cards open, on BED-01 and then BED-04, find the Escalation and Medications titles from the bedside. Look from the front and to the left from the foot of the bed, then pinch each title. | Both titles are visible and respond. The likely failures are Plan covering Escalation, and Lines & Access covering Medications. | `main` | Not tested |
| H13 | Turn VoiceOver on, then enter the ICU. Move through the Dashboard, then switch to Spatial mode and move through the cards. Repeat for several entries. | VoiceOver reads the Dashboard and every card on each entry. If it goes silent, exit and enter again, and note whether the text comes back. | `main` | Not tested |
| H14 | In Spatial mode, collapse Plan and Systems Assessment. Look at and pinch each machine twice: the bedside monitor, the infusion pumps, the pump rack, the IV stand and the ventilator. Repeat in Orbit view. | Each machine highlights when you look at it and is easy to target, including the thin IV stand. It toggles Vitals, Medications (pumps and rack), Lines & Access or Systems Assessment. In Orbit view, the card also comes to the front. | [86](https://github.com/JuvernK/Handover_V4/pull/86) | Not tested |
| H15 | In Spatial mode, find a part of the open Medications card that the pump rack covers. Drag the card from there twice, moving your head during one drag. Next, stand with a card behind you and drag on a machine in front. Then turn on Link items and pick a row that a machine covers. | The card follows each drag without jumping and stays where you release it. The card behind you does not move. With Link items on, the row is picked and no card toggles. | [86](https://github.com/JuvernK/Handover_V4/pull/86) | Not tested |
| H16 | Install a signed Release build, from an Archive or TestFlight. Open it, enter the ICU and switch to Spatial mode. Needed only if the study will use a Release build. | It installs, opens and switches modes without a crash. | [85](https://github.com/JuvernK/Handover_V4/pull/85) | Not tested |

## Two headsets in SharePlay (S1 to S19)

Install the same build on both headsets. An older build cannot read the new Family card and drops the whole update. Except in S14, connect over FaceTime with spatial Personas on, because SharePlay gives a seat only to spatial participants.

| Check | What to do | What should happen | PR | Result |
| --- | --- | --- | --- | --- |
| S1 | Start SharePlay from the Launcher, then enter the ICU in Dashboard mode. One person points at a section and the other names it. | Both see one Dashboard in the same place, facing them and readable from 1.2 m. Nobody stands inside it, the bed or a wall. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S2 | One person drags the handle under the Dashboard and lets go. Then swap. | The Dashboard moves for the partner when the drag ends, not during it. No prompt to stop SharePlay appears. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S3 | Repeat S2 after starting SharePlay from **Options** in Room Controls inside the ICU. Try each person joining first. | No prompt to stop SharePlay appears, and Room Controls does not jump in front of the Dashboard. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S4 | Join from the Launcher and wait before entering the ICU. | Joining works and both people are placed sensibly. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S5 | Switch from Dashboard to Spatial and back. Then exit and enter the ICU again, with each person exiting once. | SharePlay stays connected. In Spatial mode both stand at the foot of the bed, 1 m apart. Each exit leaves one Launcher on both headsets. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S6 | One person reorders the Dashboard sections. | The partner sees the same order. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S7 | Turn on Orbit view and step through the cards from both positions. | Both see the same front card, and the ring crosses no card from either position. | [78](https://github.com/JuvernK/Handover_V4/pull/78) | Not tested |
| S8 | Each person links an item on one card to an item on another. | The item the person picked is the one linked, and the link shows for both. | [61](https://github.com/JuvernK/Handover_V4/pull/61) | Not tested |
| S9 | Make a link, tap **Clear links** and cancel. Tap it again and confirm. | Cancel keeps the link for both. Confirming removes it for both. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| S10 | Make a link, turn **Link items** off, then tap **Undo**. | The link goes for both, and Link items stays off for both. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| S11 | Make one person's ICU entry fail, using a temporary test build that forces the failure. Then repeat with an entry that the person cancels, if H10 shows a way to cancel. | In both cases, a partner still at the Launcher stays there or returns there. A partner already in the ICU stays, and the other headset tries once more to join them. After that, Enter retries. | [75](https://github.com/JuvernK/Handover_V4/pull/75) | Not tested |
| S12 | One person expands, collapses and drags the Family card, then brings it to the front in Orbit view. | The partner sees each change. | [76](https://github.com/JuvernK/Handover_V4/pull/76) | Not tested |
| S13 | Link the family contact, then the family notes, to items on other cards. | Both links show for the partner. | [76](https://github.com/JuvernK/Handover_V4/pull/76) | Not tested |
| S14 | Share between two people in the same physical room, without FaceTime. | Find out whether the Dashboard lines up for both. A mismatch is likely, because SharePlay cannot move people who are physically present. | [77](https://github.com/JuvernK/Handover_V4/pull/77) | Not tested |
| S15 | One person enters the ICU and moves a card and the Dashboard. Make the other person fail to follow, using a temporary test build. That person then chooses Enter ICU Immersive Space. | The first person stays in the ICU and their layout does not change. Nothing retries by itself, and choosing Enter tries again. | [79](https://github.com/JuvernK/Handover_V4/pull/79) | Not tested |
| S16 | One person enters the ICU alone and moves a card. The other waits at the Launcher. Start SharePlay, then repeat with the other person joining first. | The person in the ICU stays with their layout, and the other is brought in and sees the same layout. | [82](https://github.com/JuvernK/Handover_V4/pull/82) | Not tested |
| S17 | With both in the ICU, one person exits at the same moment as the other lets go of a dragged card. Try it several times, then swap. | Both leave every time, and the cards are back in their starting positions on the next entry. | [83](https://github.com/JuvernK/Handover_V4/pull/83) | Not tested |
| S18 | After the failed follow in S15, the person at the Launcher leaves SharePlay. Without relaunching, they enter the ICU alone. | The cards and the Dashboard are in their starting positions. | [81](https://github.com/JuvernK/Handover_V4/pull/81) | Not tested |
| S19 | One person taps each machine in Spatial mode, then in Orbit view. Then swap. | The partner sees the same card open, collapse or come to the front, and the same machine outlines. | [86](https://github.com/JuvernK/Handover_V4/pull/86) | Not tested |

If S1 fails, first check that both people have a spatial seat. When only one does, the code places the Dashboard 1.2 m apart on the two headsets.

Four behaviours are already known, so do not record them as new faults:

- If one person moves the Dashboard while the other opens or closes a section, one of the two changes is lost.
- After a failed follow, if the person in the ICU leaves SharePlay, exits the ICU and rejoins, they can be pulled back into an empty ICU. Exiting once more clears it.
- If Room Controls is closed while the ICU is still opening or closing, it does not reopen.
- If someone leaves SharePlay, rejoins from inside the ICU and exits straight away, both can stay in the ICU. Exit a second time.

## What is verified and what is inferred

The bedside seats in Spatial mode are the only related behaviour seen on two headsets, and their code was restructured afterwards ([PR 61](https://github.com/JuvernK/Handover_V4/pull/61)). Everything in the middle column below comes from code, tests or the Simulator.

| Topic | Verified without a headset | Inferred, so test it |
| --- | --- | --- |
| Shared Dashboard ([PR 77](https://github.com/JuvernK/Handover_V4/pull/77)) | For one person, it is readable and the handle moves it. In a test of the sync code, two simultaneous drags ended in the same place. | The stop-SharePlay prompt came from dragging a window that visionOS controlled. Apple does not document the prompt, so S2 and S3 are the real test. |
| Dashboard height (PR 77) | Its centre is fixed at 1.6 m until someone moves it. | For a seated eye height of 1.2 m, the centre is about 18 degrees above eye level, which may be tiring. |
| Section reordering (PR 77) | Nothing. The drag could not be triggered in the Simulator, before or after the change. | It may not work now that the Dashboard is inside the room instead of in a window. |
| Orbit ring ([PR 78](https://github.com/JuvernK/Handover_V4/pull/78)) | In geometry checks with estimated card sizes, the ring crossed no card for eyes above about 1.1 m. Simulator images agree for the front card. | The ring's nearest point is now about 27 degrees below eye level, down from about 14, for a standing eye height of 1.6 m. People may miss it. |
| Closed controls, links and failed entry ([PR 75](https://github.com/JuvernK/Handover_V4/pull/75)) | The merged version passed its tests. For one person in the Simulator, a forced failed entry, reopening Room Controls, Clear links and Undo all worked. A cancelled entry was not tested. | The partner sees the right result for each action, and a cancelled entry behaves like a failed one. |
| Family card ([PR 76](https://github.com/JuvernK/Handover_V4/pull/76)) | The merged version passed its tests. In the Simulator with 10 cards, the lowered ring crossed no card and the front card was readable. Family did not overlap Systems Assessment from four viewpoints. | Ten cards may feel like too many. |
| Failed follow (PR 79) | The merged version passed its tests. In the Simulator, a forced failure made one attempt, and each later tap on Enter made one more. A simulation of two devices found no blocking problem. | The person in the ICU keeps their place and layout, and the other person can retry. |
| Input on open cards (PR 80) | The merged version passed its tests. In the Simulator, taps, drags and link picks on the left part of Family went to Plan before the fix and reach Family after it. | Gaze and pinch on a headset reach Family in the same way. |
| Covered card titles (not tied to one pull request) | In the Simulator, open Plan covered the Escalation title when looking left from the foot of the bed. Lines & Access covered most of the Medications title from the front. | The same happens from where a person really stands. The Simulator camera was placed by hand, so H12 is the real test. |
| Meeting, leaving and resetting in SharePlay (PR 81 to PR 83) | The merged versions passed their tests, and simulations of two devices gave the expected results. No real SharePlay session was used. | Real headsets, with real message delays, behave like the simulation. |
| VoiceOver in the ICU (open question from [PR 84](https://github.com/JuvernK/Handover_V4/pull/84)) | When the app was slow during entry, the automated UI tests could lose all ICU text until the ICU was closed and opened again. The cards were still visible. | VoiceOver might lose the text in the same way. Nobody has checked, so this is a question and not a confirmed bug. |
| Tappable machines (PR 86) | In the Simulator, all five machines open and collapse their cards, also in Orbit view. | The machines are easy to target by gaze. By calculation, open cards hide most of the ventilator until Plan and Systems Assessment are collapsed. |
| Release build (PR 85) | Release builds succeed, and the Release app runs in the Simulator. | A signed build installs and runs on a headset. |
