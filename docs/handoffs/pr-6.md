# PR 6: Kromka: show the Spotify track after a switch

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/6
**Head SHA:** a1405331ba2efd151cccd282356be02ea06eee3d
**Spec:** `docs/specs/kromka-track-title.md`, items 1-7
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26): the pull-request package is approved, "Да, в новой сессии (Recommended)" (yes, in a new session).

## Scope

- `Kromka/Sources/KromkaKit/TrackReport.swift` (new): pure code that reads Spotify's report, limits it to one line, and holds the two time rules.
- `Kromka/Sources/KromkaKit/AppController.swift`: listens for the report and shows it when it follows a track gesture.
- `Kromka/Sources/KromkaKit/LevelOverlay.swift`: a second, smaller line for the artist; width 165-290 points; the title is cleared from memory once the overlay has hidden.
- `Kromka/Sources/KromkaChecks/main.swift`: 16 new self-checks.
- `Kromka/Info.plist`: version 0.5. `Kromka/README.md`: the feature, its limit to Spotify, the privacy rule.
- `docs/backlog.md`: the track title line keeps only the browser part. The spec itself is in the first commit.
- `scripts/build-app.sh`, the `build.sh` files and `.claude/settings.json` are unchanged.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| Reports are delivered immediately | macOS normally holds such messages back until an app is active; Kromka asks for them at once | the default delivery | Kromka is almost never the active app, so the report would come too late | — |
| When the fingers lift after the 2 seconds, the title fades at once | the spec says "until the fingers lift if that is later" | another 0.8 seconds, as for levels | follows the spec literally | — |
| Title and artist are cut at 200 Unicode scalars | any local app can send the message, so a huge text is refused | no limit | far more than 290 points can show | — |
| Line breaks and repeated spaces become one space | the title stays in one line | cut at the first line break | nothing of the title is lost | — |
| The work is in a git worktree | a second folder of the same repository, in `.claude/worktrees/` (ignored by Git) | switch the branch in the shared folder | another session uses that folder | — |

## Delay between gesture and report

Measured on the owner's Mac on 2026-12-26 with Kromka 0.4.2 and Spotify, four switches: the report arrived 1 ms after, 16 ms before, 62 ms after and 18 ms before the overlay appeared (seen by polling the window list about every 20 ms). The owner said the tracks changed at once. This is far from the limit of 2 seconds.

An earlier run gave 6.4 and 6.0 seconds and fewer reports than gestures. That meter polled windows on the same thread that waits for the messages, so it could delay or miss events itself; it was rebuilt with separate threads and those numbers are not used. The cause of the difference was not proven.

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds, the self-checks pass | the run below |
| 2 | A playing report gives title and artist; paused, empty and malformed ones give nothing | self-checks; negative run without the state test |
| 3 | Only within 2 seconds after a track gesture, not after another gesture | self-checks; negative run without the time limit |
| 4 | Long title 290 × 52, short one 165 or more | self-checks: 290 × 52 for four long texts; 165 and 189 for short ones |
| 5 | The title and artist appear and can be read | owner |
| 6 | A song that changes by itself shows nothing; the browser shows "Next track" | owner |

Spec item 6 (memory only while shown): by reading the code, `LevelOverlay.hideSoon` clears the title after the overlay has hidden. No self-check covers it.

## Checks

- `./Kromka/build.sh check` outside the sandbox, 2026-12-26, on the content of the head commit right before it was committed: 54 ok, "All checks passed". The run at eb48668 gave the same.
- Negative runs on temporary copies of the same content, in the sandbox:
  - without the state test: "paused report is ignored" and "malformed report is ignored" failed, "2 failed";
  - without the time limit: "late report is ignored" failed, "1 failed";
  - with the old limit in characters: "endless title is cut" failed, "1 failed".
- There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context before the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | eb48668 | `docs/reviews/pr-6-first-eb48668.md`, committed later | 146,066 tokens |
| fix | `/code-review high --max-findings all eb48668..HEAD` | a140533 | `docs/reviews/pr-6-fix-a140533.md` | 185,164 tokens |

| id | pass | category | outcome | evidence |
|---|---|---|---|---|
| 1 | first | security | fixed | the title limit counted characters, which can hold any number of combining marks; now Unicode scalars, a140533; self-check "endless title is cut" and its negative run |

By default the review command leaves nits and bugs older than the change out of its report, except security ones; it was run with that default, and the review files hold its full output. "All" means at most 32 findings in this command. The fix pass reported nothing. No code changed after it.

`/security-review` was not run: the diff changes no clipboard code, permission, event tap, key sent to another app, private framework or signing. It only receives a message. This is the agent's own check, not an independent review.

## Not verified

- The delay was measured with the installed 0.4.2 and a separate listener, not inside version 0.5.
- The agent saw only a picture of the text layout, without the glass and the icon.
- Slow connections, Spotify playing on another device (Spotify Connect), and podcasts.

## Owner's hand checks

1. Spotify plays, switch a track at the top edge, both ways: title and artist in two lines, readable, gone after about 2 seconds.
2. A song in Spotify ends by itself: no overlay.
3. Media in the browser, Spotify paused: "Next track" as before.

## Validation: owner

2026-12-26, at a1405331ba2efd151cccd282356be02ea06eee3d, after the owner installed version 0.5 with `./Kromka/build.sh install` from the worktree: "Всё ок, жду карточку" (all ok, waiting for the card), in answer to the three hand checks above.

## Found after the merge

A gesture at another edge that starts while the title is still shown is drawn in the old window: `LevelOverlay.show` places the window only when the overlay is hidden. For example, volume at the right edge within about 2 seconds after a track switch at the top appears at the top and is cut off. The code is older than this pull request, but the title keeps the overlay visible for about 2 seconds instead of 0.8, so this pull request makes it easier to hit. Neither review pass of this pull request reported it, and it was not in the merge card. Read from the code, not reproduced on screen. It is in `docs/backlog.md`.

## Merge record

- Merged SHA: a1405331ba2efd151cccd282356be02ea06eee3d, equal to the validated SHA and to the SHA in the merge card. Merge commit: 40ab509f299b45e25c2693233d665141e300d013.
- The card came before the merge; the owner merged on 2026-12-26.
- `docs/reviews/pr-6-first-eb48668.md` was left out of the first version of this record, because it holds the full output of the command. The owner then approved committing it and the one of PR 5 (chat, 2026-12-26): "Да, закоммить оба файла ревью" (yes, commit both review files).
