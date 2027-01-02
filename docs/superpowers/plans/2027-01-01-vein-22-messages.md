# What you write to agents: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Waiting messages can be changed, drafts survive a lost connection, text and pictures get from one place to an agent, and nothing is ever sent twice or by itself.

**Architecture:** The queue of a chat becomes a list of items with id and version in `chat/queue.blood`, owned by the server and changed by one request `chat.queue`. Drafts get a life of their own in `app/drafts.blood`, keyed by the server's name and the thread. Quotes are made by one function that notes, checks and "Send to…" share. Windows' part of files and pictures is in `app/windows.blood`, behind a service with a stand-in for tests.

**Tech Stack:** Blood 0.0.26, packages `chat`, `hub`, `proto`, `app`, `vein`; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2027-01-01-messages-design.md`. It stands on `starting-agents` (0.23.0); `review-beside` (0.24.0) is merged into it before Task 3.

## Global Constraints

- A text goes only to the agent it was written for: the same server by its name in `hello`, and the same thread. Nothing is sent by itself after a lost connection.
- A message goes out at most once. What may have arrived is called that, everywhere, and is not offered as unsent.
- Texts of agents and files are quoted with a fence they cannot end, control characters left out, and their source named. One function makes quotes.
- Nothing that is dropped or pasted presses Enter.
- New fields in the protocol have defaults; an older window, server or `vein` goes on working, and what it cannot do is off with a reason.
- Files in Vein's data folder are replaced in one step; one that is broken or newer is not written over.
- Tests never touch the real clipboard, and no test starts a real agent.
- One table of actions, one of keys, twelve entries at most in a menu. README.md stays short. Every control has a label for a screen reader.
- Each task ends with `blood check`, `blood lint` (0 findings), the tests of the packages it touched, and a commit. No test is deleted because it fails.

## Review Focus

1. The turn ends in the moment in which a message is opened for a change.
2. The server restarts, and a new agent has the thread number of an old draft.
3. The person presses "Stop" and types on at once, with messages waiting.
4. A path with `$(...)`, quotes or `%` dropped on a shell.
5. Ctrl+V with both text and a picture on the clipboard, as from a browser or a table.

---

### Task 1: Messages that wait

**Files:** Create `chat/queue.blood`, `chat/queue_tests.blood`, `app/waiting.blood`, `app/waiting_tests.blood`, `app/draw_waiting.blood`. Modify `chat/talk.blood`, `hub/chat.blood`, `proto/types.blood`, `app/talk.blood`, `app/draw_talk.blood`, `app/actions.blood`, `docs/guide.md`, their tests

**Produces:** `struct Waiting { id: u64, version: u64, text: str, from: str }`, `enum QueueDo { Hold, Change { text: str }, LetGo, Up, Down, Next, Remove, GoOn }`, request `chat.queue { id, item, version, what }`, `ChatNews.waiting: Vec<Waiting>` and `ChatNews.paused: bool` beside the old `queued`, `Talk.hold`, `Talk.paused`.

- [ ] **Tests:** the list "Waiting" of the spec, Review Focus 1 and 3; an older window sees `queued` as before; an older server has no list, and the window says so.
- [ ] They fail; implement; all pass. Pictures: the list, one that is changed, paused. Commits `feat: messages that wait can be changed`, `feat: stopping an agent keeps the messages that wait`.

### Task 2: Drafts through a lost connection

**Files:** Create `app/drafts.blood`, `app/drafts_tests.blood`, `app/draw_drafts.blood`. Modify `proto/types.blood` (`HelloResult.server`), `hub/hub.blood`, `app/model.blood` (`lost`, `keep`), `app/peek.blood`, `app/talk.blood`, `app/main.blood`, `docs/guide.md`

**Produces:** `struct KeptDraft { server: str, thread: str, name: str, folder: str, at: u64, text: str, place: DraftPlace, unsure: bool }`, `App.keep_drafts(mut a: App)`, `App.bring_back(mut a: App, server: str)`.

- [ ] **Tests:** the list "Drafts" of the spec, Review Focus 2.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: drafts stay through a lost connection`.

### Task 3: To another agent

**Files:** Create `app/pass_on.blood`, `app/pass_on_tests.blood`, `app/quote.blood`, `app/quote_tests.blood`. Modify the notes of the review to use `quote.blood`, `app/actions.blood`, `app/menus` of a selection, `app/find.blood`, `app/draw_talk.blood`, `docs/guide.md`

**Produces:** `quoted(from: str, text: str) -> str`, `App.pass_on(mut a: App, from: str, text: str, to: str)`, `App.last_answer(a: App, id: str) -> Option<str>`.

- [ ] First merge `review-beside`.
- [ ] **Tests:** the list "To another agent" of the spec. Notes of the review look the same as before, byte for byte.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: text of one agent can go to another`.

### Task 4: Files and pictures

**Files:** Create `app/given.blood`, `app/given_tests.blood`. Modify `app/windows.blood`, `app/main.blood`, `app/shortcuts.blood`, `app/draw_talk.blood`, `chat/claude.blood`, `chat/codex.blood`, `chat/acp.blood`, `proto/types.blood`, `hub/chat.blood`, `docs/guide.md`

**Produces:** `written_path(path: str, for: Shell) -> Option<str>`, `service Given { dropped() -> Vec<Drop>, picture() -> Option<Vec<u8>> }` with a stand-in, `SendParams`-like `pictures: Vec<str>` for chats.

- [ ] First find out, in a throwaway program on the invisible desktop, whether `WM_DROPFILES` reaches the window's program without changes to Blood (a subclass by `SetWindowSubclass`, or the message queue). Write the answer into the report. If not: leave dropping out.
- [ ] **Tests:** the list "Files" of the spec, Review Focus 4 and 5.
- [ ] They fail; implement; all pass. Pictures. Commits `feat: a picture can be pasted to an agent`, `feat: files can be dropped on a pane`.

### Task 5: The whole in the real window

**Files:** `scripts/messages-smoke.ps1` through `scripts/on-own-desktop.ps1`, one line in `README.md`'s list of scripts, `docs/guide.md`, `skills/vein/SKILL.md` if it changes, versions (the next free one)

- [ ] The script has a stand-in chat work, lets two messages wait, changes one, stops, goes on, and compares what the agent got; ends the server with a draft in a field and finds it again; passes marked text on.
- [ ] The whole gate, pictures. Commit `feat: what you write to agents`.
