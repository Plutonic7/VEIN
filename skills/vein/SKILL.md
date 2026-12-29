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
threads you started. `vein ls --json` shows each thread's `parent`, the thread it was started from.
Never run `vein server stop --force`: it ends everyone's threads.
