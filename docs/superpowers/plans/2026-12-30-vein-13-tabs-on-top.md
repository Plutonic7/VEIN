# Tabs on Top Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The tabs of the chosen space are in the top row of the window, and the list on the left shows its agents by folder.

**Architecture:** The branch `tabs` already keeps, switches, names and saves tabs; it is merged into `tabs-on-top`. Its way "I make them" becomes the only one, a new file draws the row, and panes begin below it. Then the list gets a level for the checkout that an agent works in, from what git is asked already.

**Tech Stack:** Blood 0.0.26, package `app`.

**Spec:** `docs/superpowers/specs/2026-12-30-tabs-on-top-design.md`. The mockup is `docs/design/spaces/tabs-on-top.html`; where they differ, the spec counts.

**Branches:** Tasks 1 to 5 on `tabs-on-top` (first pull request). Tasks 6 to 8 on `folders-in-list`, in a worktree of its own (second pull request, on top of the first). Task 6 needs nothing from Task 1 and can run beside it. Task 7 needs 1 and 6, and can run beside 2 to 4.

## Global Constraints

- Nothing here ends an agent or loses a message that was being written: no `Effect.Kill` or `Effect.Remove` comes from a tab, pane, space or folder action.
- A thread is in exactly one space, below exactly one folder, and in at most one tab, which is in its space.
- A state is never told by colour alone. Every control has a label for a screen reader (`describe_label`), and a tip if it is only a sign.
- Asking git never holds up the window: only through `Effect.Where`.
- `window.json` only gets fields that have a default. A file from 0.14 is read. `vein/`, `hub/`, `proto/` and `work/` are not touched.
- There is one way for tabs and no setting for it. A `settings.json` with `by_hand` is read as if it had not.
- Words: "main folder", "New tab", "Nothing is open in shop", "Close tab · agents keep running". A tab is 96 to 230 points wide; at least 40 points of the row stay free to move the window by.
- Blood: names, also `priv` ones, consts and those in tests, are unique in the whole package. Line endings and comment style as in the files around.
- Each task ends with `blood check`, `blood lint` (0 findings) and `blood test app` (all pass), and one commit or more. No test is deleted because it fails: one that says the old way is changed to say the new one, and the report names it.

## Review Focus

1. A subagent's conversation is alone in its tab when the server forgets the subagent: the tab goes, another is shown, and nothing points to it.
2. The window is made small while many tabs are open: the shown tab is scrolled into view, and the plus, the "…" and the window's buttons can still be pressed.
3. A person drags or double-presses on a tab, on its cross or on the plus: the window does not move or change its size.
4. The window opens with threads whose space is already known from `window.json`: they still get their folder, and a folder that git cannot answer for is not asked about again and again.
5. An agent is moved to a space of another repository: it stands below its own folder there and not below "main folder".

---

### Task 1: One way for tabs

**Files:** Modify `app/tabs.blood`, `app/spaces.blood`, `app/saved.blood`, `app/model.blood`, `app/list.blood`, `app/draw_list.blood`, `app/settings.blood`, `app/draw_settings.blood` and their tests

**Produces:**

```
fn Space.tidied(s: Space, threads: [(str, str)]) -> Space   // ids and names of its threads, then of their subagents
fn Space.take_out(mut s: Space, id: str)                    // a tab that has nothing left goes, and `shown` stays right
Space.seen: bool = false                                    // it has been shown, so that no tabs means all were closed
fn App.new_tab, close_tab, rename_tab, take_name, show_tab  // as they are, for everyone
fn App.own_tab(mut a: App, at: u64, now_ns: u64)            // Msg.OwnTab { at }: pane `at` to a new tab right after this one, shown
```

- [ ] **Tests** (rewrite those in `tabs_tests`, `sharing_tests`, `headings_tests` that go through both ways, to the one that is left):
  - Names: one agent `"fix login"`; two `"fix login + fix the cart"`; four `"fix login + 3 more"`; none `"New tab"`; a `named` tab keeps its own, and an empty one gives the usual one back.
  - `tidied`: a tab that has just lost its last thread goes; one that was made empty stays; doing it twice changes nothing; a thread in no tab stays in none.
  - Opening: one that is open shows its tab with the focus on it; one that is not goes into the empty pane with the focus, else into a new tab at the right end.
  - Closing: a pane leaves its agent in no tab; with the last pane the tab goes; then the one before it is shown, else the next, else nothing, with `panes` and `tabs` empty. None is made in its place.
  - `own_tab` from three panes: the other two keep their places. With a single pane it does nothing.
  - Subagents are kept in tabs like threads, also when another tab was shown in between, and `App.lone_sub` goes. A click opens one beside its agent, in that agent's tab, which is made if there is none; without room in place of another subagent there; else in a tab of its own. Review Focus 1 is a test here.
  - A space that was never shown opens the agent that most needs a person. One in which everything was closed shows nothing when it is shown again, and also after the window was opened again.
  - `window.json`: empty panes, empty tabs and subagents are left out, and `shown` still means the same tab. A file from 0.14 (no `seen`): a space with tabs counts as seen.
  - An agent that appears by itself (`thread.changed`) opens and changes no tab.
  - Settings: a file with `"by_hand": true` equals one without. The box has no row for it and has the size from 0.14.
  - "anything in any order": 300 seeds of 60 random steps of open, beside, split, new tab, close pane, close tab, own tab, move, remove, switch tab and space, a subagent coming and going. After each: every thread in one space and at most one tab, no id twice, `shown` in range or no tabs, `layout` has the panes, no `Kill` or `Remove` effect, drafts still there.
- [ ] They fail; implement. `by_hand`, `Choices.Tabs`, `Places.tabs`, `Entity.Heading`, `NoTab`, `NewTab`, `Row.shared` and what draws them go. The list is as in 0.14 (`git show origin/main:app/list.blood`).
- [ ] All pass. Commit `feat: one way for tabs, and agents can be in none`.

### Task 2: Room for the row

**Files:** Modify `app/layout.blood`, `app/model.blood`, `app/frame.blood`, `app/draw.blood`, `app/draw_review.blood`, `app/draw_tree.blood`, `app/tree.blood`, `app/sidebar.blood` and tests

**Consumes:** Task 1.

**Produces:**

```
const TOP_H: f32 = 36.0                    // the top row, as high as the header of a pane
fn App.head_h(a: App) -> f32               // HEAD_H with several panes, also while one is shown alone, else 0
```

- [ ] **Tests**: `main_area().y == TOP_H`; a single pane, an empty one too, has no header and `screens()[0]` has the height that it has on `origin/main`; with two panes each has a header of `HEAD_H` below the row; "Show only this pane" keeps it; going from one pane to two and back sends each terminal its new size once. `next_screen` agrees with the size that the pane then gets, for a new tab and for an empty pane beside another. Review and tree begin at `TOP_H`, small and large, and their buttons are where they would be without the buttons of the window. The menu of a single pane opens below the row at its right end.
- [ ] They fail; implement. `under_buttons`, `is_tight` and `ROOMY` go. The row is empty for now, and all of it moves the window.
- [ ] All pass. Commit `feat: panes begin below the top row`.

### Task 3: The row

**Files:** Create `app/draw_tabs.blood`, `app/draw_tabs_tests.blood`; modify `app/draw.blood`, `app/frame.blood`, `app/main.blood`, `app/model.blood`

**Consumes:** Tasks 1 and 2.

**Produces:**

```
fn draw_top(a: App, mut v: ui.View<Msg>)
fn tab_part(at: u64) -> ui.Id              // tab `at`; its children are "open", "close", "field"
fn top_part(key: str) -> ui.Id             // "new", "more", "back", "forward"
struct TabFace { name: str, status: Option<proto.Status>, news: bool, waits: bool, shown: bool }
fn App.tab_faces(a: App) -> Vec<TabFace>
```

- [ ] **Tests for the faces**: the state is that of the agent that matters most: needs you, working, idle, ended; `waits` also for a tab that is not shown; news from any agent in it; an empty tab has no state.
- [ ] **Tests for the drawing**: a press shows the tab; the cross is there on the shown tab, under the pointer and with the keyboard's focus; it and the middle button close; a double press and F2 rename, Enter and a press elsewhere take the name, Escape does not. The label is `"Tab fix login, needs you, new, shown"` with only what holds. Tips: the whole name when it is cut, "Close tab · agents keep running", "New tab · Ctrl+Shift+T".
- [ ] **Tests for room**, with 0, 1, 3 and 40 tabs and a name of 200 letters, in the smallest window and at 860 by 560, at 100%, 150% and 200%: widths from 96 to 230; no tab, arrow, plus or "…" under the window's buttons; 40 free points that `holds_window` takes; the wheel and the arrows scroll; the shown tab is whole in view after a key, a click in the list, a new tab and a change of size (Review Focus 2).
- [ ] **Test for the window**: `holds_window` is false over a tab, its cross, its field, the plus, the arrows and the "…" (Review Focus 3), true in the free part.
- [ ] The smallest window is `SIDE_W + 370` points wide instead of `SIDE_W + MIN_PANE_W` (`MIN_W` in `app/main.blood`): two arrows of 20, a tab of 96, plus and "…" of 28 each, 40 free and the buttons of the window (138). On a screen that is smaller still, the shown tab is cut before a control is.
- [ ] They fail; implement. The "…" of a single pane has `App.menu`, with "Review" and "Move to a tab of its own" (only with several panes). The look is that of the mockup, in Vein's colours (`look.blood`): amber for a tab that waits, and the sign says so too.
- [ ] Look at pictures of the row beside the mockup: one tab, three with one that waits, forty.
- [ ] All pass. Commit `feat: tabs in the top row`.

### Task 4: Keys and words

**Files:** Modify `app/shortcuts.blood`, `app/model.blood`, `app/draw.blood`, `app/draw_tabs.blood`, tests

**Consumes:** Tasks 1 to 3.

**Produces:** `Shortcut.NextTab`, `PrevTab` and `NewTab`, in place of `NextThread` and `PrevThread`

- [ ] **Tests**: Ctrl+Tab and Ctrl+Shift+Tab go round the tabs of this space, end a review, and do nothing without tabs. Ctrl+Shift+T makes a tab with an empty pane that has the focus. Ctrl+Shift+W closes the pane, and with the last one the tab. Ctrl+Shift+J opens one that waits: in this space first, then in the others, in another tab, or in none. Left and right on a focused tab go to the one beside it, and in a terminal they still reach the program; F2 too.
- [ ] **Tests for the words**: with no tabs in a space with agents, "Nothing is open in shop" and a "New thread" button; the words for a space without agents, a lost server and agents that wait stay.
- [ ] They fail; implement; all pass. Commit `feat: keys for tabs`.

### Task 5: The real window, README

**Files:** Modify `scripts/spaces-smoke.ps1`, `scripts/window-smoke.ps1`, `scripts/settings-smoke.ps1`, `README.md`, `app/package.blood` (0.15.0)

- [ ] `spaces-smoke.ps1`: two spaces with two agents each, there and back: same tab, panes and focus; close and open the window: still so; all threads still run. `window-smoke.ps1` passes with the old `window.json` that it writes.
- [ ] README: "The window" says the row, tabs, closing, agents in no tab, and the new keys. Nothing is left of the setting or of tabs in the list.
- [ ] `blood check`, `blood lint`, `blood test` for all packages, both builds, all scripts. If Windows Defender removes a built program, stop there and report it. No exclusion is added, and nothing is done to get around it.
- [ ] Commit `feat: tabs on top`.

### Task 6: Which folder

**Files:** Modify `app/spaces.blood`, `app/model.blood` (fields), `app/spaces_tests.blood`; create `app/folders.blood`, `app/folders_tests.blood`

**Produces:**

```
@derive(Eq, Show) struct Root { repo: str, top: str }       // the repository, and the top of the checkout
fn root_of(out: str) -> Option<Root>                        // in place of repo_of
App.roots: Vec<(str, Option<Root>)>
fn App.checkout_of(a: App, id: str) -> str                  // the folder that thread `id` stands below
fn App.is_main(a: App, space: u64, folder: str) -> bool
fn App.folder_names(a: App, space: u64) -> Vec<(str, str)>  // folders with agents and their names: main first, then as they came
```

- [ ] **Tests** for `checkout_of`: in the main folder and deeper in it; in a worktree of Vein (`Tree.path`, git is not asked); in one made with git, and deeper in it; a submodule; no repository; git has not answered yet, failed, or took too long: the main folder, and right once it answers; started by another agent in the same folder and in another one; the home folder in git does not count; moved to a space of another repository: its own checkout (Review Focus 5). Paths that differ in case or slashes are one folder.
- [ ] **Test**: threads with a home from `window.json` make one `Where` for each folder that is not known, and none for one that failed, also after 100 ticks (Review Focus 4). A new agent there asks again, because a repository can have been made.
- [ ] **Test** for the names: "main folder"; the last part of the path; with the part before it where two would be the same.
- [ ] They fail; implement; all pass. Commit `feat: Vein knows the checkout of every agent`.

### Task 7: Folders in the list

**Files:** Modify `app/list.blood`, `app/draw_list.blood`, `app/model.blood`, `app/saved.blood`, `app/form.blood` if needed, tests

**Consumes:** Tasks 1 and 6.

**Produces:**

```
Entity.Folder { main: bool }; Row.path: str = ""            // the id of such a row is "folder $key", with folder_key
App.shut: Vec<str>; Saved.shut: Vec<str>                    // folder keys of closed folders
Msg.FoldFolder { folder: str }; Msg.NewIn { folder: str }
```

- [ ] **Tests for the rows**: the main folder first, then in the order they came; only folders with agents; with all agents in the main folder no folder row. An agent started by another stands below it in the same folder, else below its own folder. Each thread once, also when two name each other as parent. A closed folder has the number of its agents and still shows those that need a person, have news or have the focus. `App.order` has those in closed folders. Extend the random test of Task 1: each thread is below exactly one folder, and one that waits is always in a row.
- [ ] **Tests for keeping**: `shut` is written and read; a value that is no list of texts gives none; folders that are gone are dropped once the threads are known.
- [ ] **Tests for the drawing**: agents and folders have 30 points; the arrow and the plus of a folder work with the pointer and the keyboard, and the plus opens the form with that folder. An agent's label is `"fix login, Needs you, open"`; its tip has the folder with the whole path, "Terminal" or "Chat", and the state; a folder's tip its path, and the branch where Vein made it. An open agent's name is `TEXT`, another's grey. Long names are cut before the star and the logo.
- [ ] They fail; implement. "Needs you" has a sign of its own beside the colour. Look at pictures beside the mockup.
- [ ] All pass. Commit `feat: agents stand below their folder`.

### Task 8: README, skill, the real window

**Files:** Modify `README.md`, `skills/vein/SKILL.md`, `scripts/worktree-smoke.ps1` or `scripts/spaces-smoke.ps1`, `app/package.blood` (0.16.0)

- [ ] README and the skill say spaces, folders and tabs. The skill stays short: that the person sees agents by folder, that one started with `vein run` opens no tab, and that closing a tab ends nobody.
- [ ] The same final checks as in Task 5, with an agent in a git worktree in the script. Commit `feat: folders in the list`.
