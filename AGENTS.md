# Handover V4

Handover V4 is a visionOS research prototype for ICU handover. The study runs with two participants, one per device, sharing a session through SharePlay. This is the tested setup, not a limit: do not add code or tests that enforce a participant count.

## Communication

- Chat primarily in Simplified Chinese, keeping established technical terms in English. Write repository files, comments, commits and PRs in English.
- Be concise and conversational; lead with the conclusion. Do not use em dashes.
- For decisions affecting architecture, dependencies, data models or workflow, include one sentence explaining the main benefit and downside.
- Do not add AI attribution or Co-authored-by lines to commits, issues or PRs.

## Workflow

- For new tasks, branch from the latest `main` as `<type>/<kebab-case>` and title the PR `<type>: ...` with the same type. Work on the current branch when explicitly requested. Never implement or commit directly on `main`.
- Before non-trivial edits, state the plan and affected files. Keep changes focused and maintainable; get buy-in before adding complexity for speculative edge cases.
- Reproduce bugs through the affected user flow before fixing them. During E2E checks, flag UI problems and address them where appropriate.
- Push the branch and open a Draft PR against `main`. Fix failing CI checks before requesting final review; the user merges.
- PRs explain motivation, user-visible effects, validation and related issues. For non-trivial changes, obtain an independent review against tests and applicable data-model rules before leaving Draft.
- For UI changes, provide before and after visionOS Simulator screenshots. If upload is unavailable, save them outside the repo and report the path. Only curated images under `docs/images/` may be committed.

## Implementation

- Reuse existing types and components before introducing new ones; explain why a new abstraction is needed. Extract shared code on the third occurrence and justify abstractions in the PR.
- Treat SharePlay as a core requirement of the collaborative study. Sync every handover action and its visible state across devices so each participant can follow what the others are doing, including in-progress actions such as selecting a link source or moving a room card. Use `SharedHandoverSnapshot` for shared state and cover changes with replica tests.
- Get explicit approval before adding third-party dependencies or changing the data schema. Use consistent domain terminology.
- Use the [module map](docs/module-map.md) to find the entry point for a change. Update it when ownership or entry points change.
- Write an [ADR](docs/adr/) only for a significant study or architecture decision. Capture the decision, why it was made, and its trade-offs. Leave implementation details to code and tests.
- Use standard Swift conventions. Say intent in code (names, types, extracted functions, tests) rather than comments. Keep generated output, machine-specific settings and secrets out of Git; update `.gitignore` as needed.
- For new screens, controls or navigation patterns, consult the specific [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/) page and name it in the PR. Prefer native SwiftUI components and system styles. Small UI tweaks need no lookup.

## Enforced rules

`scripts/check-conventions.sh` enforces these. Turn on the local hook once per clone with `git config core.hooksPath .githooks`.

| Rule | Enforced by |
| --- | --- |
| No new Swift comments (whole-line `//`, `///`, `/*` openings, and trailing `// `), except `// swiftlint:` directives and `keep: <reason> (expires YYYY-MM-DD, approved by <name>)` lines for platform behaviour the code cannot show. Expired keeps fail. Without a head argument it also checks uncommitted edits. Lines inside a `/* */` block are not checked. | `comments` check in the pre-push hook and the Conventions workflow |
| Pushed branch is `<type>/<kebab-case>` with type `feat`, `fix`, `refactor`, `docs`, `test` or `chore`, so the hook also refuses direct pushes to `main`. | `branch` check in the pre-push hook; `pr` check in the workflow |
| PR title starts with the branch's `<type>: `, and the PR targets `main` (no stacked PRs). | `pr` check in the Conventions workflow |

When a correction repeats, add its check here instead of another sentence above.

## Validation

Before committing, pushing, opening a PR or reporting work complete, run strict SwiftLint and the visionOS build on the final changes. Both must pass; fix failures and rerun the checks after further Swift or build-configuration edits. If either check cannot run, report the blocker and leave the work unverified.

```sh
swiftlint lint --strict --no-cache
scripts/check-conventions.sh comments origin/main
xcodebuild -project Handover_V4.xcodeproj -scheme Handover_V4 -destination 'generic/platform=visionOS Simulator' -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Validate affected interactions in the simulator or on device. For handover changes, verify on two SharePlay devices that each participant can see the other's actions and their effects. Lint and a successful build do not establish behavioral, E2E or synchronization coverage. Report what ran and any validation gaps before requesting review. Document setup and local validation commands when introducing a framework.

### Tests

`Handover_V4Tests` (Swift Testing) covers model, state and SharePlay replica rules; `Handover_V4UITests` (XCUITest) drives the launcher, immersive entry and mode switches. Both run with the app scheme on a booted Apple Vision Pro simulator. Serial runs avoid simulator clone install failures. Running them is optional; they do not cover two-device SharePlay.

```sh
xcodebuild test -project Handover_V4.xcodeproj -scheme Handover_V4 -destination 'platform=visionOS Simulator,name=Apple Vision Pro' -parallel-testing-enabled NO
```
