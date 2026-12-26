# MacApps

Read `../../MultiAgent/AGENTS.md` first — core Workplace rules.

**Git:** yes
**Agents:** Claude only
**Created:** 2026-12-26 by Claude-Proposer

Small personal macOS menu bar apps in Swift, made by the owner for their own Mac: ClipShelf (clipboard history) and Kromka (trackpad edge gestures). `README.md` describes the apps, the folder layout and the build commands.

## Reading Order

1. `AGENTS.md`
2. `docs/project-state.md`
3. The rest just-in-time: `README.md`, the README of the app you work on, `docs/implementation-workflow.md` (see "Implementation workflow"), specs, ADRs, discussions, code.

Do not load the whole project history unless it is needed.

## Project Rules

### Agent scope
Owner-stated (source: chat, 2026-12-26, answer to "which Agents mode?"): "Claude only (Recommended)". The owner validates finished work.

### Git
Owner-stated (source: chat, 2026-12-26, answer to "do we turn Git on?"): "Git + публичный GitHub" (Git plus a public GitHub repository). Repository: `kvalenty/mac-apps`. License: MIT, chosen by the owner in chat on 2026-12-26. Commits use the GitHub noreply address, not a personal one.

The repository is public, so everything committed can be read by anyone, `docs/` included. Do not commit credentials, account identifiers, home folder paths, real clipboard contents, unnecessary personal data or details of the owner's other projects.

### Where things live
General source-of-truth rules are in the hub `AGENTS.md`, section 3. Project specifics:

- Product, architecture, security and privacy decisions go to `docs/decisions/`.
- Specs (`docs/specs/`), the self-checks and the code record approved behavior. Each app's `README.md` tells its user how it behaves.
- `docs/backlog.md` holds open work, priorities and deferred findings. Read it when proposing the next work item and when writing a spec.
- Handoffs, with the owner's validation result, go to `docs/handoffs/pr-<number>.md`, or `docs/handoffs/<date>-<topic>.md` without a pull request. Raw review output goes to `docs/reviews/`.
- On conflict: newer explicitly approved ADR → current spec → `project-state.md` → other documents.

### Interface language
Owner-stated (source: chat, 2026-12-26): "Все приложения будут на английском" (all apps will be in English). Windows, menus, messages and permission texts are English only.

### Work stages

```text
Question → Research / Discussion → Proposal → Decision → Spec → Implementation → Verification
```

Small reversible changes may skip stages. Stop for an owner decision when a choice materially changes product scope, architecture, cost, security or privacy. A new third-party dependency, network access, macOS permission or private API is such a choice.

### Engineering rules
- Start with the minimal working system.
- Do not add a component, agent or service without a requirement, constraint, failure mode or explicit trade-off.
- Do not implement anything that is not `DECIDED` when an open question materially changes behavior or architecture.
- Before implementation, state the objective, scope, non-goals, acceptance criteria, constraints, edge cases and verification.
- Before handing work to the owner for validation: (1) trace every changed rule or behavior to an item of the owner's decision; (2) search the active documents for superseded wording and update it.
- Verify work deterministically with the checks in `docs/implementation-workflow.md`, item 2.

### Implementation workflow
The full rules are in `docs/implementation-workflow.md` and are as binding as this file. Read that file completely before any of these:

- writing or changing a spec;
- changing code, self-checks, build scripts, configuration or `.claude/settings.json`;
- any step of a pull request: opening, quality review, Handoff, merge card, merge record;
- proposing a change to the workflow itself.

Other sessions do not need it. The next two sections apply to every session.

### Package approval
Owner-stated (source: chat, 2026-12-26, answer to "do we use package approval?"): "Да, включить (Recommended)" (yes, turn it on).

This project adopts the hub's "Exception — pull-request package" (hub `AGENTS.md`, section 0): the owner sees the branch, the scope as spec items or folders, the first commit message and the pull-request title once, and one "yes" covers the steps that the exception lists. The package also names the implementer model. The permission prompts of `.claude/settings.json` stay as they are.

### Questions to the owner
An agent asks only when the answer changes what it does next. It decides without asking when the choice can be undone by a later commit, does not change product behavior, architecture, cost, security or privacy, and has a conventional default; the report and the merge card name such choices. This does not replace an approval that hub section 0 or these rules require. A product or architecture question is asked separately from procedural ones, after a short plain-language explanation.

### Discussion Definition of Done
These must be clear: problem and user, scope and non-goals, constraints, assumptions and evidence, alternatives and trade-offs, decision status, open questions, validation, whether an ADR or spec is needed, where the result is recorded and the next action. If there is no decision, say so explicitly.
