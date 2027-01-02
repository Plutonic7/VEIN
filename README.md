# Vein

**Run several coding agents side by side on Windows, and see at once which one needs you.**

Vein runs Claude Code, Codex, OpenCode and other agents in a background server, so they keep going when you close
the window. It shows who is working, who is waiting for you and who is done. Each agent can have its own git worktree,
and when it has finished you review the changes, commit them and open the pull request without leaving Vein.

![Vein with two agents next to each other: Codex asks to run the tests, and Claude Code is fixing a bug](docs/screenshots/window.png)

[Download](https://github.com/Plutonic7/VEIN/releases/latest) · [Get started](#get-started) · [Guide](docs/guide.md) · [Build it yourself](#build)

## What it does

### Shows who needs you

A pulse is working, an amber drop needs you, an empty drop is idle and a coffin has ended. An amber question mark means
that an agent ended its answer with a question, a red sign that it has failed, and a half-full drop that it waits for
what it runs in the background. `Ctrl+Shift+J` goes to the next agent that needs you, and the taskbar button flashes when
one that you are not looking at does. "Next", below the agents, shows who has waited longest, with the buttons for the answer,
and Space on an agent shows what it says and lets you write to it without opening it.

- **Spaces** keep projects apart. Each has its own agents and tabs, and says how many agents need you.
- **Tabs and panes** put agents next to each other, and can be dragged to another place. They are there again when you open the
  window. An agent can have a window of its own, for example on a second screen.
- **The whole team at once:** a board by whose move it is, or a lead beside its helpers.
- **Terminals** run any program, not only agents.

### Turns agents into chats

Claude Code, Codex, Antigravity, Grok Build, Cursor and OpenCode can run as a conversation instead of a terminal. You see
the messages, every tool that was used, and the whole request before you allow it. Vein allows things only once, and never
answers for you.

![A chat with Claude Code, which has split a task between three helpers](docs/screenshots/chat.png)

You can also change the agent in the middle of a chat. The conversation, the folder and the worktree stay.

![Choosing another agent to go on with a conversation](docs/screenshots/switch.png)

### Lets agents work together

An agent can start others, give them tasks, ask them things and wait for them. The agent tree shows who leads whom, what
each one is doing and which tasks of the plan still wait for others.

![The agent tree: a lead, three helpers and two tasks that wait for them](docs/screenshots/tree.png)

For a bigger job, start a **team**: you talk to one leader, which proposes who does what and with which model. Nobody starts
before you agree. In a git repository, the leader and the members that change files work in worktrees, where they may edit
without asking. The [guide](docs/guide.md#teams) says what else they may do, and what Vein cannot hold back.

### Takes you from a change to a pull request

Give an agent its own git worktree, and it works on a branch of its own without touching your files or those of the others.
Then review what it changed, commit it, push it and open the pull request.

![Reviewing what an agent changed in its worktree](docs/screenshots/review.png)

### Gives your agents the same setup

Set up a skill, a plugin or an MCP server in Claude Code, Codex or Antigravity, and Vein offers it to the other two. You see
the plan before anything is written, and can take the last sync back.

![The sync box, with what Claude Code, Codex and Antigravity each have](docs/screenshots/sync.png)

### Does it all from the command line too

```powershell
$id = vein run --worktree fix-login claude     # starts an agent in its own worktree
vein ask $id "Fix the failing login test"      # waits, and prints only the answer
vein diff $id --stat                           # what it has changed
vein commit $id -m "Fix the login"
vein pr $id                                    # pushes, and prints the link
```

Agents use the same commands to work with each other. [`skills/vein`](skills/vein/SKILL.md) teaches them how. All
commands are in the [guide](docs/guide.md#the-command-line).

## Get started

You need Windows 11 (x64) and the agents that you want to use, installed and signed in. Worktrees need
[git](https://git-scm.com), and pull requests the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`.

1. Download the zip of the [latest release](https://github.com/Plutonic7/VEIN/releases/latest) and unpack it. Keep
   `vein.exe`, `vein-app.exe` and the `fonts` folder together.
2. Start `vein-app.exe`. The programs are not signed, so Windows may warn you the first time.
3. Press `Ctrl+Shift+N` to start an agent. To use the command line, add the folder to your `PATH`.

The keys to know first:

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+N | New agent |
| Ctrl+Shift+J | Next agent that needs you |
| Ctrl+Shift+D, Ctrl+Shift+S | Split the pane to the right, downwards |
| Ctrl+Shift+R | Review what the agent changed |
| Ctrl+Shift+G | The agent tree |
| Ctrl+Shift+Y | Sync skills, plugins and MCP servers |

The [guide](docs/guide.md#the-window) has the rest.

## Which agents

| Agent | Terminal | Chat | Sync |
| --- | :---: | :---: | :---: |
| Claude Code | ✓ | ✓ | ✓ |
| Codex | ✓ | ✓ | ✓ |
| Antigravity | ✓ | ✓ | ✓ |
| Grok Build | ✓ | ✓ | |
| Cursor | ✓ | ✓ | |
| OpenCode | ✓ | ✓ | |
| Any other program | ✓ | | |

## Good to know

- Vein is young, and so is [Blood](https://github.com/anomalyco/blood), the language it is written in, which is still
  in pre-alpha.
- Chats with Cursor, Grok Build and OpenCode have only been tested with a stand-in that speaks their protocol.
- In a terminal, only Claude Code and Codex are recognised by what they show. Any other program counts as idle after
  two quiet seconds, unless it says itself how it is going.
- Agents live as long as the server. Closing the window does not end them, but signing out or restarting Windows does. Claude Code
  and Codex are then asleep, and go on with their conversation once you press "Wake".
- The server listens on `127.0.0.1` only and contacts no other host. The agents talk to their own providers, as always.
- The window asks GitHub about pull requests only for projects where you have turned that on. It does so through `gh`, with your
  account, and only reads. Opening a pull request also goes through `gh`, when you press that button.

The guide has the limits of each feature, and [how Vein works](docs/guide.md#how-it-works). To change Vein, begin with [the code on one page](docs/code.md).

## Build

1. Install Visual Studio 2026 with the "Desktop development with C++" workload and its
   "C++ Clang tools for Windows" component. Blood uses its `clang` and `lld-link`.
2. Install Blood 0.0.26. Read the installer before you run it:

   ```powershell
   irm https://raw.githubusercontent.com/anomalyco/blood/v0.0.26/tools/install/install.ps1 -OutFile install.ps1
   powershell -ExecutionPolicy Bypass -File install.ps1 -Version 0.0.26
   ```

3. In a new terminal, build both programs and put them, with the `fonts` folder, in one folder on your
   `PATH`. Without that folder the window uses the fonts of Windows:

   ```powershell
   blood build vein.main -o vein.exe
   blood build app.main -o vein-app.exe
   ```

To go to a new version, let your agents finish and close the windows. Then stop the server with `vein server stop`,
which refuses while a thread still runs (`--force` ends them all), replace both programs, and start `vein-app.exe`
again. As long as the old server runs, new windows work with it, but what it does not know is missing: whether an agent
asks you something, has failed or is busy in the background, "Put away", "Rename", teams, and `vein events`.

## Test

```powershell
blood check
blood lint
blood test
powershell -ExecutionPolicy Bypass -File scripts\survives-pane.ps1   # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\window-smoke.ps1    # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\spaces-smoke.ps1    # needs both programs and git
powershell -ExecutionPolicy Bypass -File scripts\find-smoke.ps1      # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\needs-smoke.ps1     # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\messages-smoke.ps1  # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\arrange-smoke.ps1   # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\drag-smoke.ps1      # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\board-smoke.ps1     # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\second-smoke.ps1    # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\review-smoke.ps1    # needs both programs and git
powershell -ExecutionPolicy Bypass -File scripts\after-smoke.ps1     # needs both programs and git
powershell -ExecutionPolicy Bypass -File scripts\start-smoke.ps1     # needs both programs and git
powershell -ExecutionPolicy Bypass -File scripts\worktree-smoke.ps1  # needs vein.exe and git
powershell -ExecutionPolicy Bypass -File scripts\chat-smoke.ps1      # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\sync-smoke.ps1      # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\plan-smoke.ps1      # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\team-smoke.ps1      # needs vein.exe and git
```

## Credits

The rules that recognise an agent's status were adapted from herdr; see `NOTICE`. Vein is not
affiliated with or endorsed by herdr, T3 Code or the makers of the agents.

The window uses IBM Plex Sans, Mono and Serif, copyright IBM Corp., under the SIL Open Font License 1.1.
Their files in `fonts` are unchanged and come with their licences. `Vein.ttf` and `vein.ico` there are
Vein's own logo, made by `docs/design/logos/chosen/make.py`. `VeinSigns.ttf` has Vein's own signs, made from
the drawings in `docs/design/icons-and-panes` by the script there.

The logos in `fonts/agents.png` are marks of their owners and only say which agent runs. They come from
Lobe Icons, under the MIT License; see `NOTICE`.

The pictures show a made-up project, with scripted stand-ins in place of the real agents.
