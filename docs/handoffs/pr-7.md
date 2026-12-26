# PR 7: Kromka: fix track gestures on pause and restart

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/7
**Head SHA:** 53702ae8c2ad8e95c79252fedfed9613e038e85d
**Spec:** `docs/specs/kromka-track-fixes.md`, items 1-5
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26, relayed by the session that wrote the spec): the pull-request package is approved, "Да, в новой сессии (Recommended)" (yes, in a new session).

## Scope

- `Kromka/Sources/KromkaKit/TrackReport.swift`: `SpotifyState` remembers the song or erases it and decides whether the key is sent; `TrackSwitch` decides when the remembered song is shown.
- `Kromka/Sources/KromkaKit/SystemLevels.swift`: reads which apps output sound (public Core Audio).
- `Kromka/Sources/KromkaKit/AppController.swift`: asks the rule before the key, waits 0.3 seconds after "previous", notices that Spotify quits.
- `Kromka/Sources/KromkaKit/LevelOverlay.swift`: the window place is a pure function; a visible overlay moves to another edge.
- `Kromka/Sources/KromkaChecks/main.swift`: 13 new self-checks.
- `Kromka/Info.plist`: version 0.5.1. `Kromka/README.md`: the restart title, the pause rule, the privacy rule.
- `docs/backlog.md`: the line about a gesture at another edge is removed. `docs/specs/kromka-track-title.md`: item 6 is marked as replaced.
- `scripts/build-app.sh`, the `build.sh` files and `.claude/settings.json` are unchanged.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| A report without a readable state counts as "no report yet" | the song is erased and any sound lets the key through | treat it as a pause | if Spotify changes its message format, gestures keep working while it is heard | — |
| After Spotify quits, its state is unknown again | the next start begins like the first one | keep "not playing" | a newly started Spotify has not reported anything | — |
| An empty list of audio processes counts as "cannot be read" | the key is sent as before | treat it as silence | the list was empty only inside the Bash sandbox; outside it held 28 processes | a Mac really has no audio process; the key is then sent as before |
| An app with sound but without a readable name counts as another app | the key is sent | ignore it | same direction as the spec's edge cases | — |
| The overlay's own copy of a title stays until it hides, also after a pause | up to about 2 seconds | hide it at once | the spec erases the remembered song; the overlay's time is unchanged | — |

## Check first: sound of a browser

Recorded on the owner's Mac on 2026-12-26 for 75 seconds with a read-only meter, which logged only "spotify" or "other", Spotify's state and the times of mouse clicks. The owner was asked to play a video with sound in their usual browser and to pause it with a click; Spotify was to be paused.

- "Other" output sound from the start of the recording, so a playing browser is seen.
- The output closed 10.4 seconds after the click at 24.1 s, which is taken as the pause.
- The meter did not record which app it was. One recording, one browser.

Consequence, covered by the spec's table of choices: for about 10 seconds after a pause in the browser a gesture still sends the key and can start paused media. The README says so.

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds and the self-checks pass | the run below |
| 2 | The song is remembered only while Spotify plays, erased on any other state | 3 self-checks "song is ..."; negative run without the erasing. That a real quit of Spotify reaches the rule: by reading the code only |
| 3 | The remembered title only after "previous", without a report and without another gesture | 5 self-checks from "restart shows ..." to "side edges show no remembered song" |
| 4 | The key by the rule in item 3, for every combination of state and sound | 3 self-checks: playing, not playing, unknown, each with six kinds of sound; negative run without the rule |
| 5 | An overlay for a new edge gets that edge's frame while visible | 2 self-checks over all pairs of edges; negative run with the old condition |
| 6 | "Previous" in the middle of a song shows its title | owner |
| 7 | Spotify paused: nothing happens; browser playing: it works | owner |
| 8 | Volume right after a track switch appears at its own edge | owner |

Spec item 3, "no key, no overlay, no haptic tick", at all four edges: by reading the code, `AppController.move` returns before all three and does not look at the edge.

## Checks

- `./Kromka/build.sh check` outside the sandbox, 2026-12-26, before the commit: 67 ok, "All checks passed", exit 0, hardware levels included. After that run only one paragraph of the README changed; the code is the same as at 53702ae.
- Negative runs at the same time, on temporary copies, in the sandbox:
  - without the erasing: "song is erased on any other state" failed, "1 failed";
  - without the rule: "song is erased when Spotify quits", "after a pause only another app counts" and "before the first report any sound counts" failed, "3 failed";
  - with the old window condition: "visible overlay moves only to another edge" failed, "1 failed".
- There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context before the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | 53702ae | `docs/reviews/pr-7-first-53702ae.md` | 153,778 tokens |
| security | `/security-review` | 53702ae | `docs/reviews/pr-7-security-53702ae.md` | 174,580 tokens or more |

The first pass reported no important finding. By default the command leaves minor findings and bugs older than the change out of its report; the review file holds its full output. "All" means at most 32 findings in this command. No code changed after the first pass, so there is no fix pass.

`/security-review` was run because the change decides when a key is sent to other apps. It found nothing of high or medium severity: a false Spotify message cannot send a key without a gesture. It was one read-only pass by a subagent on the session's model; no second pass was needed without findings.

These are the agent's own checks, not an independent review.

## Not verified

- The new version was not run as an app by the agent: the overlay on screen, the real key and the haptic tick are on the owner's list.
- Other browsers and players, muted videos, calls, and Spotify playing on another device.
- The 0.3 seconds come from the spec; the delay was not measured inside 0.5.1.
- Any local app can send Spotify's message. A false "Paused" now blocks the track gesture until the next report or until another app outputs sound; a false "Playing" lets the key through, but only after a gesture.

## Owner's hand checks

1. Spotify plays, "previous" in the middle of a song at the top edge: the song restarts and its title and artist appear.
2. Spotify paused and nothing else playing: a track gesture does nothing, no overlay and no tick. With a video playing in the browser it works.
3. A track switch, then at once volume at the right edge: the volume appears at the right, whole.

## Validation: owner

2026-12-26, at 53702ae8c2ad8e95c79252fedfed9613e038e85d, after the owner installed version 0.5.1 with `./Kromka/build.sh install` from the worktree: "Всё ок" (all ok), in answer to the hand checks above. In chat check 2 was sent as two items: Spotify paused with silence, and Spotify paused with a video playing in the browser.

## Merge record

- Merged SHA: 53702ae8c2ad8e95c79252fedfed9613e038e85d, equal to the validated SHA and to the SHA in the merge card. Merge commit: 365ffae6bbec84492f6258699f5ea1e88b0db833.
- The card came before the merge; the owner merged on 2026-12-26.
