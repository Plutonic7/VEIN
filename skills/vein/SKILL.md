---
name: vein
description: Use when you want to start another coding agent or a long-running program in its own terminal with the vein command, or to message one, wait for it or read its screen.
---

# Vein

`vein` runs programs in terminals that outlive yours. Each one is a thread with an id such as `t3`.
If `VEIN_THREAD` is set, you are in one yourself, and that is your id.

## Give another agent a task

```bash
id=$(vein run --name tests codex)      # add --cwd DIR for another folder
vein wait $id --timeout 60             # prints idle or blocked
vein send $id "Run the test suite and fix what fails. Finish with a summary."
vein wait $id --timeout 900
vein read $id --lines 80
```

- Look at what `wait` printed before you go on. `idle` means it is ready for a message.
- `blocked` means it is asking something, often whether you trust the folder or approve a command.
  Read the screen first, then answer with keys: `vein keys $id down enter`. Approve only what the
  person you work for would approve. If you are unsure, ask them.
- `send` fails while the thread is blocked. If `wait` says `blocked` right after a `send`, the message
  may not have arrived: answer the question, then look at the screen before you send it again.
- Exit code 124 means the time ran out and the agent is still working. Read its screen, then wait
  again.
- `idle` says that the agent stopped, not that it succeeded. Read its answer.
- Put the whole message in one `send`. It presses Enter for you.

## Talk to it without a terminal

Agents can also run as a chat: `claude`, `codex`, `agy`, `grok`, `cursor-agent` and `opencode`. There is no screen to interpret: `read` shows the
conversation, and at the end the question that is open.

```bash
id=$(vein run --chat codex)
vein send $id "Run the test suite and fix what fails."
vein wait $id --timeout 900            # blocked: it asks something
vein read $id --lines 80               # ends with: Question q1: Run npm test ... allow, decline
vein answer $id q1 decline             # or allow, one of the choices, or a text where that is offered
```

- Read the whole question before you answer it. `read` always shows all of it, however few lines you
  ask for. Allow only what the person you work for would allow. If
  you are unsure, ask them.
- `answer` fails if that question is no longer open. Read again; do not send the answer to the next one.
- A message sent while the agent works waits until it is done. `vein interrupt $id` stops it and drops
  the messages that wait.
- `keys` does not work here. Claude Code and Antigravity do not ask whether you trust the folder, and
  Antigravity may change files in it without asking.

## Give it its own checkout

Two agents that edit the same folder get in each other's way. In a git repository, start each one in
a worktree, a second checkout on a branch of its own:

```bash
id=$(vein run --worktree fix-login claude)   # branch vein/fix-login, from what is checked out here
vein diff $id --stat                         # what it changed, committed or not
vein diff $id                                # the same as a patch
```

- It starts from the last commit. Changes that are not committed stay behind.
- When its work is good: `vein commit $id -m "Fix login"`. Then `vein pr $id --title T --body B` pushes
  it and prints a link to the pull request. Push only if the person you work for wants that.

## Run a program

```bash
id=$(vein run npm run dev)
vein read $id
```

A program that Vein does not know counts as idle after two quiet seconds. For one that ends, use
`vein wait $id --for exited`.

Variables set in your shell do not reach the thread. Prefer `send` to long arguments: agents installed
as `.cmd` files refuse some characters.

## Clean up

`vein kill $id` ends a thread and `vein rm $id` forgets it once it has exited. Do this only to
threads you started. `rm` also deletes the thread's worktree, but not its branch. Exit code 3 means
that this would lose work: look at `vein diff $id`, and do not use `--force` unless that work is
yours to throw away. `vein ls --json` shows each thread's `parent`, the thread it was started from.
Never run `vein server stop --force`: it ends everyone's threads.
