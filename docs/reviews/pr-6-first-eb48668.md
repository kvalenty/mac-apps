Source: ReportFindings call toolu_01TAaiVXVP6JTUbtvmXcbJay (2026-12-26T21:44:32.640Z), main session 458daf67-6ee9-4faf-a463-8618661dcdf6

```json
{
  "level": "high",
  "findings": [
    {
      "file": "Kromka/Sources/KromkaKit/TrackReport.swift",
      "line": 23,
      "summary": "The 200-character limit does not really limit the size of a title. line() uses prefix(200) on Characters, and one Character may hold any number of combining marks, so a report from another local app can still put a huge text into the overlay within 2 seconds after a switch. Fix: limit Unicode scalars instead of Characters and add a self-check with many combining marks.",
      "short_summary": "Title limit counts characters, not their size",
      "failure_scenario": "A local app posts com.spotify.client.PlaybackStateChanged with Name = \"a\" plus a million U+0301 marks right after a gesture. It counts as one Character, passes the limit whole, and the text layout can stall Kromka's main thread.",
      "severity": "nit",
      "category": "security"
    }
  ],
  "display": {
    "hidden_severities": [
      "nit",
      "pre_existing"
    ],
    "first_list": false,
    "written_findings": [
      {
        "file": "Kromka/Sources/KromkaKit/AppController.swift",
        "line": 63,
        "summary": "The overlay can stay on the screen after the fingers are gone. When a trackpad is connected or removed during a gesture, the 10-second timer calls engine.restartIfTrackpadsChanged(), which drops the recognizer, so .ended never arrives and finish() does not run; a track title would then stay too, until the next gesture ends. Fix: call finish() when the engine has restarted, as didWake already does.",
        "short_summary": "Overlay sticks if a trackpad changes mid-gesture",
        "failure_scenario": "The user slides on an external trackpad, it disconnects before the lift, and the timer restarts the engine. travel stays set, hideSoon() is never called, and the overlay remains visible until another gesture ends.",
        "severity": "pre_existing",
        "category": "correctness"
      },
      {
        "file": "Kromka/Sources/KromkaKit/TrackReport.swift",
        "line": 23,
        "summary": "The 200-character limit does not really limit the size of a title. line() uses prefix(200) on Characters, and one Character may hold any number of combining marks, so a report from another local app can still put a huge text into the overlay within 2 seconds after a switch. Fix: limit Unicode scalars instead of Characters and add a self-check with many combining marks.",
        "short_summary": "Title limit counts characters, not their size",
        "failure_scenario": "A local app posts com.spotify.client.PlaybackStateChanged with Name = \"a\" plus a million U+0301 marks right after a gesture. It counts as one Character, passes the limit whole, and the text layout can stall Kromka's main thread.",
        "severity": "nit",
        "category": "security"
      }
    ]
  }
}
```
