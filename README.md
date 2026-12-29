# Vein

Vein runs coding agents such as Claude Code, Codex and OpenCode in terminals that keep going when
you close the window you started them from. It shows which ones are working, which are waiting for
you and which are done, and lets agents start and message each other. An agent can work in its own
git worktree, and you can review, commit and publish what it did.

Three of four parts are done: the server with its command line, the desktop window, and git
worktrees with diffs and pull requests. Chat threads come next. The design is in
`docs/superpowers/specs/`.

Vein runs on Windows 11 (x64) and is written in [Blood](https://github.com/anomalyco/blood), a
language that is still in pre-alpha.

## Build

1. Install Visual Studio 2026 with the "Desktop development with C++" workload and its
   "C++ Clang tools for Windows" component. Blood uses its `clang` and `lld-link`.
2. Install Blood 0.0.26. Read the installer before you run it:

   ```powershell
   irm https://raw.githubusercontent.com/anomalyco/blood/v0.0.26/tools/install/install.ps1 -OutFile install.ps1
   powershell -ExecutionPolicy Bypass -File install.ps1 -Version 0.0.26
   ```

3. In a new terminal, build both programs and put them in one folder on your `PATH`:

   ```powershell
   blood build vein.main -o vein.exe
   blood build app.main -o vein-app.exe
   ```

For worktrees you also need [git](https://git-scm.com), and for pull requests the
[GitHub CLI](https://cli.github.com), signed in with `gh auth login`.

## The window

Start `vein-app.exe`. The sidebar lists every thread with its status, whether it was started in the
window or with `vein run`. Click a thread to open it, or "Beside" to put it next to the one that is
open. Closing the window leaves the threads running; "Stop" ends one.

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+N | New thread |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous thread |
| Ctrl+Shift+J | Next thread that needs you |
| Ctrl+Shift+R | Review what the thread changed |
| Ctrl+Shift+W | Close the pane; its thread keeps running |
| Ctrl+Shift+C, or Ctrl+C with text selected | Copy |
| Ctrl+Shift+V, or Ctrl+V with text on the clipboard | Paste; several lines ask first |

Everything else goes to the program in the focused pane.

The taskbar button flashes and Windows shows a notification when a thread that you are not looking
at needs you or ends, and when Claude Code or Codex has been done for two seconds. The thread stays
marked in the sidebar until you open it. Vein never answers an agent's question for you.

Limits:

- Clicking a notification does not bring the window forward.
- Programs cannot write to the clipboard through the terminal.
- A thread shown in two windows takes the size of the last one resized.
- A new agent whose first task takes less than ten seconds finishes without a notification.

## Worktrees and reviews

Tick "In its own git worktree" when you start a thread, or use `vein run --worktree NAME`, and the
agent gets a second checkout of the repository on a new branch, `vein/NAME`. Several agents can then
work on one repository without touching each other's files or yours.

- A worktree starts from your last commit. What you have not committed is not in it, and neither are
  files that git ignores, such as `.env` or `node_modules`.
- Worktrees are kept in `%LOCALAPPDATA%\vein\worktrees`.
- "Review" shows everything the thread has changed since it left its branch, committed or not. For a
  thread without a worktree it shows what is not committed in the thread's folder.
- "Commit all" commits what you see. If a file has changed since you looked, nothing is committed and
  you see the new state first.
- "Open pull request" pushes the branch and opens a pull request into the branch that the worktree
  came from. If there is one already, you get its link.
- Removing a thread that has ended also deletes its worktree, together with ignored files in it. If
  that would lose work, Vein asks first. It never deletes a branch and never force-pushes.
- After the server has been stopped, its threads are gone but their worktrees are not.
  `git worktree list` shows them, `vein run --cwd DIR` starts an agent in one, and
  `git worktree remove DIR` deletes one.

## The command line

```text
vein run [--name N] [--cwd DIR] [--cols N] [--rows N] <program> [args...]
vein run --worktree NAME [--base REF] ... <program> [args...]
vein ls [--json]
vein read <id> [--lines N]
vein send <id> <text>
vein keys <id> <key>...
vein wait <id> [--for idle|blocked|exited]... [--timeout SECONDS]
vein diff <id> [--json | --stat]
vein commit <id> -m TEXT [--snapshot ID]
vein push <id>
vein pr <id> [--title T] [--body B] [--draft]
vein kill <id>
vein rm <id> [--force | --keep]
vein server status | stop [--force]
```

```powershell
$id = vein run claude             # starts the server if needed and prints the thread's id
vein wait $id                     # idle or blocked
vein send $id "Fix the failing test"
vein wait $id --timeout 600
vein read $id
```

`blocked` means the agent is asking something. Look with `vein read` and answer with `vein keys`,
for example `vein keys t1 down enter`. `vein send` refuses while an agent is asking, because its Enter
would pick an answer. If a question comes up in the moment before that Enter, the message is dropped
and `vein wait` says `blocked`.

```powershell
$id = vein run --worktree fix-login claude
vein diff $id --stat              # after it has worked for a while
vein commit $id -m "Fix the login"
vein pr $id                       # pushes and prints the link
```

Exit codes: 0 done, 1 failed, 2 bad usage, 3 refused to protect work, 124 wait timed out.

`skills/vein/SKILL.md` teaches an agent to use these commands.

## How it works

- One server process owns every agent. It listens on `127.0.0.1` only, contacts no other host, and
  wants a random token that it keeps in `%LOCALAPPDATA%\vein\server.json`. Set `VEIN_HOME` to use
  another folder.
- Agents get the environment of the server, which Windows starts afresh, plus `VEIN_THREAD` and
  `VEIN_HOME`. Variables that you set in the terminal you call `vein run` from do not reach them. Set
  them for your Windows user, or run the agent through a script that sets them.
- An agent installed as a `.cmd` file cannot be given arguments that contain `" % & | < > ^ !` or a
  line break. Start it without them and use `vein send`.
- Agents live as long as the server. `vein server stop --force`, signing out or restarting Windows
  ends them.
- Claude Code and Codex are recognised by their window title and the last lines of their screen. An
  update to either can change those. Any other program counts as idle after two quiet seconds.

## Test

```powershell
blood check
blood lint
blood test
powershell -ExecutionPolicy Bypass -File scripts\survives-pane.ps1   # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\window-smoke.ps1    # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\worktree-smoke.ps1  # needs vein.exe and git
```

## Credits

The rules that recognise an agent's status were adapted from herdr; see `NOTICE`. Vein is not
affiliated with or endorsed by herdr, T3 Code, Anthropic or OpenAI.
