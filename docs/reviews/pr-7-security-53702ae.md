Source: subagent agent-a1a66deeb2e25590f, SubagentHandback call toolu_015iJouZxDNKjVz8rMmaF816, finished (2026-12-26T22:10:31.394Z), session 88b2c104-b37d-4b0c-8bc4-f3f46f366154

# Security review: `fix/kromka-track-gestures` (head 53702ae)

**Result: no HIGH or MEDIUM vulnerabilities with confidence of 8 or more.** This was a static, read-only review: nothing was built or run. Paths below are under `Kromka/Sources/KromkaKit/` unless stated otherwise.

## Paths traced

**1. Forged Spotify notification to a posted key: ruled out**
- Any local process can post `com.spotify.client.PlaybackStateChanged`. The handler (`AppController.swift:148-152`) only updates in-memory state and may draw the overlay. It never calls `levels.step`.
- The only caller of `levels.step` is `AppController.swift:127`, inside `move()`. That is reached only from a `.moved` gesture event (`AppController.swift:110`), which starts in the multitouch driver callback (`TouchEngine.swift:88-117`, `121-124`). The diff adds no other route.
- The delayed restart callback (`AppController.swift:135`, `154-156`) also only shows the overlay.
- The notification controls one boolean in the new rule (`TrackReport.swift:54-58`):
  - A forged "Playing" lets a real user gesture send its media key. Before this branch the key was always sent, so this adds no capability.
  - A forged "Paused" can suppress the key. That only affects availability, which is out of scope.
- The key codes are constants: 17/18 for tracks and Control-Tab for tabs (`SystemLevels.swift:36-42`, `166-181`). No notification content reaches them, and a track gesture gives at most one step (`ActionRunner.swift:37-39`).

**2. Use of Kromka's Accessibility permission by another process: ruled out**
- The diff adds no IPC, URL scheme, scripting interface or event tap. The new inputs are the wider use of the existing notification, the app-termination observer and the Core Audio process list.
- The `AXIsProcessTrusted()` check still comes before any key is posted (`AppController.swift:125`).
- `appQuit` compares a bundle identifier (`AppController.swift:158-161`). An app that fakes Spotify's identifier can only clear the remembered state.
- An app can also influence `appsWithSound()` by playing sound or by its choice of bundle identifier. That only allows or blocks a key for a gesture the user is making.

**3. Injection through title or artist: ruled out**
- Values are cast with `as? String`, limited to 200 Unicode scalars and reduced to one line (`TrackReport.swift:14-25`).
- They are drawn only with `Text(verbatim:)` and `lineLimit(1)` (`LevelOverlay.swift:82-87`), so there is no Markdown, localization or format-string interpretation.
- The panel ignores mouse events (`LevelOverlay.swift:139`).
- The overlay opens for a report only within 2 seconds after a real track gesture at a horizontal edge (`TrackReport.swift:74-84`). A forged title inside that window is possible, but it was already possible before this branch and has no security impact.

**4. Data exposure: ruled out**
- The song is held only in memory (`TrackReport.swift:41`). It is replaced or erased on every report (`:45-48`) and erased when Spotify quits (`:50`).
- The list of apps with sound is a temporary value used in one comparison (`AppController.swift:126`).
- A search of the sources found no logging or network code in KromkaKit. `UserDefaults` holds only preferences and two setup flags (`Settings.swift:70`, `AppController.swift:56`, `241`).
- The self-check prints only the number of apps with sound, not their names (`Kromka/Sources/KromkaChecks/main.swift:192`).

**5. Memory safety in `appsWithSound()` (`SystemLevels.swift:87-113`): no defect found**
- **Buffer size:** the array is allocated from the size Core Audio reported (`:96-97`), and the same `size` is passed as the capacity (`:99`). The SDK header defines `ioDataSize` as the buffer size on entry and the bytes used on exit, so a list that grows between the calls stays within the buffer.
- **Shrinking list:** `prefix(Int(size) / stride)` (`:101`) uses only the returned entries, and an empty result is rejected.
- **Scalar and pointer reads:** the running flag is a `UInt32` with a matching size (`:102-105`), as the header specifies. The name uses a pointer-sized optional `Unmanaged<CFString>` with a matching size (`:107-110`).
- **Ownership:** the header for `kAudioProcessPropertyBundleID` says the caller must release the returned object, so `takeRetainedValue()` (`:111`) is correct: no over-release and no leak. On an error status the pointer is not touched, and a nil result becomes `""`.
- **Stale process ID:** a process that exits during the loop is an object ID, not a pointer. The code handles any error status.

**6. Overlay placement: no security relevance**
- `LevelView.frame` (`LevelOverlay.swift:31-38`) uses only the edge and the screen geometry, with no untrusted input.

**7. Secrets, crypto, code execution: nothing added**
- The diff has no process launch, dynamic loading, deserialization, credentials or crypto. `Kromka/Info.plist` changes only the version numbers.
