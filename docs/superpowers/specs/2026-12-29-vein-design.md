# Vein: design

Vein is a Windows desktop app, written in Blood, for running several coding agents at once. It keeps agents alive in a background server (as herdr does) and gives each piece of work a thread with its own worktree, diff and pull request (as T3 Code does).

"Vein" is a working name. The product must not use the T3 Code or herdr names or logos.

## Decisions from Quinn (2026-12-29)

- The interface is a native desktop window.
- Agents run both ways: as chat threads (Claude Code and Codex) and in real terminals (everything else, and those two when wanted).
- Version 1 has all four of: agents survive closing the window; agent status with alerts; worktrees, diffs and PRs; a CLI that agents can use.
- Later, not in version 1: phone apps, remote machines, plugins.

## What version 1 does

1. **Survives closing.** Closing the window never stops an agent. Reopening shows the same threads with their screens. Threads do not survive a reboot or a server crash.
2. **Status.** Every thread is `Working`, `Blocked` (needs an answer), `Idle` or `Exited`. The window alerts when a thread becomes `Blocked`, or finishes while out of view.
3. **Terminal threads.** Any console program runs in a live terminal pane with full keyboard and mouse input.
4. **Chat threads.** Claude Code and Codex can run as a drawn conversation with messages, tool calls and approve/decline buttons. They use the login each CLI already has. Vein never auto-answers an approval.
5. **Worktrees, diffs, PRs.** A thread can start in its own git worktree. Its diff can be reviewed, then committed, pushed and opened as a GitHub PR through `git` and `gh`. Removing a worktree with uncommitted work asks first.
6. **CLI for agents.** `vein` can start, list, read, message, wait for and stop threads. An agent inside Vein sees its own id in `VEIN_THREAD`, and threads it starts record it as their parent.

## Shape

- **`vein.exe`**: the CLI, and the server when run as `vein serve`.
- **`vein-app.exe`**: the window (plan 2). It is a client like any other and holds no thread state of its own.
- **Server**: one single-threaded loop owns every process, terminal screen and connection. ConPTY output pipes can only be polled, so a polling loop is needed anyway, and it avoids sharing handles between tasks.
- **Protocol**: JSON-RPC 2.0, one message per line, over TCP on `127.0.0.1`. The port and a random token are in `%LOCALAPPDATA%\vein\server.json`. A caller must send the token before anything else.
- **Terminal queries**: the server's emulator answers programs' queries. The window's emulator must drop its own replies, or programs get two answers.

## Status comes from the title and screen, not hooks

Agent hooks miss some changes, such as the user pressing Esc. herdr dropped hook-based status in favour of reading the terminal title and the bottom of the screen, and Vein does the same. Agents it has no rules for count as `Working` while they print and `Idle` after 2 seconds of quiet.

## What was tested on this PC (2026-12-29)

Tested with Blood 0.0.26 and LLVM 22.1.8 as portable copies on Windows 11:

| Question | Result |
|---|---|
| Does Blood build native programs here? | Yes. 3.5 s for a small program, 9 s for one using the whole UI stack. |
| Do ConPTY terminals work? | Yes, including two at once owned by one server struct. |
| Does Blood's window and terminal widget work? | Yes. A window with a switch and a terminal pane drew correctly. |
| Do Claude Code 2.1.358 and Codex 0.179.0 render? | Yes, both startup screens came through. |
| Can both be used in the window? | Yes, side by side: one turn and one approval each, answered with the keyboard. Colours, the wheel, Shift+Tab and Escape work in Claude Code. |
| Can the window run git work without blocking? | Yes. A look, a commit and a push run as `vein.exe` in the background; asking after them takes well under a millisecond. |
| Do chats work with both agents? | Yes. In the window, one approval, one refusal and one interruption each: only the approved file was written. |
| Does Antigravity 1.6.2 work as a chat? | Yes. From the command line, one approval, one refusal and one interruption: only the approved file was written. |
| Can one agent that floods its output slow the others? | Hardly. With 5 MB of a tool's output in one line, no step of the server took 200 ms. With 15 MB, one took 0.3 s. |
| Does writing to an agent's pipe wait for it? | With Blood's library it does, on Windows. Vein has a pipe of its own that never waits. |
| Does a detached server survive its launcher's terminal closing? | **No.** It is killed with that terminal's Job Object. |
| Does a server started through WMI survive? | **Yes**, and it still gets the user's `PATH`. |

## Risks

- **Blood is a week-old pre-alpha** and breaks compatibility between releases. The version is pinned to 0.0.26 and upgrades are done on purpose. Windows support is experimental.
- **Status rules go stale** when agents change their screens. They live in one pure function with recorded screens as tests.
- **WMI launch can be blocked** by a strict security policy. The fallback is running `vein serve` by hand in its own window.
- **Any program running as Quinn can read the token.** That matches herdr's trust model: the token keeps out other users and web pages, not Quinn's own programs.

## Plans

Each one ends with something usable.

1. **Core**: the server, terminal threads, status and CLI. `docs/superpowers/plans/2026-12-29-vein-1-core.md`
2. **Window**: thread list, live terminal panes, input, alerts. Adds output streaming to the protocol.
3. **Git**: worktrees, diff review, commit, push, PR. `docs/superpowers/plans/2026-12-29-vein-3-git.md`
4. **Chat threads**: Claude Code over `--input-format stream-json`, Codex over `codex app-server`. `docs/superpowers/plans/2026-12-29-vein-4-chat.md`
5. **More agents**: Antigravity, Grok Build, Cursor and OpenCode over the Agent Client Protocol. `docs/superpowers/plans/2026-12-29-vein-5-agents.md`

Plans 2 to 5 were each written once the plan before them worked, because each depends on interfaces that the earlier one settled.
