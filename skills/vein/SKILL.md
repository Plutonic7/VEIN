---
name: vein
description: Use when you want to start another coding agent or a long-running program in its own terminal with the vein command, or to ask one something, wait for it or read its screen.
---

# Vein

`vein` runs programs in terminals that outlive yours. Each one is a thread with an id such as `t3`.
If `VEIN_THREAD` is set, you are in one yourself, and that is your id.

## Give another agent a task

```bash
id=$(vein run --name tests codex)      # add --cwd DIR for another folder
vein ask $id "Run the test suite and fix what fails. Finish with a short summary." --timeout 570
```

`ask` waits until the agent is ready, sends the text and prints only the answer. Look at the exit code:

- 0: that was the answer. It says what the agent claims, not that it is so: check work with
  `vein diff $id --stat` or by running the tests.
- 4: it asks something, often whether you trust the folder or approve a command, and you see the whole
  question. Allow only what the person you work for would allow; if you are unsure, ask them. If a line
  with `vein answer` stands below it, use that: it fails if another question has come up meanwhile. Else
  answer with `vein keys $id down enter`. Then `vein ask $id` without a text waits on. If it says that the
  message was not sent, send it again.
- 124: the time ran out. `vein ask $id` waits on.

Give your own tool at least as much time as `--timeout`. Without it, `ask` gives up after 100 seconds,
because Claude Code stops a command after two minutes and never lets it run for more than ten.

Ask for short answers, and for long ones in a file. To do something else meanwhile, use
`vein send $id TEXT`, and `vein ask $id` later. `vein read $id --lines 20` shows the end of the screen; you
seldom need it.

## Several at once

If you lead more than one agent, or their tasks wait for each other, read `vein guide` once. It shows in a few
lines how to give Vein a plan (`vein plan set`), and to be woken once when a group of tasks is over
(`vein plan wait`) instead of asking again and again. If you were given a task of a plan, say when it is over:
`vein plan done TASK "what came of it, in a line"`, or `vein plan fail TASK "why"`.

`vein report` shows agents in the tree that Vein did not start; see `vein help`.

## Without a terminal

With `vein run --chat`, `claude`, `codex`, `agy`, `grok`, `cursor-agent` and `opencode` run as a conversation.
Everything above is the same, except that questions have ids: `vein answer $id q1 decline`, or `allow`, one
of the choices, or a text where that is offered.

- `answer` fails if that question is no longer open. Ask again; do not send the answer to the next one.
- `vein interrupt $id` stops the agent and drops the messages that wait.
- `vein switch $id codex` lets an idle conversation go on with another agent. That one, and its provider,
  gets what was said before. Only do it if your person wants that. It refuses while subagents of the old one
  work; `--force` stops them, so leave that to your person too.
- Claude Code and Antigravity do not ask whether you trust the folder, and Antigravity may change files
  without asking.

## Give it its own checkout

Agents that edit the same folder get in each other's way. In a git repository, give each one a worktree on
a branch of its own:

```bash
id=$(vein run --worktree fix-login claude)   # branch vein/fix-login, from the last commit
vein diff $id --stat                         # which files it changed, and how much
vein diff $id src/login.ts test              # the patch of the files and folders that matter
vein commit $id -m "Fix login"
vein pr $id --title T --body B               # pushes and prints a link; only if your person wants that
```

Look at `--stat` first. Without a name `vein diff $id` prints the whole patch, which can be very long.

## Run a program

```bash
id=$(vein run npm run dev)
vein read $id
```

`vein wait $id --for exited` waits for one that ends. Variables set in your shell do not reach the thread.

## Clean up

An agent that waits for more work keeps using memory. When you have accepted what one that you started has
done, and need nothing more from it, end it: `vein kill $id`, then `vein rm $id`, which forgets it and deletes
its worktree, but not its branch. If someone may still want to look at its work or go on with it, leave it and
say so. Never do this to threads you did not start. Exit code 3 means that it would lose work: look at `vein diff $id`, and do
not use `--force` unless that work is yours to throw away. Never run `vein server stop --force`: it ends
everyone's threads.
