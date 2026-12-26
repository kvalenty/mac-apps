# Implementation workflow

The rules for specs, implementation, review, validation and merge. They are part of the project rules in `AGENTS.md`, section "Implementation workflow", which says when to read this file. "Workflow item N" means an item below.

Owner-stated (source: chat, 2026-12-26): the owner asked to set this project up with their usual process, adapted to this project, with the owner validating instead of critic and validator sessions.

The order for one pull request:

```text
Spec → Implementation → /code-review → Handoff → Owner validation → Merge card → Owner's merge → Merge record
```

Parts that need a pull request apply once `AGENTS.md` says `**Git:** yes` and the GitHub repository exists.

## 1. Sessions and context

- One fresh Claude-Proposer session implements one pull request from a `DECIDED` spec. It makes no product or architecture choice: on an open question that materially changes behavior it stops and asks the owner.
- Specs are written through a discussion (`docs/discussions/`) and decided by the owner. A spec that involves a new dependency, a private API, a macOS permission, a storage format, a concurrency or timing setting, or an error-handling policy has an "Implementation choices" section: what each choice does in plain language, the alternative, why this one, and when it stops working. A smaller choice that the spec did not set is listed in the Handoff in the same form.
- A session has a soft limit of about 300,000 context tokens. It runs `python3 ~/Workplace/MultiAgent/session-log.py usage` before each review pass and before each round of corrections. Over the limit with work remaining, it stops at the next point where the state is committed or recorded, writes what the next session needs in the Handoff, and asks the owner to continue in a fresh session, or starts it under an approved package. Before that it checks that no session for the same pull request is already open.
- Documents are read when a step needs them, not all at the start.

## 2. Checks

| Changed paths | Command |
|---|---|
| `ClipShelf/**` | `./ClipShelf/build.sh check` |
| `Kromka/**` | `./Kromka/build.sh check` |
| `scripts/**` | both |
| documentation only | none |

- The command compiles the app, which is also the type check, and runs its self-checks from `Sources/<App>Checks`. It replaces the app's own `build/` output and installs nothing.
- **Sandbox.** In Claude Code's Bash sandbox, `./ClipShelf/build.sh check` fails because the pasteboard and the system temporary folder are closed to it ("text is captured", "Operation not permitted"), and `./Kromka/build.sh check` passes but skips the hardware levels ("not available"). Such a run is not evidence. The runs recorded in the Handoff are made outside the sandbox, with the normal approval, or by the owner in a terminal.
- Kromka's check needs a Mac with a trackpad.
- **What does not exist:** a linter, a format check, a separate unit test runner and CI. Do not report them as passed. Candidates are in `docs/backlog.md`. When CI is added, a green run for the head SHA becomes a condition of the merge card.
- "Done" is claimed only with green checks for every affected app and the spec's negative runs, with the output recorded in the Handoff. A negative run breaks the behavior on purpose, shows that the self-check fails, and is then undone.
- New behavior that can be tested without a person gets a self-check. What needs a hand or an eye goes to the owner's list (item 5).

## 3. Size of a pull request

- **Documentation-only:** every changed path starts with `docs/` or ends with `.md`, and none is under a `.claude/` folder. No checks and no `/code-review` pass. The Handoff maps each decision item to the changed file.
- **Small:** every changed path is under `Sources/<App>Checks/` or is documentation as above, at least one is not documentation, and no existing check is removed, skipped or loosened. An owner's message with the scope, quoted in the Handoff, replaces the spec. There is one review pass and no fix pass, a negative run only for the changed check, and a Handoff of about 40 lines that names the class.
- **Everything else** follows all items below. When the class is unclear, it is this one.

Every class needs the owner's validation, a merge card and the owner's merge.

## 4. Quality review

- **Acceptance trace:** before the first pass, the Handoff has a table that maps each spec item or acceptance criterion to the self-check, the negative run, the owner's hand check or the reason it is not covered.
- **First pass:** after the checks pass on a commit, run `/code-review high --max-findings all` on the pull-request diff. Add `/security-review` when the diff touches clipboard capture or the history files, macOS permissions, event taps, keys or Apple Events sent to other apps, private frameworks, or signing and installation in `scripts/build-app.sh`. `/simplify` is optional and runs before the review.
- **Fix pass:** if code other than self-checks changed after the first pass, run `/code-review high --max-findings all` once on the diff from the reviewed commit to the final commit. There is no third pass; anything changed later is named in the Handoff and in the merge card. A pull request that changes only declarative configuration (such as `Info.plist` or `.claude/settings.json`) and documentation has the first pass only.
- **Review files:** save the raw output of each pass to `docs/reviews/pr-<number>-<pass>-<short sha>.md`, where `<pass>` is `first`, `fix` or `security`, with `python3 ~/Workplace/MultiAgent/session-log.py review --out <file>` and `--call <N>` or `--agent <id>`; `--list` shows the candidates. Do not retype it. Check it for private data before it is committed.
- **Findings table** in the Handoff, one row per finding: `id`, `pass`, `category`, `outcome` (`fixed`, `rejected`, `deferred`), `evidence` (proving check, reason or destination). A finding shown to be false is `rejected` with `confirmed false`.
- **Categories.** A finding that fits several takes the first in this order:
  1. `security` — access, secrets or private content can be exposed;
  2. `data-loss` — data can be lost or corrupted;
  3. `spec` — a spec item, acceptance criterion or project rule is not met;
  4. `correctness` — behavior is wrong for an input or state the code can receive;
  5. `other` — everything else.
- The first four are deferred only with the owner's approval, quoted in the Handoff. An `other` finding is by default `deferred` or `rejected` with a reason, and is fixed in the same pull request only when the fix is trivial and touches code already in the diff. Every deferred finding that is still open work gets one line in `docs/backlog.md`.
- After the last fix, repeat the checks and the affected negative runs and record them at the final SHA.

## 5. Handoff and owner validation

The Handoff is in `docs/handoffs/pr-<number>.md`: scope, choices made without asking, acceptance trace, check output with the SHA, quality review (command, SHA, review file and token use per pass, then the findings table), what was not verified, and the owner's hand checks.

- The owner validates; no critic or validator session is started. The agent sends a short list in chat in Russian: what to try, and what should happen. An item the self-checks already prove is not on the list.
- Trying the app usually means `./<App>/build.sh install`. It stops the running app, replaces the copy in `/Applications` and resets its Accessibility permission, so it is run by the owner or after their "yes" for that run.
- The owner's answer is quoted in the Handoff under `Validation: owner`, with the date and the SHA. A failed item is fixed and checked again. A gap in a spec item blocks the merge card unless the owner accepts it in a quoted answer.
- The agent never calls its own check an independent review.

## 6. Merge

- After the owner's validation the agent sends a merge card in chat: 5–10 lines in Russian with what changed, the main risk, what was not verified, what was deferred, which choices were made without asking, and how to undo it. For a documentation-only pull request the card itself asks for the validation.
- The card ends with `gh pr merge <number> --merge --match-head-commit <SHA>`. The owner merges only that SHA; agents do not merge. A later push needs new checks and a new card.
- **Merge record:** the Handoff, the review files and new backlog lines stay uncommitted until the merge, then reach `main` in one documentation-only commit. It states whether the merged SHA equals the validated SHA and whether the card came before the merge. The same commit updates `docs/project-state.md`. A pull request that closes a backlog line removes that line itself.
- Code reaches `main` only through a pull request. A documentation-only change may go directly to `main` with the approval required by hub section 0.

## 7. Models

- Small mechanical pull requests are implemented on Sonnet: self-checks, configuration, clean-up. Features, discussions, specs and every quality review stay on Opus. When it is unclear whether a pull request is mechanical, it goes to Opus.
- The owner starts a Sonnet session like this, so that the review subagents still run on Opus:

  ```bash
  CLAUDE_CODE_SUBAGENT_MODEL=opus CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 claude --model sonnet
  ```

- A review pass that did not run on Opus is repeated.

## 8. Rules by folder

An app gets its own `<App>/AGENTS.md`, with a one-line `CLAUDE.md` (`@AGENTS.md`) next to it, when it has rules that a self-check or the compiler cannot enforce. The file stays short (about 40 lines): only those rules and how to run that app's checks. None exists yet. Read it, once it exists, before editing in that folder.

No subagents per layer or activity are created.

## 9. Permission rules

`.claude/settings.json` allows without a prompt only the build and the self-checks of the two apps. Its `ask` list forces a prompt for git commands that write, fetch or rewrite history, `git -C` and `git -c`, every `gh` command, package managers, and `build.sh install`. An `ask` rule outranks an allow rule. The lists are a convenience and not a security boundary: a rule matches the command as written, and an allowed script runs whatever the script says. Hub Core Rule 0 keeps priority.

The Handoff and the pull-request description name every change to `scripts/build-app.sh`, a `build.sh` and `.claude/settings.json`.

## 10. If the scope changes to shared

Only the owner changes the scope (hub `AGENTS.md`, section 2). Critic and validator sessions then start only by the "Launch recipe" in the hub's `templates/critic-brief.md`, with its flags and budget, and a fresh validator replaces the owner in item 5. This file is updated in the same change.
