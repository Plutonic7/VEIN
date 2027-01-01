# Vein

Vein runs coding agents such as Claude Code, Codex and OpenCode in terminals that keep going when
you close the window you started them from. It shows which ones are working, which are waiting for
you and which are done, and lets agents start and message each other. An agent can work in its own
git worktree, and you can review, commit and publish what it did. Claude Code, Codex, Antigravity,
Grok Build, Cursor and OpenCode can also run as a conversation in the window, without a terminal. The design is in `docs/superpowers/specs/`.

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

3. In a new terminal, build both programs and put them, with the `fonts` folder, in one folder on your
   `PATH`. Without that folder the window uses the fonts of Windows:

   ```powershell
   blood build vein.main -o vein.exe
   blood build app.main -o vein-app.exe
   ```

To go to a new version, let your agents finish and close the windows. Then stop the server with `vein server stop`,
which refuses while a thread still runs (`--force` ends them all), replace both programs, and start `vein-app.exe`
again. As long as the old server runs, new windows work with it, but what it does not know is missing: whether an agent
asks you something, has failed or is busy in the background, "Put away", "Rename", and `vein events`.

For worktrees you also need [git](https://git-scm.com), and for pull requests the
[GitHub CLI](https://cli.github.com), signed in with `gh auth login`.

## The window

Start `vein-app.exe`. On the left you choose a space, and below it are the agents of that space, whether they were
started in the window or with `vein run`. The plus beside them starts a new one. The sign before its name says how it is
going, and wherever one sign stands for several agents, it is the first of these that one of them has:

- A full amber drop with an exclamation mark needs you: the agent waits for your answer and cannot go on.
- An amber question mark asks you something. The agent is done, but its last answer ended with a question.
- A red drop with a slash has failed: an error stopped the turn. A red coffin with a slash has ended with an error.
- A pulse is working.
- A grey drop that is half full is busy in the background: the agent waits for what it has started.
- An empty drop is idle.
- A coffin has ended.

A red star means that something has happened in it since you last looked. At the right is the logo of its agent. The
name is white if the agent is open in a tab. Rest the pointer on it to read its whole name if that is cut, its folder,
whether it is a terminal or a chat, and how it is going and why, such as "Asks you something: Shall I delete the old
tests?". Click a thread to show it in its tab, or the button that appears in place of the logo to put it next to what is
shown. Closing the window leaves the threads running; "Stop thread…" in the menu of an agent or a pane ends one.

"Stop thread…" asks first. The thread then goes on for 6 seconds, with a red stop sign, a square in a circle, in place
of its own. Its words still say if it needs you, asks you something or has failed. Until then you can use it as before,
and "Undo" in the line at the bottom keeps it running, as does "Undo stopping" in its menu or in the field that finds
things. "Stop now" does not wait. If you close the window in these seconds, the thread is stopped at once, unless you
hold down "Undo" at that moment. If the window crashes, the thread runs on. If the window loses its server, the thread
runs on too, and is stopped only if the same server answers again while the window is open.

Below the agents, in every space, "Next" shows who of all agents has waited longest for you: its name, for how long, and
what it asks. Those that cannot go on without you come first, then those that asked you something at the end of an
answer. It stays until that agent waits no more, also if another one begins to wait, and then shows the next one. If the
whole question has room there, in two lines and with no more than three short buttons, you can answer it at once. The
buttons take nothing for the first half second, so that no click or key that was meant for one question answers another.
"Go there" opens the agent in its space, or the box of an agent from another tool in the agent tree. If nobody waits, the
list has all the room. In a window that is less than 420 points high, "Next" is one line without the question.

A space is a project: the folder of a git repository, together with all its worktrees, or a folder without git. An agent
goes to the space of the folder that it works in, and one that another agent started in the same folder to the space of
that agent. The space comes by itself with its first agent, or with the plus beside "Spaces". At its right it says how
many agents need you, or else how many ask you something, have failed or are working. Each space has its own tabs, which
are there again when you come back to it. The cross takes a space without agents off the list and does not touch the
folder. "Move to space…" in the menu of an agent or a pane puts an agent, with those that it started, into another space.
Its folder stays the same.

The agents of a space stand below the folder that they were started in: the main folder first, then each worktree of the
repository, whether Vein made it or you did. One that was started deeper inside stands below the whole checkout. If all
of them are in the main folder, no folder is shown. Click a folder to close it. It then has the number of its agents
that are not shown, and one that needs you, asks you something, has failed, has news or has the focus still is. The plus
that appears at a folder starts a new agent there.

The top row has the tabs of the space that is shown. A tab has one agent, or several next to each other. It shows the
name, the sign of the agent in it that matters most, and a red star if there is news. While another tab is shown, one in
which an agent needs you is amber. Rest the pointer on a tab to read what its sign leaves open. If there are more tabs
than fit, scroll them with the wheel or with the arrow at each end.

An agent that is not open goes into the empty pane that has the focus when you click it in the list or start it, or else
into a new tab at the right. The plus after the tabs makes an empty tab. A subagent that you open goes next to its
agent. An agent is in one tab at most, and it can be in none: one that was started with `vein run` or by another agent
only appears in the list until you click it. A space that you have never opened begins with the agent that most needs
you.

The cross on a tab closes it, and so does the middle mouse button. Its agents keep running, in no tab, and a click in the
list opens them again. When the last tab is closed, Vein says that nothing is open and offers a new thread.
If a thread in any space needs you, it says that instead, and "Open next" opens it.

A tab is called by its agents until you give it a name: press twice on it, or F2 when it has the keyboard. Enter takes the
name, and Escape leaves the old one. Without a name it is called by its agents again.

To give an agent another name, choose "Rename" in its menu or in that of its pane, or "Rename agent" in the field that
finds things. You type the name in the list, in the agent's row, or in a box if it has no row there at that moment.
Enter or a press elsewhere takes the name, and Escape leaves the old one. It is one line of at most 80 characters, and
without one the agent is called by its program. All windows and `vein ls` have the new name. For `vein` and for other
agents nothing changes, because they know an agent by its id, such as `t2`. A server older than 0.18.0 cannot rename,
and then "Rename" is not there.

An agent that has started others has an arrow, with the number of those that run below it. The arrow shows them: threads
in the same folder, subagents of Claude Code, and one line for the subagents that have finished. One that needs you,
asks you something, has failed, has news or has the focus is shown in any case. A thread in another folder stands below
its own folder, and the agent tree says who started it.

The window has no title bar. Its top row has minimize, maximize and close at the right, and wherever the row is free you
can drag the window, or press twice to make it as large as the screen and back. Alt+Space opens the menu of Windows
for it.

The "…" menu of a pane has all that you can do with it, and the keys for that. What cannot be done now is paler there, and
says why when the pointer rests on it. A pane that is alone in its tab has no header, because the tab has its name and its
sign. Its menu is in the top row, beside minimize. Panes next to each other have a header each. The one with the focus shows
its menu there, and the others when the pointer is over them, together with buttons to review the thread, to show only that
pane and to close it.

Beside the name, the header of an agent says what it does, such as "working 4 min", "needs you 2 min", "failed" or "idle".
"Done" means that it has answered and you have not looked yet; once its pane has the focus and Vein is in front, it is idle.
In a narrow header the time goes first, then the words get shorter, and then only the sign is left. The line below the header
has the colour of the state: amber needs you or asks you something, red has failed, light is working, and the others are grey.
That of an idle agent is open in the middle. A program that is no agent has no line, and words only if it needs you, has failed
or has ended.

A right click opens a menu for what is under the pointer: an agent in the list or in the tree, a tab, a folder, a space, the
header of a pane, or the text in a terminal. It chooses nothing. What you see and where you type stay as they are until you
choose an entry, and a thin line shows what the menu is for. If that goes while the menu is open, the menu closes. A program
that asked for the mouse gets the right click itself; hold Shift for the menu. In a terminal the menu copies what is
selected, pastes, and opens or copies the link under the pointer. "Close the other tabs" ends no agent, and one Ctrl+Shift+U
brings all of them back to their places, while the tab that you see stays. Shift+F10 and the menu key open the menu of what
has the keyboard. Up and down go from one entry to the next, Enter does it, and Escape closes the menu. A program that asked
for every key gets Shift+F10 itself.

The menus of an agent, a folder and a space also open the folder: "Show in Explorer", "Open in" your editor, and "Open
PowerShell here", which starts PowerShell as a thread of Vein in a tab. "Copy path" copies where the folder is, and "Copy
branch" the branch that git names at that moment. In the menus of a pane and a tab they are behind "Folder…", and in that
of an agent too while it has "Put away". Vein opens a folder only if it is there and on this computer, and otherwise says
why not. If the disk or git takes longer than five seconds to answer, nothing is opened or copied. PowerShell opens in the
space that the agent is in. Explorer reads some names as something else, for example those with a comma, so Vein does not
give it those.

"Put away" is in the menus of an agent, a pane and a tab, and in the field that finds things, while the agent asks you
something or has failed, and when its program has ended with an error. The agent then has the sign of what is left: idle,
or busy in the background if something that it started still runs. A program has only ended then. The agent is not told,
and can ask or fail again.

"Split to the right" and "Split downwards" make an empty pane, as long as there is room, which offers a new agent and the
threads that are not in this tab. "Move to a tab of its own" takes a pane out again. "Show only this pane" lets one fill the
window for a while. The others keep their places and sizes, and come back when you choose "Show all panes" or go to another
one. Drag the gaps between panes to change the sizes.

Closing a tab or a pane only takes it out of sight, and Ctrl+Shift+U brings it back with its name, its place and its sizes.
It also undoes "Move to a tab of its own". Press it again for what was closed before that: Vein remembers the last 20 of
each space until you close the window, and the tabs that "Close the other tabs" closed count as one of them. "Bring back" is
also in the menu that a press with the right button on the row of tabs opens. An agent that is in another tab or space by
then stays there, and its old place beside the others says so, with "Go there". Agents that have no room in a small window
come back once the window is larger. Empty panes are not remembered, and one that is there stays.

The spaces come back when you open the window again, and so do their tabs, panes and closed folders unless the server was
restarted; the size of the window itself does not.

| Right click on | What the menu offers |
| --- | --- |
| An agent, in the list or in the tree | Open it here, in a new tab or beside the others. Review, put away, rename, its folder, copy its id, move to another space, stop or remove |
| A tab | Rename the tab, split, close it or the others, bring back what was closed. For its agent, if it has only one: review, put away, its folder, move, stop or remove |
| The header of a pane, or its "…" | All that you can do with the pane and its agent, with the keys for it |
| A folder | A new thread there, and what opens or copies the folder |
| A space | What opens or copies the folder, and taking the space off the list |
| The free part of the row of tabs | A new tab, and bringing back what was closed |
| The text in a terminal | Copy, paste, and open or copy the link under the pointer |

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+P | Find an action, a setting or an agent |
| Ctrl+Shift+A | Find an agent |
| Ctrl+Shift+N | New thread in this space |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous tab of this space |
| Ctrl+Shift+T | New tab |
| Ctrl+Shift+U | Bring back the tab or pane of this space that was closed last, and with more presses those before it |
| Ctrl+Alt+Page Down, Ctrl+Alt+Page Up | Next and previous space, if there is more than one |
| Ctrl+Shift+J | Next thread that needs you, first in this space, then in the others. It opens if it is in no tab |
| Ctrl+Shift+R | Review what the thread changed |
| Ctrl+Shift+G | All agents as a tree, and back |
| Ctrl+Shift+Y | Sync skills, MCP servers and plugins |
| Ctrl+Shift+D, Ctrl+Shift+S | Split the pane to the right, downwards |
| Ctrl+Shift+Z | Show only this pane, and all of them again |
| Ctrl+Alt+Left, Ctrl+Alt+Right, Ctrl+Alt+Up, Ctrl+Alt+Down | Go to the pane on that side, or to the tree at the right of the last one |
| Ctrl+Shift+W | Close the pane, and with the last one the tab; the threads keep running |
| Shift+F10, or the menu key | The menu of what has the keyboard |
| Left, right, F2 | On a tab that has the keyboard: the tab beside it, and its name |
| Ctrl++, Ctrl+-, Ctrl+0 | Everything in the window larger, smaller, or its usual size |
| Ctrl+, | Settings |
| Ctrl+Shift+C, or Ctrl+C with text selected | Copy |
| Ctrl+Shift+V, or Ctrl+V with text on the clipboard | Paste; several lines ask first |

Everything else goes to the program in the focused pane. A terminal keeps left, right and F2 as well, so with one of those
in front, use Ctrl+Tab to go to another tab and press twice on a tab to name it. In a chat, the Tab key leads from the
message to the tabs, Enter sends the message, Shift+Enter starts another line, Escape interrupts the agent, and Page Up and
Page Down scroll.

Ctrl+Shift+P opens a field that finds things by a few letters: everything that the menus and the keys do, the settings,
and the agents of all spaces. The words can be in any order, and first letters will do: `cts` finds "Close tab · shop".
Ctrl+Shift+A finds agents only. You can also type their space, folder, branch or kind, or what they work on. Up and down
choose, Enter does it, and Escape takes you back to where you were. While agents are found, Tab shows only those that
need you, then those that ask you something, have failed, work, are busy in the background or are idle. What cannot be
done now is at the end and says why. Before you type, the field shows who needs you and what you chose there last.

The gear above the list opens the settings: the size of everything in the window, the size and the font
of the text in terminals, brighter grey text, what new threads start with, and the editor. Click a size to type a
number. The settings are kept in `settings.json`, in the same folder as Vein's other files, and apply to
the window only: the agents keep their own.

For the editor Vein offers those that it finds: Visual Studio Code, Cursor, Zed, Sublime Text, Notepad++ and Notepad. Until
you choose one it takes the first of them. Notepad++ and Notepad cannot open a folder. "Other" is a program that takes a
path as it is: type its whole path, which ends in `.exe`, and its arguments. `{file}`, `{line}` and `{column}` stand for the
place to show, such as `C:\Tools\gvim.exe +{line} {file}`. For a folder, `{file}` is the folder. A `.cmd` or `.bat` file is
not started, and neither is a program that reads what it gets as a command, such as `cmd.exe` or `powershell.exe`: the name
of a folder could run something there. An editor for the console, such as `vim.exe`, gets no window from Vein, so you would
not see it.

The taskbar button flashes when a thread that you are not looking at needs you or ends, and when Claude
Code, Codex or any chat has been done for two seconds. The thread stays marked in the list, and
in its tab, until you open it. Vein shows no Windows notifications. Vein never answers an agent's question for you.

Limits:

- Programs cannot write to the clipboard through the terminal.
- A thread shown in two windows takes the size of the last one resized. Two windows also share one file for
  the spaces, and the last change counts.
- An agent stays in the space where it was started, even if it goes to work in another folder. You can move it.
- Commands such as `vein ls` do not know of spaces or tabs.
- Vein asks git once, when the window opens or an agent starts, which checkout the agent was started in. If git does not
  answer, the agent stands below the main folder.
- A new agent whose first task takes less than ten seconds finishes without a
  sign.
- In a terminal, only Claude Code tells that it has failed, asks you something or is busy in the background, and only if
  Vein has started it itself, not in a shell. Any other program can say that it has failed or is busy, but no question
  at the end of its answer is noticed. A chat tells all that its agent does, but commands in the background only of
  Claude Code.

## The agent tree

The tree button above the spaces opens a sidebar at the right of the panes with the agents of all spaces. It has a
column for each level: a lead, its helpers beside it, their helpers beside those. Agents on their own come last. Click
a box to open its agent in its space; the sidebar stays. A subagent of Claude Code opens as a conversation that you can follow but not
write to.

A box has the name of its agent and what it does and since when, or for one with helpers how many are
done. In wide boxes there is also what it was asked, what came of it once it rests or has finished, or
what it wants to know from you, or why it failed. The lower part of the sidebar says more about the box
under the pointer. Boxes stay where they are when an agent only changes what it does.

- The sign at the right of a lead hides its helpers. Its box then stands for all of them, and says so if one of them
  needs you, asks you something or has failed. An idle thread is not counted as done, because it can go on.
- More than two helpers of one lead that have finished are one box, "3 done". Click it to see them.
- Agents that another tool started have nothing to open. When Vein has not heard of one for five minutes while it
  worked or waited, its box says how long ago it did, and it no longer counts as working.
- Tasks of a plan that nobody does yet have a dashed edge and say what they wait for. An agent that does one shows it
  as its task.

Drag the left edge of the sidebar to make it wider, or give it all the room of the panes with the sign in its head. It
gets narrower when the panes need the room, and in a small window it lies over them until you open an agent or choose a
space.
`Ctrl+Alt+Right` from the last pane brings the keyboard there, and `Ctrl+Alt+Left` or `Esc` back. `Esc` first closes
what is open in the lower part, and then makes the sidebar small.

"By turn" in the head of the sidebar arranges the same agents by whose turn it is, and "Tree" goes back to the boxes:

- "Needs you" has those that need you, ask you something, have failed or have ended with an error, unless you have put
  that away. Who has waited longest is the first.
- "Finished" has those that are done and that you have not looked at since, "Working" those that work or are busy in the
  background, and "Idle" the others. There the last one to begin with that is the first.

Each row says where the agent is and for how long it waits, and in one line what it asks, why it failed, how its last answer
ends or what it works on. Click it to open the agent, or click it with the right button for its menu. With the keyboard, the
arrows go from row to row and `Enter` opens the agent. Agents from other tools are there too, but no subagents. The last line,
such as "3 ended", shows those that have ended. "This space" leaves out the agents of all other spaces. Vein remembers both
switches. While the pointer is over the list or a row has the keyboard, the rows keep their places for up to five seconds after
something has changed, and only their signs and words change at once.

A red line joins two agents that have sent each other something in the last minute. The lower part of the sidebar has
a button for all messages of an agent with another one. They come from `vein send` inside a thread, and from Claude
Code's own `SendMessage`; what you type yourself is not among them. The server keeps the last 500 in memory and
writes none to disk.

"2 need you" opens a list of all agents that wait for you, the one that has waited longest first, each with its whole
question and buttons for the answer. Above each question stands where it comes from and for how long, such as "shop /
cart-fix · t7 · waits 4 min": the project, the branch if Vein made the worktree or else the folder in the project, and
the id. Rest the pointer on it for the whole folder that the agent was started in. An agent that another tool started
has the name of its program in place of an id. An answer counts once the list has been the same for half a second, so
that a click never lands on a question that has just come up. For Claude Code and Codex in a terminal, Vein reads the
question from the screen. It offers buttons only when it is certain that all of the question is there, and presses the
key only while that very question is still on the screen. It offers none while the program has not reacted to a key
that was typed before, by you or by Vein, or has not drawn the question again after the terminal got another size; the
list says so then. A request for permission can only be allowed once or declined here. Everything else, such as "don't
ask again", a change to files by Codex, or a question that does not fit on the screen, is answered in the terminal
itself.

To hear of subagents and commands in the background, of what an agent was asked, of what it said at the end and of
errors, Vein starts Claude Code with `--settings` and a file of hooks in Vein's own folder. They run `vein hook`
in the background when you send a prompt, when a turn ends or fails, when a subagent starts or ends, and after
Claude Code has used its tools for starting and writing to agents. Claude Code does not wait for them, and they add
nothing to what the model reads. The server keeps the start of a prompt, at most 200 characters, and what was said
last in memory only. It keeps a message from `vein ask` or `vein send` there until Claude Code has told of it or rests,
and the last one of each thread until the next one comes. The last 500 between agents stay too, with at most 4000
characters each. Your own settings and hooks keep working, and starting a thread changes none of them. Only `vein sync`
does, for what you say yes to.

- If you give `--settings` yourself, Vein adds nothing, and the box says that subagents are not shown. Then nothing
  tells either that the agent has failed, asks you something or is busy in the background.
  The same goes for threads from before this version, and where an administrator has forbidden hooks
  none appear either.
- The hooks need Claude Code 2.1.139 or later, the first that starts a hook with arguments. One before 2.1.78 does not
  know the hook for errors and ignores the whole file because of it, so nothing at all is told there. `claude --version`
  says which one you have.
- Subagents of other agents in a terminal are not shown. Neither is the one with which Claude Code reads
  web pages, because it does not announce itself.
- Agents that talk through files or other programs have no line.
- If you stop a turn, a subagent that ended with it may show as working until the next turn is over.
- In a terminal, only Claude Code tells what it was asked and what it said. Of other agents Vein knows what
  `vein send` and `vein ask` sent them. A chat has both for every agent.

### Agents from other tools

`vein report` puts agents that Vein did not start into the tree, so that a script or another tool can show
what its own agents do. The first word is a key that you choose for the agent. Report again with the same
key whenever something changes; what you leave out stays as it was.

```powershell
vein report build --name "Build" --agent codex --status working --task "Make the tests pass"
vein report build --to t3 "The tests pass"       # shown as a message, but not delivered to t3
vein report build --status idle --result "42 tests pass"
vein report build --gone                         # takes it out of the tree
```

- The status is `working`, `blocked`, `idle` or `exited`. A new agent without one counts as idle, because
  nobody has said that it works. A new task, or going back to work, clears the old result.
- `--parent` takes the id of a thread or the key of another agent, also one that is reported later. Without
  it, a new agent hangs below the thread that the command runs in, if there is one.
- `vein report --lines` reads one report as JSON from each line of stdin until it ends, over one connection.
  The fields are `key`, `name`, `agent`, `parent`, `status`, `task`, `result`, `to`, `text` and `gone`, and a
  status has a capital letter there: `{"key":"build","status":"Working"}`. A line that makes no sense is
  named by its number on stderr. The others are still taken, and the exit code is 1.
- Vein only shows these agents. It cannot open, stop or write to them, and it takes the word of whoever
  reports.
- There is room for 500. After that, the one that ended and was silent longest makes room for a new one,
  and if none has ended, new ones are refused.
- `vein report` starts no server. The agents are gone when the server stops.

## Plans

An agent that leads others can give Vein its tasks and say what each one waits for. Vein starts nothing and
hands out nothing. It keeps the list, works out what can be begun, and wakes the lead once when a group of
tasks is over, so that the lead does not have to ask each helper again and again.

```text
> vein plan set plan.txt          # or from stdin
login: Fix the login
tests: Write tests for it
> vein plan start login --by t2
> vein plan done login "The token is refreshed now"
tests: Write tests for it
> vein plan wait login tests
login: done. The token is refreshed now
tests: done. 12 tests
```

`plan.txt` has one task on each line, and `#` starts a line that is skipped:

```text
login: Fix the login
tests: Write tests for it
review after login tests: Review both
```

- A plan belongs to the thread that set it. A helper that was started from there needs no id: it says
  `vein plan done login`, and Vein takes the plan of the nearest agent above it that has one. `--lead ID`
  names another.
- `vein plan set` again changes the plan. Tasks that are still in it stay as far as they are.
- `set` and `done` print only what can be begun now, and `wait` only what is over. `wait` ends with 0 if
  all of it is done, 1 if something failed or can never begin, and 124 when the time of `--timeout` ran out.
  With `--any` it ends at the first task that is over.
- A task whose agent ends before it is done has failed. The end of a turn means nothing. What waits for a
  failed task cannot begin until that is begun again or taken out.
- A result is what the agent says about its work. Vein does not check it.
- Plans are only in memory: they end with the server, or when the thread that leads is removed.

The window shows the plan of a lead beside the agents: its tasks in an order in which they can be done, who
does each, what it waits for and what came of it. Click an agent there to open it. You cannot change the plan there.
`vein guide` tells an agent in a few lines how to lead others this way.

## Chats

Choose "Chat" when you start an agent, or use `vein run --chat`. The window then shows the messages,
what each tool was given and said, and a card with buttons when the agent asks for something.
Everything else about a thread stays the same: it keeps running when you close the window, it can have
its own worktree, and other agents can write to it.

| Agent | Program | Sign in with |
|---|---|---|
| Claude Code | `claude` | `claude` |
| Codex | `codex` | `codex login` |
| Antigravity | `agy` | `agy login` |
| Grok Build | `grok` | `grok login` |
| Cursor | `cursor-agent`, under "Other command" | `cursor-agent login` |
| OpenCode | `opencode` | `opencode auth login` |

Cursor, Grok Build and OpenCode have only been tested with a stand-in that speaks their protocol.

- The agent uses the login and the settings of its own command line. Vein passes no approval mode,
  sandbox or model; give them as arguments if you want others.
- Vein shows the whole request before you allow it. Characters that you would not see, or that could
  hide others, are written out, such as `␛` or `\u{200b}`. If it is over 64,000 bytes, the card says how much
  is missing, and from an agent other than Claude Code and Codex it can only be declined. One that is too
  long to be shown is refused. A click in the half second after a question
  appears does nothing, so that a double click cannot allow the next one.
- Vein only ever allows something once. An agent that offers no way to do that can only be told no.
  Codex keeps extra permissions for one turn, and the button says so. The conversation notes what you
  allowed or declined.
- A question stands where you write your messages. What you had typed is there again after you answer.
- Claude Code does not ask here whether you trust the folder. Its settings and hooks run at once.
  Antigravity does not ask either, and may change files in the folder without asking, depending on its
  settings.
- A message that you send while the agent works waits until it is done. Interrupting the agent drops
  the messages that wait, and the conversation says so.
- The text is plain: no bold, no links to click, and no selecting with the mouse. The button beside a message
  copies all of it. It shows when the pointer is there.
- A conversation is kept as long as the server runs and its thread is there.

### Going on with another agent

The button with the agent's name beside the message lets a chat go on with another agent, and so does
`vein switch t1 codex`. The thread, its folder, its worktree and the conversation stay. It works while the agent is
idle, and only in chats: a terminal has no conversation that could go along. The menu offers Grok Build and
not Cursor, for which there is `vein switch t1 cursor-agent`.

- The new agent starts first. The old one only ends once the new one is ready, and stays if that does
  not happen within a minute. The conversation then says why.
- What the old agent still does in the background ends with it. If Vein knows of subagents at work, the menu
  says how many, and `vein switch` refuses without `--force`. It does not count commands in the background there.
  If you allow the old agent something while the new one starts, the old one stays.
- The new agent gets the conversation with your next message, so what was said before goes to its provider then.
  That is what everyone said, and for each tool its title and how it ended, but not what it printed. Of
  more than 60,000 bytes it gets your first message and the newest part, and is told that the rest is missing.
- What you allowed one agent does not count for the next one, which asks for itself.
- Going back starts a new session, which gets the conversation too. The arguments that you started the
  thread with were for the first agent and are not used again.
- A command such as `/review` only works from the second message on, because the conversation stands before
  the first one.

## One setup for all agents

`vein sync` gives Claude Code, Codex and Antigravity the same skills, plugins and MCP servers. Set
something up in one of them, run it, and it offers the rest:

```
> vein sync
  new       tidy (skill)             Claude Code -> Codex and Antigravity
  new       superpowers (plugin)     Claude Code -> Antigravity
            brings skills, hooks that run by themselves
  changed   blender (MCP)            Codex -> Claude Code, Antigravity
  conflict  notes (MCP)              differs in Claude Code, Codex
```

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
vein events [--agent ID]... [--kind state|question|message|end]...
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
vein report <key> [--name N] [--agent A] [--parent ID] [--status working|blocked|idle|exited]
            [--task T] [--result R]
vein report <key> --to <id> <text>
vein report <key> --gone
vein report --lines
vein server status | stop [--force]
```

```powershell
$id = vein run claude             # starts the server if needed and prints the thread's id
vein ask $id "Fix the failing test" --timeout 600
```

`vein ask` waits until the agent is ready, sends the text, waits, and prints only the answer. That saves
an agent that asks another one two commands and most of the text it would have to read. Claude Code tells
Vein its answer through a hook, and a chat has it anyway. From other programs you get what they printed
after the message, which can include parts of their screen such as the line where you type. If the screen can
also show what was said to someone else since, such as after a turn that a person has stopped, `vein ask`
prints no answer, says so and ends with code 1. One case it cannot see: if several messages reach Claude Code during
one turn, and it answers some of them there and a later one after it, all of them get the later answer.

`vein ask t1` without a text prints what the agent said last. When an error stops the turn, that is the answer, with
code 0, and `vein ls` says that the agent has failed. Questions that several callers ask one agent are taken one after
the other.

What you have typed in a terminal and not sent yet stays in front of a message that comes from `vein ask` or `vein send`,
and goes to the agent with it.

If the agent asks something, `vein ask` prints the question and ends with code 4. If the question has an id,
as it does in a chat, and for Claude Code and Codex in a terminal when Vein can read all of it, answer with
`vein answer`, for example `vein answer t1 s3f09c2a7b815 allow`. That is refused if the question has changed
or was answered before. Otherwise use `vein keys`, for example `vein keys t1 down enter`. Wait on with
`vein ask t1`. `vein send`, `vein wait` and
`vein read` do the steps one by one. `vein send` refuses while an agent is asking, because its Enter
would pick an answer. If a question comes up in the moment before that Enter, the message is dropped
and `vein wait` says `blocked`.

```powershell
$id = vein run --worktree fix-login claude
vein diff $id --stat              # names the files it has changed
vein diff $id src/login.ts        # the patch of one file or folder; without a name, of all
vein commit $id -m "Fix the login"
vein pr $id                       # pushes and prints the link
```

```powershell
$id = vein run --chat codex
vein ask $id "Run the tests"      # code 4: a question, its id and what can be answered
vein answer $id q1 allow
vein ask $id                      # waits for the answer
```

`vein events` prints a line of JSON for each thing that happens: an agent has another state, asks something,
sends a message or is removed. It begins with the state of every agent and goes on until you stop it or the server
ends, which is code 1. This beeps and says who asks whenever an agent waits for a decision, or ends its answer with a question:

```powershell
vein events --kind question --kind state | ForEach-Object {
    $e = $_ | ConvertFrom-Json
    $asked = if ($e.kind -eq 'question') { $e.title } elseif ($e.detail -eq 'asks') { $e.why }
    if ($asked) {
        [console]::Beep(880, 200)
        "$($e.name) asks: $asked"
    }
}
```

Exit codes: 0 done, 1 failed, 2 bad usage, 3 refused to protect work, 4 the agent that was asked has a
question itself, 124 the time ran out.

`vein help COMMAND` says more about one command. Inside a thread, `vein ls` marks which thread you are in, which
ones you started, and who started the others. At the end of a line it says if an agent has failed, asks you
something or is busy in the background.

A message that an agent sends with `vein send` or `vein ask` begins with a line that says which thread it comes
from, that this is not the user, and how to reply. Programs that are no agents, and texts that start with `/`,
get only the text. The line helps honest agents. It is no protection, because a program can type anything.

`skills/vein/SKILL.md` teaches an agent all this in about 650 words. Copy the folder `skills/vein` to
`~/.claude/skills`, and `vein sync` offers it to Codex and Antigravity.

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
- A chat is `claude -p` with JSON over its pipes, `codex app-server`, or for the other agents the
  [Agent Client Protocol](https://agentclientprotocol.com), version 1. These can change with an update. What Vein does not understand it leaves out, and a request that it cannot show it refuses.
- In terminals, Claude Code and Codex are recognised by their window title and the last lines of their screen. An
  update to either can change those. Claude Code also tells through its hooks when a turn begins and ends. A program
  can say itself how it is going, with the Program Status Protocol (OSC 7501), and is believed. Any other counts as
  idle after two quiet seconds.

## Test

```powershell
blood check
blood lint
blood test
powershell -ExecutionPolicy Bypass -File scripts\survives-pane.ps1   # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\window-smoke.ps1    # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\spaces-smoke.ps1    # needs both programs and git
powershell -ExecutionPolicy Bypass -File scripts\find-smoke.ps1      # needs both programs
powershell -ExecutionPolicy Bypass -File scripts\worktree-smoke.ps1  # needs vein.exe and git
powershell -ExecutionPolicy Bypass -File scripts\chat-smoke.ps1      # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\sync-smoke.ps1      # needs vein.exe
powershell -ExecutionPolicy Bypass -File scripts\plan-smoke.ps1      # needs vein.exe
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
