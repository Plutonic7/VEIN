# Starting agents: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An agent is started with its task, from a saved preset if wanted, in a worktree that has the files it needs, and the person knows who else works in the same folder.

**Architecture:** `hub/choice.blood` judges whether a screen may show a choice, for all that types into an agent. `hub/first_task.blood` keeps and gives the first task. `work/include.blood` copies ignored files into a worktree. `proto/presets.blood` reads and writes `presets.json` for window and command line. The form (`app/form.blood`) puts them together.

**Tech Stack:** Blood 0.0.26, packages `proto`, `hub`, `work`, `vein`, `app`; PowerShell for the smoke scripts.

**Spec:** `docs/superpowers/specs/2026-12-31-starting-agents-design.md`. It stands on `who-needs-you` (0.21.0).

## Global Constraints

- Nothing types into an agent while it may be asking, except with `--force`, which the window never uses.
- The values of variables are in no output, event, log, error text, `window.json` or command line. A test looks for one in all of them.
- Nothing in a project's folder decides what runs, with which variables, or what is copied from outside of it.
- Copying follows no link and leaves neither the project nor the new worktree.
- The rules of `vein ask` (hub/awaited.blood) stay as they are.
- Older windows, servers and files: new fields have a default, and the window does not offer what the server does not know.
- One table of actions, one table of keys (docs/guide.md, compared by a test). README.md stays short.
- Every control has a label for a screen reader. No other program is named in code, texts or commits except the agents that Vein supports.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of the packages it touches, and a commit. No test is deleted because it fails.

## Review Focus

1. A question about trust comes up just as the first task is given.
2. `.worktreeinclude` comes from a repository that somebody else wrote: `../`, absolute paths, links, `.git/config`, a pattern that matches everything.
3. A preset with a variable whose value is secret: error texts, a start that fails, the title of a process.
4. The window is closed and opened while a task waits; two windows are open.
5. An answer with a numbered list, after which `vein ask` must still work for agents whose questions Vein does not know.

---

### Task 1: Menus that Vein does not know

**Files:** Create `hub/choice.blood`, `hub/choice_tests.blood`. Modify `hub/handle.blood` (`thread.send`), `hub/input.blood`, `proto/types.blood` (`SendParams.force: bool = false`), `vein/main.blood`, `skills/vein/SKILL.md`, `docs/guide.md`

**Produces:** `may_choose(lines: [str], cursor: u64) -> bool`.

- [ ] **Tests:** the cases of the spec; Claude Code and Codex keep their own recognition and are not refused more often than before; the text stands in the field when Enter is not sent, and the sender hears it; `--force`; a list in an answer above an empty prompt is no choice if the prompt's line is the last one.
- [ ] They fail; implement; all pass. Commit `fix: a text never answers a menu that Vein does not know`.

### Task 2: Files that git ignores, and who else is here

**Files:** Create `work/include.blood`, `work/include_tests.blood`, `app/beside.blood`, `app/beside_tests.blood`. Modify `work/tree.blood`, `vein/main.blood`, `app/form.blood`, `app/draw.blood` (`draw_form`), `app/review.blood`, `app/draw_review.blood`, `docs/guide.md`

**Produces:** `copy_ignored(top: str, tree: str) -> Copied` with `struct Copied { files: Vec<str>, left: Vec<(str, str)> }` (left out, and why), `App.also_in(a: App, folder: str) -> Vec<str>` (ids).

- [ ] **Tests:** the lists "Files" and "Who else" of the spec, and Review Focus 2.
- [ ] They fail; implement; all pass. Pictures. Commits `feat: a new worktree has the files that the project names`, `feat: who else was started in this folder`.

### Task 3: Presets

**Files:** Create `proto/presets.blood`, `proto/presets_tests.blood`, `app/draw_presets.blood`. Modify `proto/types.blood` (`RunParams.vars`), `hub/hub.blood`, `vein/main.blood`, `app/form.blood`, `app/settings.blood`, `app/draw_settings.blood`, `app/actions.blood`, `docs/guide.md`

**Produces:** `struct Preset { name: str, program: str, args: Vec<str>, chat: bool, own_tree: bool, vars: Vec<(str, str)> }`, `Presets.load/save`, `resolved(p: Preset, env: |str| -> Option<str>) -> std.Result<RunParams, str>`.

- [ ] **Tests:** the list "Presets" of the spec, and Review Focus 3.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: presets for agents`.

### Task 4: The first task

**Files:** Create `hub/first_task.blood`, `hub/first_task_tests.blood`. Modify `proto/types.blood` (`RunParams.task`, `ThreadInfo.task_waits`, `thread.task`), `hub/hub.blood`, `hub/chat.blood`, `vein/main.blood`, `app/form.blood`, `app/draw.blood`, `app/peek.blood`, `app/list.blood`, `docs/guide.md`

**Consumes:** `may_choose`. **Produces:** `thread.task` with `struct TaskParams { id: str, act: TaskAct, text: str = "" }` (`Send`, `Edit`, `Drop`).

- [ ] **Tests:** the list "First task" of the spec, Review Focus 1 and 4; at random: a task is given at most once, to its own agent, never while it may be asking.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: an agent starts with its task`.

### Task 5: The whole in the real window

**Files:** `docs/guide.md`, `skills/vein/SKILL.md`, `scripts/start-smoke.ps1` through `scripts/on-own-desktop.ps1`, `app/package.blood` and `vein/package.blood` (the next free version)

- [ ] The script starts a stand-in agent from a preset with a task in a worktree with an `.env`, sees the trust question first, answers it, and sees the task arrive once.
- [ ] The whole gate, pictures. Commit `feat: starting agents`.
