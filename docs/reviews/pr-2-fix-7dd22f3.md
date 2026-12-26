Source: ReportFindings call toolu_01DqhyZd5aSA4Fq6JZHMMvCJ (2026-12-26T16:55:43.638Z), main session 164d0dc3-378c-4f94-8305-b5f21cbaa0c2

```json
{
  "level": "high",
  "findings": [
    {
      "file": "ClipShelf/Sources/ClipShelfKit/HistoryView.swift",
      "line": 30,
      "short_summary": "↩ can paste an entry that the search no longer shows",
      "summary": "While a query is typed, ↩ can paste an entry that is not in the list. `selected` now looks in the whole history and trusts the selection to be visible, but copying the same file again clears its recognized text, so the entry can stop matching; repairSelection() uses `selected` too and no longer notices. Fix: let repairSelection() test the selection against `visible`.",
      "failure_scenario": "Type a word that occurs only inside contract.pdf, then copy contract.pdf again while the panel is open. The list says 'Nothing found.' until the text is read again, but ↩ pastes the hidden file and ⌘⌫ does nothing.",
      "severity": "important",
      "category": "correctness"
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
        "file": "ClipShelf/Sources/ClipShelfKit/HistoryView.swift",
        "line": 30,
        "short_summary": "↩ can paste an entry that the search no longer shows",
        "summary": "While a query is typed, ↩ can paste an entry that is not in the list. `selected` now looks in the whole history and trusts the selection to be visible, but copying the same file again clears its recognized text, so the entry can stop matching; repairSelection() uses `selected` too and no longer notices. Fix: let repairSelection() test the selection against `visible`.",
        "failure_scenario": "Type a word that occurs only inside contract.pdf, then copy contract.pdf again while the panel is open. The list says 'Nothing found.' until the text is read again, but ↩ pastes the hidden file and ⌘⌫ does nothing.",
        "severity": "important",
        "category": "correctness"
      }
    ]
  }
}
```
