Source: ReportFindings call toolu_01RWMNY1mKcJmkC2mMwpYWYs (2026-12-26T16:55:13.576Z), main session 164d0dc3-378c-4f94-8305-b5f21cbaa0c2

```json
{
  "level": "high",
  "findings": [
    {
      "file": "ClipShelf/Sources/ClipShelfKit/AppController.swift",
      "line": 154,
      "short_summary": "Quick close and reopen leaves a shadow of the wrong size",
      "summary": "The panel can keep a shadow that is smaller than the panel. show() turns the shadow on after a fixed 0.3 s, and a timer left from an earlier opening passes the isOpen test in the middle of a new opening animation; the later timer sets the same value, so the shadow is not recomputed. Fix: call invalidateShadow() when the panel has its final size.",
      "failure_scenario": "Open with ⌃⌘V, press esc after 0.1 s, open again at once: the first timer adds the shadow while the panel is still at 90% scale and it stays that way until the panel closes.",
      "severity": "important",
      "category": "correctness",
      "outcome": "fixed"
    },
    {
      "file": "ClipShelf/Sources/ClipShelfKit/Preview.swift",
      "line": 87,
      "short_summary": "Files on a dead network volume can block all previews",
      "summary": "Previews and text recognition can stop working while a network volume does not answer. loadFiles runs the blocking stat() call in Task.detached, which uses the small shared Swift thread pool (one thread per core), and every file entry passed over starts one without a delay. Fix: run the stat calls on a Dispatch queue instead of the Swift pool.",
      "failure_scenario": "The history has a dozen files from an unreachable NFS or SMB share. Moving over them parks one pool thread each; once all are parked, no picture, thumbnail or recognition task runs until the mount times out.",
      "severity": "important",
      "category": "correctness",
      "outcome": "fixed"
    },
    {
      "file": "ClipShelf/Sources/ClipShelfKit/HistoryView.swift",
      "line": 29,
      "short_summary": "Moving through search results repeats the whole search",
      "summary": "With a query typed and long documents in the history, every change of the selection now freezes the panel for longer than before. `selected` filters the whole history again, and both showPreview() and the view body call it in addition to the existing `visible` calls. Fix: look the selected entry up by its id in store.items, without filtering.",
      "failure_scenario": "The self-check measures 269 ms for one search over 50 long documents. With such a history and a query, one press of the down arrow runs four searches instead of two, about one second on the main thread; hovering runs three instead of one.",
      "severity": "important",
      "category": "efficiency",
      "outcome": "fixed"
    }
  ]
}
```
