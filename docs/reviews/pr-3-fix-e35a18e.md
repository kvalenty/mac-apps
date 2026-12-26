Source: ReportFindings call toolu_0173ok8eyGQKtvuwFgMXf3SL (2026-12-26T17:11:01.262Z), main session 92fef5a7-4387-4dc8-9912-3b6ca3669345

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
        "file": "Kromka/Sources/KromkaChecks/main.swift",
        "line": 156,
        "summary": "The overlay picture from the self-checks is unreadable when the Mac is in the dark appearance: black text on a dark background. cacheDisplay does not draw the glass or its text colors, and the picture uses windowBackgroundColor behind it. Fix: use a plain light background for this picture, as the ClipShelf checks do.",
        "short_summary": "levels.png has black text on dark in the dark appearance",
        "failure_scenario": "Run ./Kromka/build.sh check <folder> on a Mac in the dark appearance: in levels.png the number and \"Previous track\" are almost invisible and the colored fills are white.",
        "severity": "pre_existing",
        "category": "correctness"
      }
    ]
  }
}
```
