# After the work: implementation plan, second of two for the review

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Vein shows when two agents change the same file, how the pull request of an agent stands, and which work still has to get into the main branch, with the next step for each.

**Architecture:** Three questions are added to the package `work`, each a function that only reads: `touched` (git), `standing` (git) and `pull_requests` (gh). The window asks them on a thread of its own and keeps the answers in `app/after.blood`; rows, heads, the review and "By turn" read from there and never ask by themselves. Text from GitHub is a type of its own (`Theirs`), so that it cannot get into a message without its quote.

**Tech Stack:** Blood 0.0.26, packages `work` and `app`; git 2.38 or newer for `merge-tree --write-tree`; `gh`; PowerShell for the smoke script.

**Spec:** `docs/superpowers/specs/2026-12-31-review-beside-design.md`, parts "Two in one file", "Pull requests and checks", "To merge", "What must not happen", and the lists "Git" and "GitHub" under "Tests". It stands on `review-beside`.

## Global Constraints

- GitHub is asked only by the window, only through `gh`, and only for projects that were turned on. For every other project there is no call at all, not even to find out whether it is on GitHub.
- Vein reads only: no comment, no re-run, no merge. The pull request is opened as today, by a press.
- What others wrote on GitHub is shown to the person before it can be sent, marked with its author, and quoted in the message with a fence that it cannot end. Control characters are left out.
- A message goes by the same function and the same refusals as notes and the card: chats, and Claude Code and Codex in a terminal, never while it asks.
- "Tidy up" does what `vein rm` does, with the same refusals, and is there only if the work is proven to be in the main branch. Nothing here uses `--force`.
- Looking changes nothing: no fetch, no lock, no index, no file. Git's own settings of a project do not start programs for it beyond those that `git diff` starts today.
- At most two of these questions run at the same time, each ends after 30 seconds, and none holds up the window. Answers for a folder that nobody shows any more are dropped.
- `window.json` and `settings.json` only get fields with a default. One table of actions, one of keys, twelve entries at most in a menu. README.md stays short. No other program is named except agents, editors, git and GitHub.
- Each task ends with `blood check`, `blood lint` (0 findings) and the tests of `work` and `app`, and a commit. No test is deleted because it fails.

## Review Focus

1. A pull request that was merged by a squash, after which the agent made one more commit: "Tidy up" must not be there.
2. A branch of a fork, or two pull requests with the same branch name: the right one is shown, or none.
3. `gh` is signed in to two accounts, not at all, or asks something: no window, no wait, one plain sentence.
4. A failed log or a comment with backticks, control characters, or text that gives orders to an agent.
5. A project with a very large repository or a hundred worktrees: the window stays quick, and the questions do not pile up.

---

### Task 1: Two in one file

**Files:** Create `work/standing.blood`, `work/standing_tests.blood`, `app/after.blood`, `app/after_tests.blood`. Modify `app/draw_list.blood` or where rows are drawn, `app/draw_review.blood`, `app/review.blood`, `app/main.blood`, `docs/guide.md`

**Produces:** `work.touched(cwd: str, tree: proto.Tree) -> Vec<str>` (paths with `/`, old and new name of a renamed file, without lock files and what the project marks as `linguist-generated`), `struct After { ... }` with `App.also_changes(a: App, id: str, path: str) -> Vec<str>` (ids) and `App.overlaps(a: App, id: str) -> Option<str>` (the sentence of the tip).

- [ ] **Tests, git:** committed, not committed, both, new, deleted and renamed files; names with spaces, quotes and other signs; the same path in another case; a branch whose fork is gone; a lock file; `.gitattributes` with `linguist-generated` and `-linguist-generated`.
- [ ] **Tests, window:** two agents, three agents, one of them ended, both in one checkout (no sign), another project with the same path (no sign); at most one look in 30 seconds for each project, and one that came too early is made up for; a press on the sign in the review opens the other one's change of that file and pins nothing that was pinned.
- [ ] They fail; implement; all pass. Pictures of a row, its tip, the file in the review. Commit `feat: a sign when two agents change the same file`.

### Task 2: To merge

**Files:** Modify `work/standing.blood`, `app/turns.blood`, `app/draw_turns.blood`, `app/after.blood`, `app/actions.blood`, `docs/guide.md`, their tests

**Produces:** `enum Standing { Unsaved { files: u64 }, Ahead { commits: u64, pushed: bool }, Conflicts { files: Vec<str> }, Merged, MayBeMerged, Nothing }`, `work.standing(cwd: str, tree: proto.Tree, into: str) -> Standing`, `enum NextStep { Review, OpenPr, OnGitHub, AskAgent, TidyUp }`, `App.next_step(a: App, id: str) -> Option<NextStep>`.

- [ ] **Tests, git:** each state of the table in the spec; several at once (the first row that fits wins); squash (`MayBeMerged`), squash and one more commit (`Ahead`), a merge commit, a rebase; a detached head; a main branch that is only at the remote or is called otherwise; a git older than 2.38 (no word about conflicts, no fault). Each test compares the whole folder before and after: nothing was changed.
- [ ] **Tests, window:** the group is there only with something in it, and never holds an agent that works; each button does its step for the agent of its row, also if the list was sorted anew between press and release; "Ask its agent…" opens the message box with the files that conflict; "Tidy up…" asks, refuses like `vein rm`, and is gone if the state is not `Merged` at the moment of the press: it is looked up again then.
- [ ] They fail; implement; all pass. Pictures. Commit `feat: what still has to be merged, and its next step`.

### Task 3: Pull requests and checks

**Files:** Create `work/hub_page.blood` (GitHub through `gh`), its tests, `app/pulls.blood`, `app/pulls_tests.blood`, `app/draw_pulls.blood`. Modify `app/settings.blood`, `app/draw_settings.blood`, `app/draw_review.blood`, `app/after.blood`, `app/notes_sent.blood`, `docs/guide.md`

**Produces:** `struct Pull { number: u64, url: str, head: str, last: str, state: PullState, checks: Checks, decision: Decision }`, `work.pull_requests(top: str) -> Vec<Pull>`, `work.failed_log(top: str, p: Pull) -> Theirs`, `work.comments(top: str, p: Pull) -> Vec<Theirs>`, `struct Theirs { author: str, text: str }`, `Settings.github: Vec<str>` (the projects that are turned on).

- [ ] **Tests, a stand-in `gh` that writes down each call:** a project that is off: no call; on: one call a minute in front, one in five minutes behind, none without an open worktree, none for a closed one; slow, not signed in, no network, no JSON, a field that is missing, 5 MB: one sentence once, and longer waits up to half an hour; turned off while a call runs: its answer is dropped.
- [ ] **Tests, the match:** by branch and last commit; a fork with the same branch name; two for one branch (the open one, else the newest); a branch that was used again after a merge. `Merged` of Task 2 uses it only if the last commit is the same.
- [ ] **Tests, what others wrote:** Review Focus 4, with the message compared byte for byte with what was shown; a link is opened only if it begins with `https://` and is the host of the remote.
- [ ] They fail; implement; all pass. Pictures: the question, the row, the head, the log, the message, the settings. Commits `feat: the state of pull requests, if it is turned on`, `feat: what failed can go to the agent`.

### Task 4: The whole in the real window

**Files:** `scripts/after-smoke.ps1` through `scripts/on-own-desktop.ps1`, `README.md` (one line in the list of scripts), `docs/guide.md`, `app/package.blood` and `vein/package.blood` (the next free version)

- [ ] The script has two stand-in agents in two worktrees change one file and sees the sign; commits one, merges it with git by itself, and tidies it up by the button; then turns GitHub on with a stand-in `gh`, sees a failed check, and sends its log to the agent. It checks that `gh` was never called before.
- [ ] The whole gate, pictures. Commit `feat: after the work`.
