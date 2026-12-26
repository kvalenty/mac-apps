Source: ReportFindings call toolu_017mcC5TSyc83VyMcbue1cPF (2026-12-26T21:27:07.222Z), main session 3061aa6f-21c7-4f5c-a129-9644c8bbdd34

```json
{
  "level": "high",
  "findings": [],
  "display": {
    "hidden_severities": [
      "nit",
      "pre_existing"
    ],
    "first_list": false,
    "written_findings": [
      {
        "file": "Kromka/Sources/KromkaKit/LevelOverlay.swift",
        "line": 111,
        "summary": "The overlay stays at the previous edge when a gesture at another edge starts within about 0.8 seconds. `show` sets the window frame only while `model.visible` is false, so the new content is drawn in the old window, and going from a horizontal to a vertical edge clips it. Fix: also set the frame when the edge has changed; the new spec's edge case should not suggest that the position is right.",
        "short_summary": "Overlay stays at the old edge on a quick edge change",
        "failure_scenario": "Switch a track at the top edge, then within 0.8 s change volume at the right edge: the 58x230 volume overlay is drawn inside the 290x52 window at the top of the screen and is cut off.",
        "severity": "pre_existing",
        "category": "correctness"
      },
      {
        "file": "Kromka/Sources/KromkaKit/LevelOverlay.swift",
        "line": 52,
        "summary": "Messages are not shown at the left and right edges. In `card`, a vertical edge without a level draws only the icon and drops `model.note`, so a failure looks like a normal step. Fix: show messages in a horizontal overlay at these edges, or mark the failure with a different icon.",
        "short_summary": "Messages are dropped at vertical edges",
        "failure_scenario": "Assign Switch tabs to the right edge without the Accessibility permission and slide: a tall overlay with the tab icon appears, no tab switches, and \"Needs Accessibility access\" is never shown.",
        "severity": "pre_existing",
        "category": "correctness"
      },
      {
        "file": "Kromka/Sources/KromkaChecks/main.swift",
        "line": 131,
        "summary": "The width check can stay green while a real overlay text is cut off. `checkOverlay` repeats the six texts as literals, while the app takes them from literals in `AppController.swift`. Fix: move the texts to one public place in `Labels.swift` and use them in both.",
        "short_summary": "Width check uses copies of the overlay texts",
        "failure_scenario": "Someone lengthens \"Needs Accessibility access\" in AppController so that it exceeds 290 points: the window clips the glass, and the self-check still passes with the old text.",
        "severity": "nit",
        "category": "test-coverage"
      }
    ]
  }
}
```
