# What agents do: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task.

**Goal:** Vein knows from the agents themselves what they do, tells failed, busy in the background and asking apart from done, and prints it all as events.

**Architecture:** `hub/reports.blood` keeps the records of OSC 7501 for each terminal; `hub/detect.blood` asks them before the screen. A thread gets a `detail` and a `why` beside its status. `vein events` turns what windows already hear into lines of JSON. The window comes last, on top of the tabs.

**Spec:** docs/superpowers/specs/2026-12-30-agent-states-design.md

## Global Constraints

- `proto.Status` keeps its four values. New fields of `proto` have defaults, so that an older window, `vein` or server can still be spoken to.
- An agent whose turn is over is `Idle`, also while something of it runs in the background. `vein ask`, `vein wait`, messages and plans behave as before.
- Text from a program is only shown: one line, at most 200 characters, no control characters, no marks that turn the direction of text. Nothing is ever done because of it, and none of it is sent back.
- The server contacts no other host. `vein hook` prints nothing and never fails.
- Tasks 1 to 3 do not touch `app/`.
- Blood: names, also `priv` ones, consts and those in tests, are unique in the whole package. Line endings and comment style as in the files around.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of the packages it touches (all pass), and one commit or more. No test is deleted because it fails.

## Review Focus

1. A development server runs in the background of Claude Code: `vein ask` still returns when the turn is over.
2. An agent is ended while it reports `working`, or a shell comes back after the agent in it: no old state stays.
3. A program writes a report cut in two reads, with broken base64, a line break or a text of 3000 bytes: nothing of it is shown, and the state stays.
4. An answer ends with "Anything else?", with a link that has a `?`, with code, or with a question followed by a list: only the last sentence counts.
5. `vein events | head -1`, a server that stops, and an agent that is removed while it is followed.

---

### Task 1: Programs say their state

**Files:** Create `hub/reports.blood`, `hub/reports_tests.blood`. Modify `hub/thread.blood`, `hub/detect.blood`, `hub/hub.blood`, tests

**Produces:** `struct Reports`, `Reports.new()`, `Reports.take(mut r, state: vt.ProgramState, fields: [vt.KittyKv], now_ns: u64)`, `Reports.at_prompt(mut r)`, `Reports.over(mut r)`, `Reports.root(r) -> Option<Reported>`; `struct Reported { state: vt.ProgramState, why: str }`; `Thread.reports: Reports`

- [ ] **Tests** for the records: replaced as a whole; `clear` with and without an id, and everything below it; a prompt and the end of the program remove `working` and `blocked` and keep `done` and `error`; `ESC c` removes all; the 65th removes the one changed longest ago; a bad id, an unknown state, bad base64 and a control character change nothing.
- [ ] **Tests** for the status, through a `Thread` or the function that `refresh` calls: with a root record the title and phrases are not asked; a question that can be read for certain is Blocked in any case; without one, all as before; just after a message it is not idle yet; bytes of a report split between two reads.
- [ ] They fail; implement; all pass. Commit `feat: agents say their own state`.

### Task 2: Failed, busy in the background, asking

**Files:** Create `hub/asking.blood`, `hub/asking_tests.blood`. Modify `proto/types.blood`, `hub/thread.blood`, `hub/hub.blood`, `hub/about.blood`, `hub/handle.blood`, `hub/chat.blood`, `vein/hook.blood`, tests

**Consumes:** Task 1.

**Produces:** `proto.Detail { Plain, Failed, Background, Asks }`; `ThreadInfo.detail: Detail = .Plain`, `ThreadInfo.why: str = ""`; `Report.commands: u64 = 0`; request `thread.dismiss` with `proto.IdParams`; `fn last_question(text: str) -> Option<str>`

- [ ] **Tests** for `last_question`: "Done. Shall I change the tests as well?" gives the second sentence; "Is it `a?`" with its `?` in code, a link with `?x=1`, "Why? Because." and an empty text give none; `**Shall I?**`, `(Shall I?)` and trailing blank lines give the question; a question before a list of choices gives none; more than 200 characters are cut with "…".
- [ ] **Tests** for the table in the spec: each row, the order Failed, Asks, Background, and what takes a detail away: a message, a prompt, work, `thread.dismiss`. `thread.dismiss` of an unknown thread is `ERR_NO_THREAD`.
- [ ] **Tests** that a wait for `Idle` ends while a background command runs and the program reports `working`, and that the hook counts commands and subagents apart.
- [ ] They fail; implement; all pass. Commit `feat: failed, busy in the background and asking are told apart`.

### Task 3: `vein events`

**Files:** Create `vein/events.blood`, `vein/events_tests.blood`. Modify `vein/args.blood`, `vein/main.blood`, `vein/help.blood`, `vein/report.blood` (the words of `vein ls`), `skills/vein/SKILL.md`, `README.md`, tests

**Consumes:** Task 2, `thread.watch`, `agents.watch`.

- [ ] **Tests** for the lines: each kind in the table of the spec with exactly its fields; the first lines say the state of every agent; `--agent` takes in what belongs to the thread; `--kind` narrows; an unknown kind is refused with the list of kinds; a change that has no word in the table prints nothing.
- [ ] **Tests** with a server of its own: a thread that starts, works and ends gives its lines in order; the server stops, and the command ends with 1; a reader that goes away ends it without a message.
- [ ] They fail; implement; all pass. Commit `feat: vein events`.

### Task 4: The window

After `tabs-on-top` and `folders-in-list` are merged into this branch.

**Files:** Modify `app/look.blood`, `app/signs.blood`, `app/list.blood`, `app/draw_list.blood`, `app/draw_tabs.blood`, `app/draw_tree.blood`, `app/draw.blood`, `app/model.blood`, `fonts/`, tests

- [ ] **Tests**: the three signs with their words in tip and label, in the list, the tabs and the tree; the order of what matters most in a tab; `why` of one that asks or failed; "Put away" calls `thread.dismiss` and is only there when it does something; an older server without `detail` is shown as before.
- [ ] They fail; implement; all pass; pictures of all signs. Commit `feat: the window shows failed, busy and asking`.

### Task 5: Real programs, README, version

- [ ] A build of its own with its own data folder, and in it one real Claude Code with a short task, one background command and one question at the end: `vein events` and the pictures show Working, Background, Asks and Idle. Codex: as before.
- [ ] README and `skills/vein/SKILL.md` say it; the version goes up by one minor. All gates, both builds, the smoke scripts. Commit `feat: agent states (version)`.
