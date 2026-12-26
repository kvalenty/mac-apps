# Spec: Kromka track gesture fixes

**Status:** DECIDED (owner, 2026-12-26)
**Closes:** the line about a gesture at another edge in `docs/backlog.md`.

Owner-stated (source: chat, 2026-12-26), translated: "back" rewinds the track but does not show its title; and "если музыка на паузе, то ничего не должно происходить" (if the music is paused, nothing should happen). Keeping the title of the current song in memory while Spotify plays was approved: "Да, можно" (yes, you may). This spec and its pull-request package were approved: "Да, в новой сессии (Recommended)" (yes, in a new session).

## Objective
A track gesture names the song also when it only restarts it, does nothing while everything is paused, and every overlay appears at its own edge.

## Scope
1. After "previous" at the top or bottom edge, if no report arrives within 0.3 seconds and Spotify's last report says "Playing", the overlay shows the title and artist of the song from that report. The display time is the same as after a report. A report that arrives later replaces it.
2. For this, Kromka keeps the title and artist of one song in memory while Spotify plays. They are erased when Spotify reports any other state or quits. They are never stored or logged. This replaces item 6 of `kromka-track-title.md`.
3. A track gesture sends the key only if Spotify's last report says "Playing" or another app outputs sound. Before the first report, sound from Spotify counts too. Otherwise nothing happens: no key, no overlay, no haptic tick. This holds at all four edges.
4. An overlay for another edge moves to that edge at once, also while the previous one is still visible.
5. Version 0.5.1; the README describes the pause rule and the new privacy rule.

## Non-goals
Titles from the browser, resuming paused music with a gesture, tabs and levels, a setting for this.

## Constraints
No third-party dependency, network access, private framework or new macOS permission.

## Implementation choices

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| Core Audio's list of processes with running output | macOS says which apps output sound now; Kromka reads it only at a track gesture | looking at Spotify's state alone | otherwise gestures would stop working for the browser | an app keeps its output open while paused; the key is then sent as before |
| Spotify's own report decides about Spotify | its output stays open for about 2 seconds after a pause | sound only | the report comes at once, and it also covers Spotify playing on another device | Spotify stops sending reports; its sound is then not enough after a last "Paused" |
| Waiting 0.3 seconds before the remembered title | a restart sends no report, so Kromka waits a moment | show it at once | avoids a flash of the old title; measured reports came within 62 ms | a report takes longer; it then replaces the title |

Evidence, owner's Mac, 2026-12-26, one recording: two of three "previous" gestures while playing gave no report; "next" while paused started Spotify; "previous" while paused gave neither a report nor sound; Spotify's output closed about 2 seconds after each pause. No permission prompt was reported.

**To check first during implementation:** that a playing browser is seen as sound, and how long after a pause. If a playing browser is not seen, stop and ask the owner.

## Edge cases
- The list of processes cannot be read: the key is sent as before.
- Sound that is not music, such as a call or a game: the key is sent as before.
- Kromka started while Spotify was already playing: no title for a restart until the first report.
- Spotify and the browser play at the same time: "previous" may show Spotify's song although the browser reacted.
- Another gesture starts within the 0.3 seconds: the remembered title is not shown.
- No Accessibility permission: the message about it appears as before.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds and the self-checks pass | `./Kromka/build.sh check` |
| 2 | The song is remembered only while Spotify plays and is erased on any other state | self-check; negative run without the erasing |
| 3 | The remembered title is used only after "previous", without a report and without another gesture | self-check |
| 4 | The key is sent or not by the rule in item 3, for every combination of state and sound | self-check; negative run without the rule |
| 5 | An overlay for a new edge gets that edge's frame while visible | self-check; negative run with the old condition |
| 6 | "Previous" in the middle of a song shows its title | owner |
| 7 | With Spotify paused a gesture does nothing; with the browser playing it works | owner |
| 8 | Volume right after a track switch appears at its own edge, not cut off | owner |
