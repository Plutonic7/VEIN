# Agent tree with message lines: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A diagram of all agents, their subagents and the messages between them, which opens the agent that is clicked.

**Architecture:** The server keeps subagents and messages in memory. `vein send` says which thread it comes from. Claude Code gets hooks that run `vein hook`, which passes events on. The window follows both and draws a pure, tested layout.

**Tech Stack:** Blood 0.0.26, packages `proto`, `hub`, `chat`, `vein`, `app`.

**Spec:** `docs/superpowers/specs/2026-12-29-panes-and-agent-tree-design.md`, section "Agent tree"

## Global constraints

- A new field has a default, so that older clients and servers keep working. A newer window says so when the server is too old.
- `vein hook` prints nothing and returns 0 whatever happens. Hooks have `"async": true`.
- Claude Code's own settings files are never written.
- The server never reads a subagent's file unless a window shows it, and at most 1 MiB in a step.

## Review focus

- Hooks arrive out of order, because they run in the background: an end before its start, a name before its start.
- A subagent's end comes several times, or never (a turn that a person stopped).
- `claude` is a batch file in a folder whose name cmd.exe cannot take: it must start all the same, without hooks.
- A thread is removed while its subagent's conversation is open, or while the diagram shows its messages.
- Text from agents with control characters, very long names, many subagents.

### Task 1: Types and the hub's memory

**Files:** `proto/types.blood`, `hub/agents.blood` (new), `hub/agents_tests.blood` (new), `hub/hub.blood`, `hub/handle.blood`, `hub/chat.blood`

**Produces:** `proto.SubInfo { id, thread, parent, kind, task, done }`, `proto.Message { n, from, to, text, ago_ms }`, `proto.Agents { subs, messages }`, `proto.Report`, `SendParams.from`, `ThreadInfo.subagents`; methods `agents.watch`, `agents.report`; notifications `agents.sub`, `agents.message`. A subagent's id is `t1/<agent id>`.

- [ ] Tests: a message with `from` is kept and told to watchers, one without or from an unknown thread is not; the first 500 go when there are more; start, repeated stop, resume; end before start; name and parent from `Described`; `Rest` ends those it does not name; a message to a name or an id; a thread's exit ends its subagents and its removal forgets them.
- [ ] Implement, tests pass, commit.

### Task 2: Hooks

**Files:** `hub/hooks.blood` (new) with tests, `hub/thread.blood`, `hub/chat.blood`, `vein/hook.blood` (new) with tests, `vein/args.blood`, `vein/main.blood`

**Produces:** `hub.hook_args(program, args, home) -> Vec<str>` (empty when nothing is added), `vein.report_of(thread, event) -> Option<proto.Report>`.

- [ ] Tests: only for `claude`, not with `--settings` or `--settings=…` in the arguments, not when the path cannot go through cmd.exe; the file parses and names the five hooks; each recorded event gives its report, and nonsense gives none.
- [ ] Implement, tests pass, commit. Check with a real Claude Code on a server of my own.

### Task 3: A subagent's conversation

**Files:** `chat/claude.blood`, `hub/agents.blood`, tests

**Produces:** `chat.Talk.replay(line)`; `chat.follow`, `thread.detach` and `thread.read` for `t1/<agent id>`.

- [ ] Tests: messages and tool calls from recorded lines; a follower gets what is added to the file, and nothing is read when nobody follows.
- [ ] Implement, tests pass, commit.

### Task 4: The window

**Files:** `app/tree.blood` (new: layout, lines, state) with tests, `app/draw_tree.blood` (new), `app/model.blood`, `app/draw.blood`, `app/draw_talk.blood`, `app/main.blood`, `app/shortcuts.blood`, `app/saved.blood`

- [ ] Tests: boxes do not overlap, columns wrap, children hang below their parent; one line for each pair with the right arrows and count; fading; a click on a thread, a subagent, a number; removal while open; Ctrl+Shift+G; subagents' panes are not saved.
- [ ] Implement, look at pictures of the real window, commit.

### Task 5: Documents and the whole gate

- [ ] README, `skills/vein/SKILL.md`, version 0.5.0, check, lint, all tests, the four smoke scripts, a review of my own, push, pull request on `split-panes`.
