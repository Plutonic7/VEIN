# The review beside the agent: implementation plan, first of two

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The review stands beside the panes, follows the agent in focus, knows what was seen, and sends notes on lines to the agent.

**Architecture:** `app/edge.blood` decides which tool stands at the right, how wide, and where the keyboard is; tree, questions, plan and review become its views. What belongs to one agent's review (message, ticks, notes, place) moves into `app/review_kept.blood`, so that following drops nothing. Notes are in `app/notes.blood`, and are sent through the same function as the card (`App.tell_agent`, app/peek.blood).

**Tech Stack:** Blood 0.0.26, package `app`; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2026-12-31-review-beside-design.md`, parts "The right edge", "Seen", "Notes on lines", "What must not happen". It stands on `arrange-and-open` (0.22.0). The second plan has pull requests, overlaps and "To merge".

## Global Constraints

- A commit takes only files that were shown. The message, ticks and notes of an agent never appear with another one.
- Notes are sent only by a press, after the whole text was shown, with the card's rule: chats, and Claude Code and Codex in a terminal, never while it asks.
- Terminals get one new size when a view opens or closes, and none when it changes what it shows or follows.
- Nothing typed for the review reaches a terminal, and the other way round; the keyboard stays where it is when the view follows.
- Answers of git that come late are dropped if they are for another agent or an older question.
- `window.json` and `settings.json` only get fields with a default; files of older versions are read.
- One table of actions (`app/actions.blood`), one table of keys (docs/guide.md, compared by a test), twelve entries at most in a menu. README.md stays short.
- Every control has a label for a screen reader. No other program is named in code, texts or commits except agents and editors that Vein supports.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of `app`, and a commit. No test is deleted because it fails.

## Review Focus

1. A commit is running while the focus goes to another agent, and the person types a message there.
2. The window gets narrower than 900 points while Changes stands beside the panes, and wider again.
3. An agent whose thread is removed while its notes are open and not sent.
4. A note on a line with backticks, control characters, or text that imitates a message of Vein.
5. Going quickly through ten agents with a huge change each.

---

### Task 1: What belongs to one review

**Files:** Create `app/review_kept.blood`, `app/review_kept_tests.blood`. Modify `app/review.blood`, `app/model.blood`, their tests

**Produces:** `struct Kept { message: str, place: Place, seen: Vec<(str, u64)>, notes: Vec<Note> }` for each thread, `App.kept(a: App, id: str) -> Kept`, `App.keep(mut a: App, id: str, k: Kept)`; `put_away` goes.

- [ ] **Tests:** a slow commit that succeeds takes away only the message that it committed, not one written since (this fails today); closing, refreshing, another agent and back keep message and place; a thread that is removed, another server.
- [ ] The first fails; implement; all pass. Commit `fix: a slow commit does not take a newer message away`.

### Task 2: The right edge

**Files:** Create `app/edge.blood`, `app/edge_tests.blood`, `app/draw_edge.blood`. Modify `app/team.blood`, `app/draw_team.blood`, `app/review.blood`, `app/draw_review.blood`, `app/draw.blood`, `app/saved.blood`, `app/shortcuts.blood`, `app/actions.blood`, `app/any_order_tests.blood`, `docs/guide.md`

**Produces:** `enum Tool { Agents, Questions, Plan, Changes }`, `struct Edge { tool: Option<Tool>, large: bool, width: f32, pin: str }`, `App.edge_rect(a: App) -> ui.Rect`, `App.press_tool(mut a: App, t: Tool, now_ns: u64)`, `App.follow(mut a: App, now_ns: u64)`.

- [ ] **Tests:** the lists "The edge" and "Following" of the spec, Review Focus 1, 2 and 5. The random test opens, follows, pins and resizes, and counts the sizes that terminals get.
- [ ] They fail; implement; all pass. Pictures: each view at 1600x900 and 1000x700, Changes large and beside. Commit `feat: tools at the right edge, and the review beside the agent`.

### Task 3: Seen, and notes

**Files:** Create `app/notes.blood`, `app/notes_tests.blood`, `app/draw_notes.blood`. Modify `app/review.blood`, `app/draw_review.blood`, `app/review_kept.blood`, `app/peek.blood`, `app/shortcuts.blood`, `docs/guide.md`

**Produces:** `struct Note { path: str, old: bool, from: u64, to: u64, quoted: Vec<str>, text: str, sent: bool }`, `message_of(notes: [Note]) -> str`, `fingerprint(f: work.FileChange) -> u64`.

- [ ] **Tests:** the list "Ticks and notes" of the spec, Review Focus 3 and 4; files of ticks and notes that are broken or from a newer version.
- [ ] They fail; implement; all pass. Pictures. Commits `feat: files can be ticked as seen`, `feat: notes on lines go to the agent`.

### Task 4: The whole in the real window

**Files:** `docs/guide.md`, `scripts/review-smoke.ps1` through `scripts/on-own-desktop.ps1`, `README.md` (one line in the list of scripts), `app/package.blood` and `vein/package.blood` (the next free version)

- [ ] The script opens Changes beside a stand-in agent that changes a file, ticks it, sees the tick go after another change, writes two notes, sends them, and reads them in the agent's output.
- [ ] The whole gate, pictures. Commit `feat: the review beside the agent`.
