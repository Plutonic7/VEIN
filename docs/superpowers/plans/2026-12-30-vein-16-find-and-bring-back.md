# Find, right click, bring back: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One key finds every action and any agent, a right click opens a menu on everything, what was closed comes back, and a stopped agent can be saved for six seconds.

**Architecture:** `app/actions.blood` has the one table of actions, from which the menus, the shortcuts and the field take their names, signs and keys. `app/find.blood` matches letters and holds the field. `app/bring_back.blood` remembers arrangements, and `app/stopping.blood` holds an agent's end back in the window. Only `thread.rename` is new in the server.

**Tech Stack:** Blood 0.0.26, packages `app`, and `proto`, `hub` for Task 6; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2026-12-30-getting-around-design.md`. This plan is step 1 of its two steps. It stands on `folders-in-list`.

## Global Constraints

- Keys: Ctrl+Shift+P finds an action or an agent, Ctrl+Shift+A an agent, Ctrl+Shift+U brings back what was closed last. Ctrl+Shift+E and Ctrl+Shift+L are not used in this step.
- `Effect.Kill` comes only from `app/stopping.blood`, after a person has pressed "Stop" and 6 seconds went by, or "Stop now", or the window closes. `Effect.Remove` stays as it is.
- Nothing here loses a message or a commit message that was being written.
- A menu and a line of the field hold the id of a thread or the folder of a space, never a number of a pane, tab or space that can move.
- A program that asked for the mouse gets the right click. Shift+F10 in a terminal goes to the program.
- Programs are started as an `.exe` with separate arguments, never through `cmd.exe` or "open with Windows". A `.cmd` or `.bat` as the editor is refused.
- Every control has a label for a screen reader, and a tip if it is only a sign. A state is never told by colour alone.
- `window.json` and `settings.json` only get fields with a default. An older file is read.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of the packages it touches, and a commit. No test is deleted because it fails.

## Review Focus

1. A thread ends, goes or moves to another space while its menu, its line in the field or its "Undo" is on the screen: nothing happens to another one.
2. Bringing back a tab whose agents are now in other tabs, gone, or in another space.
3. The window closes, or the server goes, during the six seconds.
4. An agent's name or folder with `&`, `%`, quotes, spaces or a leading `-` on its way to Explorer, the editor or PowerShell.
5. Letters typed quickly after Ctrl+Shift+P: none of them reaches the terminal behind the field.

---

### Task 1: One table of actions

**Files:** Create `app/actions.blood`, `app/actions_tests.blood`. Modify `app/draw.blood` (`Entry`, `App.menu`), `app/shortcuts.blood`, `README.md`; first, as a commit of its own, `app/list.blood:83-89`, `app/folder_rows_tests.blood`, `README.md:136`

**Produces:** `struct Action { key: str, label: str, sign: str, keys: str, why: str, m: Msg }` (`why` is empty if it can be done now), `App.actions(a: App) -> Vec<Action>` for the shown pane, tab and space, and `shortcut_keys(s: Shortcut) -> str`. `App.menu` builds its entries from it.

- [ ] First commit: a subagent with the focus stays in the list when it finishes while the "done" line is closed (test first). README.md:136 says "Vein asks git once, when the window opens or an agent starts, …".
- [ ] **Tests:** each `Shortcut` has exactly one text for its keys, and `shortcut` finds it again from the event that the text describes; every row of the README's table of keys is one of these and the other way round (the test reads `README.md`; rows that are no `Shortcut` stand in a list in the test); `App.actions` has no key twice; "Split to the right" that does not fit says "Needs 54 more points of width" with the right number; the menu of a pane is the same as before, entry by entry.
- [ ] They fail; implement; all pass. Commit `feat: one table of actions`.

### Task 2: The field

**Files:** Create `app/find.blood`, `app/find_tests.blood`, `app/draw_find.blood`, `app/draw_find_tests.blood`. Modify `app/shortcuts.blood`, `app/model.blood` (`Dialog.Find`), `app/main.blood`, `README.md`

**Consumes:** Task 1. **Produces:** `match_words(typed: str, text: str) -> Option<u64>` (higher is better), `struct Find { agents: bool, typed: str, at: str, narrow: Narrow }` with `at` as the key of the chosen line, `App.found(a: App) -> Vec<Finding>`.

- [ ] **Tests** for `match_words`: words in any order, start of a word before inside before first letters, case, no match, empty, signs of more than one byte. **For the field:** every example of the spec ("cts", "cart test cod"); without letters, those that need the person and then the last five actions; Tab narrows; what cannot be done stands below and Enter on it does nothing; a thread that ends or goes while its line is chosen; the half second; 500 agents in under 5 ms; Escape gives the keyboard back to where it was; letters typed at once after the key are in the field and none in the terminal; the terminal keeps its size.
- [ ] They fail; implement; all pass. Pictures from the real window: actions, agents, nothing found, a small window at 140%. Commit `feat: find an action or an agent`.

### Task 3: Bring back

**Files:** Create `app/bring_back.blood`, `app/bring_back_tests.blood`. Modify `app/tabs.blood`, `app/model.blood`, `app/draw_tabs.blood`, `app/any_order_tests.blood`, `README.md`

**Produces:** `struct Closed { tab: Tab, at: u64, was: Option<…> }` in `Space` in memory only (not in `Saved`), `App.bring_back(mut a: App, now_ns: u64)`, `Shortcut.BringBack`, `Msg.BringBack`.

- [ ] **Tests:** a closed tab with name, sizes, focus and place in the row; a closed pane beside its old neighbour, and in a tab of its own if that is gone; the last 20, several in a row; "Move to a tab of its own" undone; an agent that is in another tab by now leaves an empty pane "fix login is in another tab" with "Go there"; a removed one leaves its place out; a window that is too small; a space of its own memory; nothing in `window.json`. The random test closes, moves and brings back too: nobody in two places, nothing replaced, no `Kill`.
- [ ] They fail; implement; all pass. Commit `feat: what was closed comes back`.

### Task 4: Six seconds to save an agent

**Files:** Create `app/stopping.blood`, `app/stopping_tests.blood`. Modify `app/model.blood` (`Msg.Stop`), `app/draw.blood`, `app/main.blood` (the clock, and closing the window), `README.md`

**Produces:** `App.stopping: Vec<Stopping>` with `struct Stopping { id: str, name: str, until_ns: u64 }`, `Msg.SaveStopped`, `Msg.StopNow`, `App.end_due(mut a: App, now_ns: u64)`.

- [ ] **Tests:** no `Kill` before 6 seconds, exactly one after; "Undo", "Stop now"; two at once are one line and one "Undo"; an agent that ends by itself leaves the line; one that is removed; the connection is lost and the same server comes back (still counted down), another server (forgotten); the window closes (`Kill` for each before it goes); its row, tab and head say "is about to be stopped"; the line has a label that a screen reader reads out.
- [ ] They fail; implement; all pass. In the real window with a program of the test's own: undone, not undone, closed in between. Commit `feat: undo for stopping an agent`.

### Task 5: Right click

**Files:** Create `app/context.blood`, `app/context_tests.blood`, `app/editor.blood`, `app/editor_tests.blood`. Modify `app/model.blood` (`Dialog.Menu` gets what it is for and where), `app/draw.blood`, `app/draw_list.blood`, `app/draw_tabs.blood`, `app/draw_tree.blood`, `app/main.blood`, `app/windows.blood`, `app/settings.blood`, `app/draw_settings.blood`, `README.md`

**Consumes:** Task 1. **Produces:** `enum About { Thread { id: str }, Tab { at: u64, of: Vec<str> }, Folder { path: str }, Space { folder: str }, Pane { id: str }, Text { id: str } }` (`of` are the tab's threads, so that a tab that has moved is found again or the menu closes), `App.menu_for(a: App, what: About) -> Vec<Entry>`, `struct Editor { name: str, program: str, args: Vec<str> }`, `Editor.command(e: Editor, file: str, line: Option<u64>, column: Option<u64>) -> Vec<str>`, `Settings.editor: str`, `Effect.Start { program: str, args: Vec<str> }`.

- [ ] **Tests:** the entries of each kind, as in the spec's table, at most twelve, those that end something last and apart; the menu stands at the pointer and stays inside the window; Shift+F10 and the menu key for what has the keyboard; the thing goes while its menu is open; a terminal with and without the mouse asked for. **For the editor:** the arguments of each known editor for a file, a folder and a line; `{file}`, `{line}`, `{column}` in "Other"; `.cmd`, `.bat` and a name without a path are refused; folders with `&`, `%`, quotes, spaces and a leading `-`; one that is gone.
- [ ] They fail; implement; all pass. Pictures of each menu. Commit `feat: a menu on a right click`.

### Task 6: Rename an agent

**Files:** Modify `proto/types.blood`, `hub/handle.blood`, `hub/hub.blood`, `app/context.blood`, `app/list.blood`, `app/draw_list.blood`, their tests, `vein/package.blood`

**Produces:** `thread.rename` with `struct RenameParams { id: str, name: str }`; `thread.changed` tells everyone.

- [ ] **Tests:** one line, 80 characters, without control characters and marks that turn the direction of text; an empty name gives the usual one; an ended thread can be renamed; an unknown id; the name in every window and in `vein ls`. In the window: the field in the row, Enter, Escape, a press elsewhere; an older server that does not know it: the entry is not offered.
- [ ] They fail; implement; all pass. Commit `feat: agents can be renamed`.

### Task 7: The whole in the real window

**Files:** Modify `README.md`, `skills/vein/SKILL.md` if a sentence is untrue, `scripts/spaces-smoke.ps1` or a new `scripts/find-smoke.ps1`, `app/package.blood` (0.17.0)

- [ ] The README says find, bring back, stopping and the menus. The script finds an agent of another space by letters, closes and brings back a tab, stops one with and without "Undo".
- [ ] `blood check`, `blood lint`, the tests of all packages, both builds, every script that needs no account, pictures. Commit `feat: find, menus and bring back`.
