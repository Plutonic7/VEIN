# Arrange, names, copying, files: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One key arranges the panes of a tab, names that look alike stay different, copied text comes without the agent's indentation, and a file that an agent names opens in the editor at its line.

**Architecture:** Each part is a file of its own with functions that know nothing of the window: `app/arrange.blood` (arrangements from ids and a size), `app/alike.blood` (cutting names), `app/tidy.blood` (copied text), `app/named_files.blood` (finding paths in a line). The window calls them where it draws, copies and points today. Opening goes through `app/editor.blood`, which exists.

**Tech Stack:** Blood 0.0.26, package `app`; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2026-12-30-getting-around-design.md`, parts Arrange (84), Files (61), Names that look alike (90), Copying (59), "What must not happen". This is step 2 of its two steps. It stands on `main` at 0.20.0.

## Global Constraints

- Output of an agent never makes a click start a program, open a script or reach another computer. Without Ctrl held nothing changes.
- Paths to other computers, devices and streams are not even looked for, because Windows would send the person's name to another computer by looking. A network drive is left out. The check comes before anything touches the disk.
- The file is always an argument for the editor and never opened "with Windows".
- Looking for a file happens in the background, once for each name, and is remembered for ten seconds.
- Copying loses no letter, no line of code and no indentation inside the text.
- Arranging closes no pane, ends nothing, and a terminal gets a new size once.
- One table of actions (`app/actions.blood`) and one table of keys, which docs/guide.md has too and a test compares.
- Every control has a label for a screen reader. `settings.json` and `window.json` only get fields with a default.
- README.md stays short; the manual is docs/guide.md. No other program is named in code, texts or commits except editors in the setting.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of what it touches, and a commit. No test is deleted because it fails.

## Review Focus

1. A path like `\\server\share\x`, `//server/x`, `\\?\UNC\…`, `C:\x:stream`, `NUL.txt`, a `subst` or network drive, a link that leads to one: nothing is looked for outside this computer.
2. Code that is copied from a diff, a table or a box whose lines only partly have the frame.
3. Two names that differ in one letter in the middle, are the same in full, or have signs of several bytes.
4. The window changes its size, a pane goes or an agent starts while the outline of an arrangement is shown.
5. A file's name with spaces, `&`, `%`, quotes, brackets or a leading `-`, and one that wraps over two lines.

---

### Task 1: Copying and names

**Files:** Create `app/tidy.blood`, `app/tidy_tests.blood`, `app/alike.blood`, `app/alike_tests.blood`. Modify `app/model.blood` (`copy_from`), `app/context.blood` (`text_menu`: "Copy exactly"), `app/shortcuts.blood`, `app/draw_tabs.blood`, `app/draw_list.blood`, their tests, `docs/guide.md`

**Produces:** `tidied(text: str, from_indent: bool) -> str`; `cut_alike(names: [str], fits: |str| -> bool, more: |u64| -> str) -> Vec<str>` (`more` is the folder or id for two names that are the same).

- [ ] **Tests** for `tidied`: the four rules of the spec, each alone and together; code of three languages, a box, a table, a list, a shell prompt, one line, empty lines, tabs, Chinese signs; a frame that only some lines have stays; a second run changes nothing. For `cut_alike`: the spec's example, equal names, one that starts like the other, a hundred names in under 2 ms, worked out anew only when a name, a width or the set changes.
- [ ] They fail; implement; all pass. "Copy exactly" and a rectangular selection are as before. Commits `feat: copied text comes without the agent's indentation`, `feat: names that look alike stay different`.

### Task 2: Arrange

**Files:** Create `app/arrange.blood`, `app/arrange_tests.blood`, `app/draw_arrange.blood`. Modify `app/shortcuts.blood` (Ctrl+Shift+E), `app/actions.blood`, `app/context.blood`, `app/main.blood` (held keys), `app/bring_back.blood`, `app/any_order_tests.blood`, `docs/guide.md`

**Produces:** `enum Shape { Columns, Grid, Large }`, `arranged(ids: [str], shape: Shape, share: f32) -> Tiles`, `App.shapes(a: App) -> Vec<(Shape, Tiles)>` (those that fit), `large_and_column(large: str, rest: [str], share: f32) -> Tiles` by itself, because teams will use it.

- [ ] **Tests:** each shape for 2 to 9 panes; the order of panes stays; one that does not fit is left out, none fits: the line says why; the outline while Ctrl and Shift are held, taken on letting go, dropped by Escape, when the window loses the front, when a pane comes or goes; the terminals get one new size; "Undo" in the line and Ctrl+Shift+U bring the old one back with its sizes; "New pane" without a side splits the largest along its longer side; a single pane. The random test arranges too.
- [ ] They fail; implement; all pass. Pictures: the outline, each shape with four panes. Commit `feat: one key arranges the panes`.

### Task 3: Files that an agent names

**Files:** Create `app/named_files.blood`, `app/named_files_tests.blood`. Modify `app/editor.blood`, `app/main.blood`, `app/context.blood` (`text_menu`), `app/draw_talk.blood`, `docs/guide.md`

**Consumes:** `local_path`, `real_at`, `ToDisk`, `Editor.command` of `app/editor.blood`. **Produces:** `struct Named { path: str, line: Option<u64>, column: Option<u64>, from: u64, to: u64 }`, `named_at(line: str, at: u64) -> Vec<Named>` (longest first), `App.file_under(mut a: App, …) -> Option<Named>`.

- [ ] **Tests** for `named_at`: every way of the spec (`:42`, `:42:7`, `(42,7)`, `#L42`, in quotes, with spaces in quotes, in brackets, with a dot at the end of a sentence, wrapped over two lines), text that is none (`and/or`, `1/2`, a date, a web address). **For the window:** relative to the agent's folder, then to the top of its checkout, in neither: no link; Review Focus 1 and 5, where a stand-in for the disk counts what was looked for; one that is removed after looking; once for each name in ten seconds; the answer comes after the pointer has moved on; Ctrl let go; a program that asked for the mouse; chats. The editor gets file, line and column as separate arguments; a `.bat` and a `.lnk` are shown in it and never run.
- [ ] They fail; implement; all pass. Commit `feat: a file that an agent names opens in the editor`.

### Task 4: The whole in the real window

**Files:** `docs/guide.md`, `scripts/arrange-smoke.ps1` through `scripts/on-own-desktop.ps1`, `app/package.blood` and `vein/package.blood` (the next free version)

- [ ] The script arranges three panes by key and undoes it, copies an indented block and reads it back from its own clipboard only if the test desktop has one of its own (else from a test hook), and opens a named file with a stand-in editor that writes down its arguments.
- [ ] The whole gate, pictures. Commit `feat: arrange, copy and open`.
