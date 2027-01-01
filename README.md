# Vein

**Run several coding agents side by side on Windows, and see at once which one needs you.**

Vein runs Claude Code, Codex, OpenCode and other agents in a background server, so they keep going when you close
the window. It shows who is working, who is waiting for you and who is done. Each agent can have its own git worktree,
and when it has finished you review the changes, commit them and open the pull request without leaving Vein.

![Vein with two agents next to each other: Codex asks to run the tests, and Claude Code is fixing a bug](docs/screenshots/window.png)

[Download](https://github.com/Plutonic7/VEIN/releases/latest) · [Get started](#get-started) · [Guide](docs/guide.md) · [Build it yourself](#build)

## What it does

### Shows who needs you

A pulse is working, an amber drop needs you, an empty drop is idle and a coffin has ended. `Ctrl+Shift+J` goes to
the next agent that is waiting, and the taskbar button flashes when one that you are not looking at needs you.

- **Spaces** keep projects apart. Each has its own agents and tabs, and says how many agents need you.
- **Tabs and panes** put agents next to each other. They are there again when you open the window.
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

It asks about everything that is new, gone or different on both sides, then once more before it writes.
`vein sync --show` only shows this, `--yes` only passes on changes to what is shared already, and
`--undo` takes back the last sync, except for what has changed since. `--again` also asks about what you
kept out of some agents before. It needs no server, and only looks
at your own setup, not at that of a project.

The window has the same behind the sign with two arrows, above the list of threads, or Ctrl+Shift+Y. The
number beside the sign says how many things differ. The box lists every skill, MCP server and plugin with
what Claude Code, Codex and Antigravity have of it. "Sync" asks about what differs, shows the changes, and
writes them when you press "Write". "Later" leaves something as it is and asks again next time. If you
close the box or the window while it is writing, it goes on. "Undo it" takes back the last sync.

- Skills are copied to `~/.claude/skills` and to `~/.agents/skills`, which Codex and Antigravity read.
  Once you say yes, Vein adds that folder to Antigravity's `skills.json`, and `--undo` leaves it there. A
  skill that is a link to another folder can become a real copy. What the link points to stays as it is.
- A skill that is a git clone is shared without its history, and Vein never replaces or removes the clone
  itself. Bring that up to date with git.
- Each agent installs plugins itself, from the same marketplace. Vein never agrees to a command that a
  marketplace wants to run. Claude Code and Codex then update a plugin on their own. Antigravity gets a
  copy, which Vein brings up to date. It asks first if that copy was changed or is not from Vein, and
  `--undo` leaves a changed one alone. Vein names the parts of a plugin that Antigravity does not use.
- Plugins that come with an agent or an account are left out, and so are those of one project. A plugin
  from a marketplace on your own computer, or from one branch of a repository, only goes to Antigravity.
  `--undo` removes a plugin again, but not its marketplace. What you entered in the settings of a plugin,
  such as a key, is not carried over.
- Servers of Claude Code are changed with its own command, which does not work inside one of its
  sessions. Run `vein sync` in a terminal of its own for those. After a change, Claude Code may ask you
  to sign in to a remote server again.
- A server that an agent cannot take as it is, for example because it fills in no variables, is left out
  there, and the plan says why.
- If a key is written into a server, it is copied with it. The plan shows its name and never its value.
- What only one agent knows, such as a timeout or that a server is off, stays as it is there. The plan
  names it, because the server is on and without that setting in the others.
- An agent that was away, or whose settings could not be read, is asked about when it is back if it still
  has another version.
- Only `~/.claude/skills` and `~/.agents/skills` are compared. A skill that is only in `~/.codex/skills`, or
  a real folder in Antigravity's own folder, is not noticed.
- Claude Code's command drops settings that it does not know, so they do not come back with `--undo` either.
- If a sync or an undo is stopped halfway, the next `vein sync` asks what to do about it before anything else.
- The old and the new version of everything are kept for the last 20 syncs in `sync` in Vein's own
  folder. With servers, that includes the keys written into them.

## Worktrees and reviews

Tick "In its own git worktree" when you start a thread, or use `vein run --worktree NAME`, and the
agent gets a second checkout of the repository on a new branch, `vein/NAME`. Several agents can then
work on one repository without touching each other's files or yours.

- A worktree starts from your last commit. What you have not committed is not in it, and neither are
  files that git ignores, such as `.env` or `node_modules`.
- Worktrees are kept in `%LOCALAPPDATA%\vein\worktrees`.
- "Review" shows everything the thread has changed since it left its branch, committed or not. For a
  thread without a worktree it shows what is not committed in the thread's folder.
- "Commit" commits everything you see. If a file has changed since you looked, nothing is committed and
  you see the new state first.
- A file that git cannot add, such as one that a program has locked or one called `nul`, is marked
  "left out" with git's reason. The other files can still be reviewed and committed.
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
vein run --chat ... claude|codex|agy|grok|cursor-agent|opencode [args...]
vein ls [--json]
vein read <id> [--lines N]
vein ask <id> [<text>] [--timeout SECONDS]
vein send <id> <text>
vein keys <id> <key>...
vein answer <id> <question> <answer>...
vein interrupt <id>
vein switch <id> <agent> [--force]
vein wait <id> [--for idle|blocked|exited]... [--timeout SECONDS]
vein diff <id> [--json | --stat | FILE...]
vein sync [--show [--json] | --again | --yes | --undo]
vein commit <id> -m TEXT [--snapshot ID]
vein push <id>
vein pr <id> [--title T] [--body B] [--draft]
vein kill <id>
vein rm <id> [--force | --keep]
vein plan set [FILE]
vein plan [show] [--json]
vein plan start TASK [--by ID]
vein plan done TASK [RESULT]
vein plan fail TASK [REASON]
vein plan wait [TASK...] [--any] [--timeout SECONDS]
vein plan drop
vein guide
vein team presets
vein team new [--preset NAME] [--cwd DIR] [--name JOB] [--chat] [--notes FILE]
vein team decide <id> <proposal> yes [--model NAME=AGENT/MODEL]...
vein team decide <id> <proposal> no [WHY]
vein team propose [FILE] [--timeout SECONDS]
vein team start NAME [TEXT]
vein team wait [--timeout SECONDS]
vein team report TEXT
vein team stop NAME
vein team end <id>
vein team show [<id>] [--json]
vein team brief
vein report <key> [--name N] [--agent A] [--parent ID] [--status working|blocked|idle|exited]
            [--task T] [--result R]
vein report <key> --to <id> <text>
vein report <key> --gone
vein report --lines
vein server status | stop [--force]
```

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

> [!NOTE]
> The pictures show the current code. Version 0.9.1 does not have spaces, tabs, plans or the sync box in the window yet,
> and its agent tree looks different. To get those now, [build Vein yourself](#build).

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
  two quiet seconds.
- Agents live as long as the server. Closing the window does not end them, but signing out or restarting Windows does.
- The server listens on `127.0.0.1` only and contacts no other host. The agents talk to their own providers, as always.

The guide has the limits of each feature, and [how Vein works](docs/guide.md#how-it-works).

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

## Test

```powershell
blood check
blood lint
blood test
powershell -ExecutionPolicy Bypass -File scripts\survives-pane.ps1   # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\window-smoke.ps1    # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\spaces-smoke.ps1    # needs both programs and git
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
