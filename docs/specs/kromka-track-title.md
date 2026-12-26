# Spec: track title in the Kromka overlay

**Status:** DECIDED (owner, 2026-12-26)
**Closes:** the Spotify part of the track title line in `docs/backlog.md`; the browser part stays there.

Owner-stated (source: chat, 2026-12-26): "а можно туда добавить инфу про трек который включается?" (can we add information about the track that starts?). The behavior below was offered with two layouts; the owner chose "Да, в две строки" (yes, in two lines). This spec and its pull-request package were approved: "Да, в новой сессии (Recommended)" (yes, in a new session).

## Objective
After a track switch with Kromka, the overlay says what is playing now.

## Scope
1. After a track gesture at the top or bottom edge the overlay shows "Next track" or "Previous track" at once, as before. When Spotify reports the new track, the text changes to the title with the artist under it in smaller type.
2. The title stays for about 2 seconds after it arrives, or until the fingers lift if that is later.
3. The overlay is as wide as the text needs, from 165 to 290 points; a longer line ends with "…". Its height stays 52 points.
4. Only a report that arrives within 2 seconds after a Kromka track gesture is shown. A song that changes by itself shows nothing.
5. Without a report (browser, other players) the overlay behaves as before.
6. (Replaced by item 2 of `kromka-track-fixes.md`, 2026-12-26.) The title and artist are kept in memory only while they are shown. They are not stored or logged.
7. Version 0.5; the README names the feature, its limit to Spotify and the privacy rule.

## Non-goals
Media in the browser, Apple Music, cover art, playback position, a setting for this, and the left and right edges, which show only an icon.

## Constraints
No third-party dependency, network access, private framework or new macOS permission.

## Implementation choices

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| The system message `com.spotify.client.PlaybackStateChanged` | Spotify tells every app on the Mac what it plays; Kromka listens | asking Spotify through Apple Events | needs no permission and no polling | Spotify stops sending or renames it; the overlay then keeps "Next track" |
| Report window of 2 seconds | a later report is ignored | no limit | a song that changes by itself must not open the overlay | Spotify answers later than that, for example on a slow connection |

Evidence: on 2026-12-26 a temporary listener on the owner's Mac received two reports with state, title and artist, without a permission. The delay after a gesture is not measured yet; it is measured during implementation, and a value near 2 seconds goes back to the owner.

## Edge cases
- Paused state, or an empty or missing title: ignored. A missing artist: the title alone, in one line.
- A line break inside the title does not add lines.
- Another gesture starts before the report arrives: the report does not replace its overlay.
- The overlay has already hidden when the report arrives in time: it appears again with the title.
- Two quick switches: the last report wins.
- "Show level on screen" is off: nothing is shown.
- Any local app can send the same message. It can only put a text into the overlay for 2 seconds after a gesture.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds and the self-checks pass | `./Kromka/build.sh check` |
| 2 | A playing report gives title and artist; paused, empty and malformed ones give nothing | self-check; negative run without the state test |
| 3 | A report is used only within 2 seconds after a track gesture and not after another gesture | self-check; negative run without the time limit |
| 4 | A long title keeps the overlay at 290 × 52 points, a short one at 165 or more | self-check |
| 5 | After a switch in Spotify the title and artist appear and can be read | owner |
| 6 | A song that changes by itself shows nothing; the browser shows "Next track" | owner |
