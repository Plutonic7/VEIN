# Who needs you: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The question that has waited longest is always in sight with where it comes from, all agents stand in one list by whose turn it is, and one can look at an agent and answer it without opening it.

**Architecture:** `app/place.blood` makes the line that says where an agent is and for how long, for every place that shows it. `app/next.blood` chooses and holds the one agent at the foot of the list, `app/turns.blood` groups all agents for the second arrangement of the tree's panel, and `app/peek.blood` holds the card and what was written there. Answers and texts use the messages that exist (`TreeMsg.Reply`, `thread.send`, `thread.read`).

**Tech Stack:** Blood 0.0.26, packages `app`, and `hub` for the mends of Task 1; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2026-12-31-who-needs-you-design.md`. It stands on `getting-around`.

## Global Constraints

- An answer or a text names the thread's id and, for an answer, the question's id. It is never sent to what now stands in the same place.
- A question takes no click and no key in the first half second (`TOO_SOON_NS`), wherever it is shown. A key held down from before does nothing.
- Text goes only to agents (never to a plain program), only through `thread.send`, and never while the agent asks. A refused text stays in the field.
- Peeking never attaches, resizes, focuses or marks as seen.
- One order of urgency: `State.weight` and `App.urgency`. No second one.
- Nothing is drawn anew while nothing changes. Motion only if `shows_motion()`, the window is in front, and an agent works.
- Every control has a label for a screen reader, and a tip if it is only a sign. A state is never told by colour alone.
- `window.json` only gets fields with a default. An older file is read. An older server leaves out what it does not know, and the window says less.
- Vein's design: `app/look.blood`, amber only for what concerns a person. No other program is named in code, texts or commits.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of the packages it touches, and a commit. No test is deleted because it fails.

## Review Focus

1. The first question goes and the next takes its place under the pointer or under Enter: it is not answered.
2. The agent on the card starts to ask between the last letter and Enter: the text stays in the field, nothing is sent.
3. The agent of a card, of "Next" or of a row ends, goes, or the connection is lost and another server answers with the same id.
4. A hundred agents of which many change state each second: rows stay readable, and the window stays quick.
5. Text on the card with quotes, several lines, control characters or a leading `/` or `!`.

---

### Task 1: Where, how long, and the head of a pane

**Files:** Create `app/place.blood`, `app/place_tests.blood`. Modify `app/draw_asks.blood`, `app/draw.blood` (`draw_pane_head`), `app/state.blood`, `app/main.blood` (when to draw anew), their tests, `README.md`; first, as a commit of its own, `hub/reports.blood`, `hub/thread.blood` and their tests

**Produces:** `App.place_of(a: App, id: str) -> Place` with `struct Place { project: str, branch: str, id: str, path: str, waits_ns: Option<u64> }`, `Place.line(p: Place, fits: |str| -> bool) -> str` (longest text that fits), `App.head_word(a: App, id: str) -> Vec<str>` (from long to short).

- [ ] First commit, tests first: output within 2 seconds after a changed size does not count as a sign that the program is still there; `full` goes when the alternate screen is left; `drop_root` clears `away`. Commit `fix: an old report never stands for the next program`.
- [ ] **Tests** for the line: the cases of the spec under 27, cut in the order project, branch, never the time. **For the head:** every state at 900, 420, 300 and 220 points; "done" becomes "idle" when looked at; the minutes; the line's colour for each state and none for a program; a count of drawn pictures: none while nobody works, at most 10 a second otherwise, none with motion off or the window behind.
- [ ] They fail; implement; all pass. In the real window: four panes in different states, the measured load of the process while they work. Commit `feat: where a question comes from, and states in words`.

### Task 2: Next

**Files:** Create `app/next.blood`, `app/next_tests.blood`, `app/draw_next.blood`, `app/draw_next_tests.blood`. Modify `app/asks.blood` (the half second for each place that shows a question), `app/draw.blood` (`draw_side`), `app/draw_list.blood`, `app/any_order_tests.blood`, `README.md`

**Consumes:** `App.place_of`. **Produces:** `App.next: Option<str>` (a thread's or guest's id), `App.step_next(mut a: App, now_ns: u64)`, `NEXT_H: f32 = 132.0`.

- [ ] **Tests:** blocked before asking, the longest first, put away left out; the shown one stays while it waits although an older one appears; after an answer the next one, whose buttons take nothing for half a second, by click, Enter and Space; a question too long for it; a guest; one that ends; nobody: the list has its whole height back; 420 points of height; the list scrolls to its last row above it; the reader hears each question once. At random: no answer goes to another question.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: who waits longest is always in sight`.

### Task 3: By turn

**Files:** Create `app/turns.blood`, `app/turns_tests.blood`, `app/draw_turns.blood`, `app/draw_turns_tests.blood`. Modify `app/tree.blood`, `app/draw_tree.blood` (the switch), `app/sidebar.blood`, `app/saved.blood`, `README.md`

**Consumes:** `App.place_of`, `App.urgency`. **Produces:** `enum Turn { You, Finished, Working, Idle }`, `App.turns(a: App) -> Vec<(Turn, Vec<str>)>`, `TreeView.by_turn: bool`, `TreeView.here: bool`.

- [ ] **Tests:** each state, put away and unseen in its group and order; both chips; ended ones behind their line; guests, no subagents; a row that waits up to 5 seconds before it moves while the pointer or the keyboard is there, and its sign that does not wait; the arrow keys, Enter, Space, the menu; `window.json` with and without the new fields; 100 agents in under 5 ms.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: all agents by whose turn it is`.

### Task 4: Peek

**Files:** Create `app/peek.blood`, `app/peek_tests.blood`, `app/draw_peek.blood`, `app/draw_peek_tests.blood`. Modify `app/model.blood`, `app/main.blood` (keys, requests), `app/context.blood`, `app/actions.blood`, `app/find.blood`, `app/any_order_tests.blood`, `README.md`

**Consumes:** Tasks 1 to 3. **Produces:** `struct Peek { id: str, lines: Vec<str>, asked_ns: u64, sending: bool, said: str }`, `App.peek: Option<Peek>`, `App.unsent: Map<str, str>`, `Msg.Peek(PeekMsg)`.

- [ ] **Tests:** opened by Space from each of the three places, by the menu and by the field for finding; each kind of agent with and without a field and the reason; the texts of Review Focus 5 arrive as `vein send` gives them; a question that comes up before Enter, and one of which only the server knows (refused: the text stays, the reason is said); sending twice by a held Enter; unsent text is there again; another agent's text is not; an agent that goes; another server; up and down; Escape gives the keyboard back to the row; nothing attached, resized or seen by looking; at most one request a second, none while the card is closed. At random: no text reaches an agent other than that of the card, and none one that asks.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: look at an agent and answer without opening it`.

### Task 5: The whole in the real window

**Files:** Modify `README.md`, a new `scripts/needs-smoke.ps1` through `scripts/on-own-desktop.ps1`, `app/package.blood` and `vein/package.blood` (0.19.0)

- [ ] The script lets two programs of its own ask, answers the first from "Next", sees the second take its place, looks at one with Space and sends it a line, and switches the tree to "By turn".
- [ ] `blood check`, `blood lint`, the tests of all packages, both builds, all scripts, pictures. Commit `feat: who needs you (0.19.0)`.
