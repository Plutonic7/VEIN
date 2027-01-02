# The review beside the agent: design

Status: written on 2026-12-31. Not built yet.

What marks a decision: **(owner)** was chosen by the owner of Vein on 2026-12-30, from a list of proposed changes. Everything else is a proposal
of the author. The numbers are those of that list.

## Why

You read a change and want to ask the agent about it. Today you close the review for that, describe in words which line you mean, and look for the place again. What you have read already is not marked, so the second round starts from the
beginning. And once an agent is done, its work is forgotten until you open the right review yourself.

## Goals

1. The review stands beside the panes and follows the agent that has the focus (146). (owner)
2. One edge at the right holds the tools: agents, questions, plan, changes (13). (owner)
3. Files can be ticked as seen, and the tick goes when the file changes (149). (owner)
4. Notes on lines go to the agent, all at once, with file and line (147). (owner)
5. A sign when two agents change the same file (154). (owner)
6. The state of a pull request and its checks stands at the agent (152). (owner)
7. A list of worktrees whose work is not in the main branch yet, each with its next step (41). (owner)

## Not goals

- Changing files in the review. It reads, commits, pushes and opens pull requests, as today.
- Following a line through later changes. A note quotes its line.
- Another host than GitHub. Merging by itself, or any step without a press.

## What must not happen

- A note goes to another agent than the one whose changes it is about, answers a question of that agent, or is lost because the review closed, refreshed or followed another agent.
- A commit takes a file that was not shown. The commit message of one agent ends up with another one.
- Vein asks GitHub for a project where it was not turned on. The server never does it, only the window, through `gh`.
- Text from a pull request, a comment or a log of GitHub is sent to an agent as if the person had written it, or without the person having seen it.
- "Merge" or "Tidy up" removes work that is nowhere else.
- A terminal changes its size over and over while one goes through agents.

## The right edge (13, 146)

A narrow strip at the right edge of the window, 40 points wide: signs for Agents, Questions, Plan, Changes, each with its name as a tip and a number if it has one (questions that wait; changed files only while Changes is open, because each number costs a question to git). A press opens that view between the
panes and the strip; a second press gives the room back.

- One view at a time, in one width that is remembered. "Larger" gives it all the room, as the review and the tree have today. Ctrl+Shift+L and the key of the review work as before and press the same buttons.
- **Changes** follows the agent that has the focus, after it has rested there for 0.3 s. A pin in its head keeps it at one agent.
- At 420 points and more it shows files above and the changes below; from 700 points side by side, as today.
- Below 900 points window width, "Changes" opens large, as today, and the strip stays.
- The terminals get one new size when a view opens or closes, none when it changes what it shows.
- Following never drops anything: the message for the commit, ticks, notes, the place in the file are kept for each agent until its thread is removed.
- The keyboard stays in the terminal when Changes follows. A press into the review, or its key, moves it there; Escape moves it back to the pane, and a second one closes the view.

## Seen (149)

A tick at each file, by press or by Space in the list of files. Above the list: "3 of 12 seen".

- A tick belongs to what was shown: a fingerprint of the file's change. If that changes, the tick goes and the file says "changed since".
- "Next not seen" (N) goes to the next one without a tick. Committing does not need ticks.
- Ticks are kept with the window, for at most 200 worktrees and 2000 files each, by fingerprints only, no text.

## Notes on lines (147)

A press on a line's number, or C on the chosen line, opens a field below the line. Shift and a press takes lines from there to here. Enter makes a new line, Ctrl+Enter keeps the note.

- Notes stand below their lines and in a list "Notes 3" at the foot of the review. Each can be changed and deleted.
- **"Send 3 notes to fix login"** shows the whole text first, which can be changed, and sends it as one message, in the same way and with the same refusals as the card: chats, Claude Code and Codex in a terminal. For others: "Copy". Not while the agent asks.
- The text names, for each note: file, line, old or new side, the quoted line or lines (at most 5), the note.
- What was sent stays in the list as "sent", with the line it was about. After a refresh a note whose quoted line is gone says "this line has changed". Nothing is sent twice by itself.
- Notes that were not sent are kept with the window and survive closing it. They hold lines of code, so they lie in Vein's data folder and go when they were sent and the thread is removed.
- A line of the change cannot write anything into the message that looks like an instruction of Vein: quoted lines are marked as quotes, and control characters are left out.

## Two in one file (154)

If two agents that have not ended change the same file in worktrees of the same project, both rows get a sign. Tip: "fix login also changes src/cart.ts" with all names. In the review the file has the sign, and a press on it opens the other one's change of that file.

- From what git lists for each worktree: changed since the fork, committed or not. Looked up when an agent comes to rest and when a review opens, at most once in 30 seconds for each project, in the background.
- Files that are produced do not count: lock files, and what the project marks as `linguist-generated`.
- Agents in the same checkout do not count here; for them the line "also started here" stands.

## Pull requests and checks (152)

Off at first. In the review of a project: "Show pull requests of this project?", with "This asks GitHub once a minute through gh, with your account." It can be turned off in the settings, where all projects with it stand.

- The row and the head of the review show `#39` with a sign and a word in the tip: checks run, failed, passed; approved, changes wanted, merged, closed.
- Asked by the window through `gh pr list`, one call for each project that is turned on and has an open worktree, once a minute while the window is in front, every five minutes otherwise, never for closed ones again. After an error it waits longer each time, up to half an
  hour, and says so once.
- **"Show what failed"** reads the end of the failed log (200 lines) and shows it. From there "Send to fix login" opens the same message field as for notes, with "From the checks on GitHub:" and the lines as quotes. The same for comments, each with its author. What others
  wrote is always shown to the person before it can be sent, and marked as theirs.
- Vein reads only. Comments are never written, and nothing is re-run.

## To merge (41)

A view of its own in "By turn": group "To merge", with every worktree of Vein whose work is not in the main branch and where no agent works. Each says what is there and has one button for the next step:

| State | Button |
|---|---|
| Changes that are not committed | Review |
| Commits that are not pushed, or pushed without a pull request | Open pull request… |
| An open pull request | Open on GitHub |
| It would conflict with the main branch | Ask its agent… (a message to change and send), or Copy |
| Merged, nothing left | Tidy up… |

- "Merged" is true if all commits are in the main branch, or GitHub says that the pull request was merged with exactly the last commit of the worktree (152 on). After a squash without that, it says "may be merged" and has no "Tidy up".
- "Tidy up…" is the same as `vein rm` of today: it asks, and it refuses if work would be lost.
- Vein does not merge. A button that merges may come later, if the owner wants it.
- Whether it would conflict is asked with `git merge-tree`, which changes nothing.
- Looked up when the view opens, when an agent comes to rest, and on "Look again". Never by a clock.

## Steps

Two pull requests. First: the edge, the review beside, seen, notes. Second: two in one file, pull requests, to merge.

Before them, a fault that is known: a slow commit drops a newer message that was written meanwhile (app/review.blood).

## Tests

- The edge: each view, widths, a narrow window, sizes of terminals counted, the keyboard after each way to open and close, the tree large and small, windows of older versions.
- Following: quick changes of focus, an agent that ends, answers of git that come late for another agent, a commit that runs while one follows.
- Ticks and notes: refresh, a file that is renamed or goes, a hundred notes, lines with control characters, quotes and backticks; sending while it asks, ends, or the connection is lost; the same note twice.
- Git: names with spaces and other signs, binary files, a branch without a fork, a detached head, merge-tree with and without conflict, squash.
- GitHub: a stand-in `gh`: slow, not signed in, no network, answers that are no JSON, a project that is off (no call at all).
- The real window for each, with pictures.

## Left to the builder

Names in the code, exact widths, and the wording of rare lines.
