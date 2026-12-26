Source: ReportFindings call toolu_01R1CBJXGx6Jo2rbd2YruESw (2026-12-26T17:10:33.191Z), main session 92fef5a7-4387-4dc8-9912-3b6ca3669345

```json
{
  "level": "high",
  "findings": [
    {
      "file": "Kromka/Sources/KromkaKit/LevelOverlay.swift",
      "line": 46,
      "summary": "The empty part of the level bar is almost invisible on the glass, so the bar no longer shows how much range is left. The track is still filled with .primary.opacity(0.12), which was visible on regularMaterial but fades on glassEffect. Fix: raise the opacity of the track, or accept the look; the spec keeps the colors, so the owner decides.",
      "short_summary": "Empty part of the level bar nearly vanishes on glass",
      "failure_scenario": "Light appearance over a white window, volume at 35%: the filled part and the number are clear, but the track above them has almost the same shade as the glass. In captures of the old code the track is clearly visible.",
      "severity": "important",
      "category": "correctness",
      "outcome": "fixed"
    }
  ]
}
```
