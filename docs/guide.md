# Using Vein

Everything that Vein does, in detail, with its limits. For a short tour with pictures and how to get it, see the
[README](../README.md).

- [The window](#the-window)
- [The right edge](#the-right-edge)
- [The agent tree](#the-agent-tree)
- [Plans](#plans)
- [Teams](#teams)
- [Chats](#chats)
- [One setup for all agents](#one-setup-for-all-agents)
- [Worktrees and reviews](#worktrees-and-reviews)
- [The command line](#the-command-line)
- [How it works](#how-it-works)

## The window

Start `vein-app.exe`. On the left you choose a space, and below it are the agents of that space, whether they were
started in the window or with `vein run`. The plus beside them starts a new one. The sign before its name says how it is
going, and wherever one sign stands for several agents, it is the first of these that one of them has:

- A full amber drop with an exclamation mark needs you: the agent waits for your answer and cannot go on.
- An amber question mark asks you something. The agent is done, but its last answer ended with a question.
- A red drop with a slash has failed: an error stopped the turn. A red coffin with a slash has ended with an error.
- A pulse is working.
- A grey drop that is half full is busy in the background: the agent waits for what it has started.
- A grey speech bubble rests too, but messages wait for it that are paused. "Go on" in its conversation sends them.
- An empty drop is idle.
- A moon is [asleep](#after-a-restart): the agent ran until the server ended.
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
whole question has room there, in five lines (two in a window that is less than 640 points high) and with no more than
three short buttons, you can answer it at once. The buttons take nothing for the first half second, so that no click or
key that was meant for one question answers another. If an answer is not taken, it says why. "Go there" opens the agent
in its space, or the box of an agent from another tool in the agent tree. For one that asked you something at the end of its
answer, "Answer" opens a card where you can write to it. If nobody waits, the list has all the room. In
a window that is less than 420 points high, "Next" is one line without the question.

To look at an agent without opening it, press Space on its row in the list, in the agent tree or in "By turn", or choose
"Peek" in its menu or in the field that finds things. A card opens beside the row. It shows what the agent asks, with the
buttons for the answer, or else the last answer of a chat or the last 12 lines of a terminal. While it is open, Vein asks for
them again at most once a second. Looking changes nothing for the agent, and the star of a new answer stays.

Below that you can write to it: Enter sends, Shift+Enter begins a new line. The text arrives as one from `vein send` does.
While the agent works, it reads it when it is ready. The card stays open and says "Sent". A text that was not sent is there
when you open the card again, [also after the server was lost](#what-you-have-written-and-not-sent). While an agent asks you something with
choices, nothing that you write is sent to it, because Enter would answer the question. If the question comes up in that
moment, the text stays in the field and a line says why, at the bottom of the window if the card is closed by then.

There is a field for chats, and for Claude Code and Codex in a terminal. Of any other agent in a terminal, such as OpenCode,
Cursor, aider or Copilot, Vein cannot surely see when it asks something, so you have to open it to type there. "Answer" is
missing in "Next" for the same reason. There is none either for other programs, a subagent, an agent of another tool and one
that has ended. The card says why.

With nothing written, the arrows up and down go to the next agent. Escape or a click beside the card closes it, and the
keyboard is on the row again. If the agent is removed while the card is open, you can still copy what
you wrote. Once that card is closed the text is gone, and a line at the bottom of the window says that it was not sent.
If the server is lost, the text is kept.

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

If two names in the row, or two in one folder of the list, would look alike because they are cut, each keeps the part in
which they differ: "Implement… tests" and "Implement… docs". Two that are the same have the part of the folder behind them
that tells them apart, such as "review · shop", or else the id of the agent. A name that is cut stays as it is while agents
work. The tip has all of it.

To give an agent another name, choose "Rename" in its menu or in that of its pane, or "Rename agent" in the field that
finds things. You type the name in the list, in the agent's row, or in a box if it has no row there at that moment.
Enter or a press elsewhere takes the name, and Escape leaves the old one. It is one line of at most 80 characters, and
without one the agent is called by its program. All windows and `vein ls` have the new name. For `vein` and for other
agents nothing changes, because they know an agent by its id, such as `t2`. A server older than 0.20.0 cannot rename,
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

A right click opens a menu for what is under the pointer: an agent in the list or in the tree, a tab, a folder, a space,
the header of a pane, or the text in a terminal. It chooses nothing. What you see and where you type stay as they are
until you choose an entry, and a thin line shows what the menu is for. If that goes while the menu is open, the menu
closes and a box says so, so that the next key is for no agent. A program that asked for the mouse gets the right click
itself; hold Shift for the menu. In a terminal the menu copies what is selected, pastes, and opens or copies the link
under the pointer. Over the name of a file it opens that in the editor, shows its folder in Explorer, or copies its path.
"Close the other tabs" ends no agent, and one Ctrl+Shift+U brings all of them back to their places,
while the tab that you see stays. Shift+F10 and the menu key open the menu of what has the keyboard. Up and down go from
one entry to the next, Enter does it, and Escape closes the menu. A program that asked for every key gets Shift+F10
itself.

Hold Ctrl over the name of a file in a terminal or a chat, and if there is such a file it is underlined. A click opens
it in your editor, at its line if the name has one, as in `src/app.ts:42`, `src/app.ts:42:7`, `src/app.ts(42,7)` or
`src/app.ts#L42`. A name counts from the folder of the agent, and then from the top of its checkout. If there is no
`a/src/app.ts` or `b/src/app.ts`, as a diff writes them, it is tried without the `a/` or `b/`, and `/c/code/app.ts` is
`C:\code\app.ts`. A name with spaces needs quotes around it. Vein only gives a file to the editor as something to show:
it runs no script, and it gives no shortcut (`.lnk`) to an editor, because that can lead to another computer. It does
not look for files on other computers or on network drives. A drive letter made with `subst` counts as the folder that
it stands for, if that is on this computer. Files that tell an editor which folders to open, such as `.code-workspace`,
stay closed, because those folders can be on another computer. A program that asked for the mouse gets the click itself,
as with links; there, Shift and a right click open the menu, which has the file too.

What you copy from a terminal comes without what an agent puts around it: the indentation that all lines have, a frame such
as "│" that every line has, and spaces at the ends of lines. What is further in than the rest stays so. Lines that only the
width of the pane has cut become one line again, and those that the agent itself has cut stay cut. Less than one line stays
as it is, and so does a rectangle, which you select with Alt held. "Copy exactly" in the menu of a right click copies what
stands there with its indentation and its frame.

Only what you do changes who gets what you type. If an agent is removed elsewhere while you type in its pane or in its review, or
the server is lost while you write in a view or a box, that goes, and a box says so. It has the keyboard until you close it, so
that the next key is for no other agent. If another box is open then, this one comes after it. A pull request that you were writing when the server
was lost is there again when you press the button the next time.

The menus of an agent, a folder and a space also open the folder: "Show in Explorer", "Open in" your editor, and "Open
PowerShell here", which starts PowerShell as a thread of Vein in a tab. "Copy path" copies where the folder is, and
"Copy branch" the branch that git names at that moment. In the menus of an agent, a pane and a tab they are behind
"Folder…". Vein opens a folder only if it is there and on this computer, and otherwise says why not. It opens none on a
network drive, and one on a drive letter made with `subst` only if that stands for a folder of this computer. If the
disk or git takes longer than five seconds to answer, nothing is opened or copied. PowerShell opens in the space that
the agent is in. Explorer reads some names as something else, for example those with a comma, so Vein does not give it
those.

"Put away" is in the menus of an agent, a pane and a tab, and in the field that finds things, while the agent asks you
something or has failed, and when its program has ended with an error. The agent then has the sign of what is left: idle,
or busy in the background if something that it started still runs. A program has only ended then. The agent is not told,
and can ask or fail again.

"Split to the right" and "Split downwards" make an empty pane, as long as there is room, which offers a new agent and the
threads that are not in this tab. "Move to a tab of its own" takes a pane out again. "Show only this pane" lets one fill the
window for a while. The others keep their places and sizes, and come back when you choose "Show all panes" or go to another
one. Drag the gaps between panes to change the sizes. "New pane", in the menu of the free part of the row of tabs and in the
field that finds things, splits the largest pane along its longer side.

Ctrl+Shift+E arranges the panes of a tab: in columns, in a grid, or with the pane that has the keyboard large at the left and
the others in a column beside it. Hold Ctrl and Shift, and each press of E shows the outline of the next one. Let go to take it.
The last step is "As it is now": let go there, and nothing changes. The next press begins again with the first one. Another key, a
click or going to another window also ends it and leaves everything as it is. The order of the panes stays, from the left to the
right and then down, and every program gets its new size only once. An arrangement in which a pane would be too small is left
out. The same menu and the field have each arrangement by itself. "Undo" in the line that appears then, or Ctrl+Shift+U, brings
the old places and sizes back.

Closing a tab or a pane only takes it out of sight, and Ctrl+Shift+U brings it back with its name, its place and its sizes.
It also undoes "Move to a tab of its own" and arranging the panes. Press it again for what was closed before that: Vein remembers the last 20 of
each space until you close the window, and the tabs that "Close the other tabs" closed count as one of them. "Bring back" is
also in the menu that a press with the right button on the row of tabs opens. An agent that is in another tab or space by
then stays there, and its old place beside the others says so, with "Go there". Agents that have no room in a small window
come back once the window is larger. Empty panes are not remembered, and one that is there stays.

### With the mouse

Drag a tab to another place in the row, a pane by its head to an edge of another pane, or an agent from the list beside a pane
or onto a space. The place where it will land lights up, and says so if there is no room. Escape leaves everything as it was. With
the keys: "Move tab left", "Move tab right" and "Move this pane…" are in the field (Ctrl+Shift+P), and "Place beside…" is in the
menu of an agent. The arrows choose the place, Enter takes it and Escape leaves it.

### The board

Ctrl+Shift+B shows all agents above the panes in four columns: Waiting, Working, Done and Idle. Press a card to open its agent
below. Ctrl+Alt+Up leads to the board, the arrows from card to card, and Escape back. In a window that is too small, a line says
how much room is missing.

### A lead with its helpers

An agent that leads others can be shown with them: choose "Show with its helpers" in its menu. The lead stays at the left, and a
press on a helper opens it at the right. "Helpers" in the head of that pane, or Ctrl+Shift+W, leads back to all of them. Closing
the view brings back the panes from before. It is no tab, and it is not there again after the window was closed.

### A second window

"Open in its own window", in the menu of an agent or its pane and in the field, shows just that agent in a second window, for
example on another screen. Its pane in the main window then says so, and "Bring it back" ends that. Closing the second window stops
nothing: the agent is in the main window again, and so is a message that you had not sent there. The second window remembers no
tabs, settings or size, and alerts come from the main window only.

### What comes back

The spaces come back when you open the window again, and so do their tabs, panes and closed folders unless the server was
restarted; the size of the window itself does not.

| Right click on | What the menu offers |
| --- | --- |
| An agent, in the list or in the tree | Open it here, in a new tab or beside the others, or peek at it. Review, put away, rename, its folder, copy its id, move to another space, stop or remove |
| A tab | Rename the tab, split or arrange the panes, close it or the others, bring back what was closed. For its agent, if it has only one: review, put away, its folder, move, stop or remove |
| The header of a pane, or its "…" | All that you can do with the pane and its agent, with the keys for it |
| A folder | A new thread there, and what opens or copies the folder |
| A space | What opens or copies the folder, and taking the space off the list |
| The free part of the row of tabs | A new tab, bringing back what was closed, a new pane, and arranging the panes |
| The text in a terminal | Copy, copy exactly, paste, and open or copy the link under the pointer, or open the file that is named there, show its folder or copy its path |

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+P | Find an action, a setting or an agent |
| Ctrl+Shift+A | Find an agent |
| Ctrl+Shift+N | New thread in this space |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous tab of this space |
| Ctrl+Shift+T | New tab |
| Ctrl+Shift+M | Send the selected text of a terminal, or the last answer of a chat, to another agent |
| Ctrl+Shift+U | Bring back the tab or pane of this space that was closed last, or the panes as they were before they were arranged, and with more presses what was before that |
| Ctrl+Alt+Page Down, Ctrl+Alt+Page Up | Next and previous space, if there is more than one |
| Ctrl+Shift+J | Next thread that needs you, first in this space, then in the others. It opens if it is in no tab |
| Ctrl+Shift+R | Review what the thread changed: opens the review, leads to it, and closes it from there |
| Ctrl+Shift+G | All agents as a tree, and back |
| Ctrl+Shift+B | The board above the panes, and back |
| Esc | In a view at the right edge: back to the pane, and a second time right after that closes the view |
| Ctrl+Shift+Y | Sync skills, MCP servers and plugins |
| Ctrl+Shift+D, Ctrl+Shift+S | Split the pane to the right, downwards |
| Ctrl+Shift+E | Arrange the panes: once more goes to the next arrangement and at the end to the one that is there, and letting go takes it |
| Ctrl+Shift+Z | Show only this pane, and all of them again |
| Ctrl+Alt+Left, Ctrl+Alt+Right, Ctrl+Alt+Up, Ctrl+Alt+Down | Go to the pane on that side, or to what is open at the right edge |
| Ctrl+Shift+W | Close the pane, and with the last one the tab; the threads keep running |
| Shift+F10, or the menu key | The menu of what has the keyboard |
| Space | On an agent in the list or in the agent tree: look at it and write to it without opening it. On a file in a review: marks it as seen |
| N | In a review: the next file that you have not seen |
| Up, down, C | In a review: choose a line, with Shift several, and write a note on it |
| Ctrl+Enter | In a note: done. Enter starts another line |
| Left, right, F2 | On a tab that has the keyboard: the tab beside it, and its name |
| Ctrl++, Ctrl+-, Ctrl+0 | Everything in the window larger, smaller, or its usual size |
| Ctrl+, | Settings |
| Ctrl+Shift+C, or Ctrl+C with text selected | Copy |
| Ctrl+Shift+V, or Ctrl+V with text on the clipboard | Paste; several lines ask first. An agent gets a picture as a file |

Everything else goes to the program in the focused pane. A terminal keeps left, right and F2 as well, so with one of those
in front, use Ctrl+Tab to go to another tab and press twice on a tab to name it. In a chat, the Tab key leads from the
message to the tabs, Enter sends the message, Shift+Enter starts another line, Escape interrupts the agent, or leaves the
change to a message that waits, and Page Up and Page Down scroll.

Ctrl+Shift+P opens a field that finds things by a few letters: everything that the menus and the keys do, the settings,
and the agents of all spaces. The words can be in any order, and first letters will do: `cts` finds "Close tab · shop".
Ctrl+Shift+A finds agents only. You can also type their space, folder, branch or kind, or what they work on. Up and down
choose, Enter does it, and Escape takes you back to where you were. While agents are found, Tab shows only those that
need you, then those that ask you something, have failed, work, are busy in the background or are idle. What cannot be
done now is at the end and says why. Before you type, the field shows who needs you and what you chose there last.

The gear above the list opens the settings: the size of everything in the window, the size and the font
of the text in terminals, brighter grey text, what new threads start with, and the editor. "Edit presets…" is there too, see [Presets](#presets). Click a size to type a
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
Code, Codex or any chat has been done for two seconds. One that leads a team is not done while it waits in the background. The thread stays marked in the list, and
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

### Presets

A preset is an agent that you start again and again: a name, a program with its arguments, a terminal or a chat, a
worktree of its own or not, and variables for it. Presets stand above the programs in the form for a new thread. Once
you choose one, the form shows its whole command and the names of its variables, and starts just that. Folder, name and
the rest can still be changed there. Ctrl+Shift+P finds each as "Start Reviewer…", which opens the form with it, and in a
terminal `vein run --as reviewer` starts it at once. A name can be written in small letters there, with a dash for
each space.

"Save as preset…" in the form makes one of what the form shows, without the folder and the name of the agent. "Edit
presets…" in the settings is where you change, order and delete them. They are in `presets.json`, in the same folder as
Vein's other files. Nothing in a project can add or change one, and a program is a name that Windows finds or a whole path.
If Vein cannot read all of that file, it says so and does not write to it until you have mended or deleted it. If a newer
Vein has written something there that this one does not know, you can start all of them, but not change them here. And if
another window or an editor has changed a preset since you opened it, saving is refused and what you typed stays.

A variable is a line such as `MODE=test`. Do not put keys there, because every program that you run can read the file. Save
a key as a Windows variable and write its name:

```text
API_KEY=%MY_API_KEY%
```

- Only a value that is nothing but `%NAME%` is taken from Windows. Everything else is used as it stands there.
- The value is the one that the window has, or the terminal where you run `vein`. If you have just set the Windows variable,
  close Vein's window or the terminal and open it again. A start without a variable that it needs is refused and says which.
- Vein gives the values to the new process and to nothing else. They are not in `vein ls`, in what Vein tells other programs,
  in its messages, in its files except `presets.json`, or on a command line. The agent itself and what it starts have them,
  and can show them. Arguments are no place for a key either: every program can read the command line of another.
- Names that begin with `VEIN_` are refused, because Vein sets those itself. Others, such as `PATH`, take the place of the
  usual value for this agent only.
- A chat that goes on with another agent does not have the variables any more.
- A server from before this version cannot give variables to an agent. Vein then says that the server has to be started
  again, and starts nothing.

The presets for a team, see below, are others.

### The first task

With an agent chosen, the form for a new thread asks "What is it to do?". Enter makes a new line there, the arrows go from
line to line, and Ctrl+Enter starts the agent from anywhere in the form. "Start and prepare another", or Ctrl+Shift+Enter,
leaves the form open for the next agent: its name and its task are empty, and everything else is as it was. If you close
the form without starting, what you wrote is there when you open it again for the same folder, also in the next window. The
form says "Kept from the form you closed.", and "Clear" takes the text away. If a start fails after you have closed the form,
the window says so, and the text is there again. A preset has no task.
Programs that are no agents have no such field, because they could take the text for a command.

Vein's server keeps the task and gives it to the agent as `vein send` would, once. A chat gets it at once. A terminal gets it
when it has shown its own empty field for a second and asks nothing. A screen that only stands still is not enough, because the
agent may still be loading. If it first asks whether you trust the folder, or wants you to sign in, the task waits until you
have done that.

Vein cannot tell when Aider is ready. The form says so, and you send the task yourself with "Send now".

A task of several lines only goes once the agent takes a paste as one message. As long as it does not, each line would be a
message of its own, so Vein does not send the task, and "Send now" says why.

Until then the agent "waits with its task" in the list and above its pane. Its card shows the start of the task:

- "Send now" sends it, unless the agent asks something. The card then says why it was not sent, and the task stays.
- "Edit" shows all of it and holds it until you save or cancel, or until your window closes. If the connection ends before you
  have saved, [what you wrote is kept](#what-you-have-written-and-not-sent), but the task may go out as it was meanwhile.
- "Drop" takes it away, and asks for a second press.

"First task…" in the menu of the agent opens that card. Answering a question of the agent changes nothing. But if you type
something else into its terminal, or write to it, the task waits for "Send now", so that nothing is sent in between. What
stands in the field of the agent then stays there, and the task goes behind it.

"Its first task was not sent" means that the agent has not shown its empty field within 2 minutes or has ended, or that a question came up
before Enter was pressed. In that last case the text stands in the agent's field, and the card says so. "Its first task may
not have arrived" means that Vein pressed Enter and saw nothing happen. Look at the agent before you choose "Send again",
or it can get the task twice. Vein sends nothing a second time by itself.

The task is only in the memory of the server and ends with it. A server from before this version knows no tasks: the form has
no field for one then, and `vein run --task` says that the server has to be started again.

### After a restart

When the server ends, be it with Windows or by `vein server stop --force`, its agents end with it. Those of Claude Code and Codex
that were running are in the list again afterwards, asleep, with their names, numbers, tabs and folders. Nothing starts by itself. "Wake" in the pane goes
on with the conversation of one, and "Wake all" below the list with all of them, one after the other. In the command line it is
`vein wake t3`. Nothing is said to the agent, so one that was in the middle of something waits for you to tell it to go on.

- A Claude Code that you never said anything to, one that you stopped, and any other program do not come back.
- A Codex in a terminal does not tell which conversation it has. If that is not certain, Codex shows its own list, and you choose.
  So does a Claude Code that was started with `--settings`.
- If its program ends at once, for example because you are not signed in any more, the agent is asleep again and its pane says what
  the program said. "Wake all" stops there.
- Vein writes down with which options an agent was started, but not its messages or its own variables. One that was started with
  variables of its own, or an option that Vein does not know, cannot be woken by a press. Its pane says so and gives you the
  command for a terminal.
- A chat shows what is said from then on. The agent still knows what was said before.
- "Remove" takes one off the list. Its conversation stays with Claude Code or Codex.

### Usage limits

Below the list Vein shows how much of the five hours and of the week Claude Code and Codex have used. From 80 percent the line is
amber and says when the limit resets. Rest the pointer on it to see both reset times and how old the numbers are. In a low window
the lines are left out.

Claude Code tells this only to its status line, so Vein starts it with one that shows nothing. If you have a status line of your
own, Vein leaves it alone, and there are no numbers for Claude Code. One that you make later shows in agents that you start after
that. Those of Codex come from the files of its conversations.

## The right edge

The strip at the right edge of the window has a sign for each of four views. A click opens the view between the panes and the
strip, and a second click gives the panes their room back. One of them is open at a time.

- "Agents" has the agents of all spaces, as a tree or by whose turn it is.
- "Questions" lists all agents that wait for you. How many they are stands at the sign, also while the view is closed.
- "Plan" shows the plan that the agent with the focus works by, or else the first one that there is.
- "Changes" is the review: what the agent with the focus has changed, and the buttons to commit, push and open a pull request.

Drag the left edge of a view to make it wider; all of them have the same width. The sign in its head gives it all the room of
the panes. It gets narrower when the panes need the room, and in a small window it lies over them until you open an agent or
choose a space. In a window narrower than 900 points "Changes" always has all the room of the panes.

"Changes" follows the focus: once an agent has had it for a moment, its changes are there. The pin in the head keeps them at one
agent, and so does "Review" in the menu of an agent without the focus. A subagent has the changes of its thread. What you have
written for a commit, the file that you were reading and your place in it stay with their agent until it is removed from the list,
also if you close the view. While you write there, nothing follows.

A click on the strip leaves the keyboard in the pane. A click into the review or Ctrl+Shift+R brings it there, and Ctrl+Alt+Right
from the last pane leads into every view. Ctrl+Shift+R goes to the message for a commit, or to the files if there is nothing to
commit. The keyboard stays in the view until you take it away: an agent that is removed, has started or asks something does not
change that, also while a box is open or another window is in front. If the agent goes whose changes you have open, a box says so
first. Esc first makes a large view small and gives the keyboard back to the pane. A second Esc
within a second and a half closes the view. Any later one is for the program in the pane.

## The agent tree

"Agents" at the right edge has the agents of all spaces. It has a
column for each level: a lead, its helpers beside it, their helpers beside those. Agents on their own come last. Click
a box to open its agent in its space; the view stays. A subagent of Claude Code opens as a conversation that you can follow but not
write to.

A box has the name of its agent and what it does and since when, or for one with helpers how many are
done. In wide boxes there is also what it was asked, what came of it once it rests or has finished, or
what it wants to know from you, or why it failed. The lower part of the view says more about the box
under the pointer. Boxes stay where they are when an agent only changes what it does.

- The sign at the right of a lead hides its helpers. Its box then stands for all of them, and says so if one of them
  needs you, asks you something or has failed. An idle thread is not counted as done, because it can go on.
- More than two helpers of one lead that have finished are one box, "3 done". Click it to see them.
- Agents that another tool started have nothing to open. When Vein has not heard of one for five minutes while it
  worked or waited, its box says how long ago it did, and it no longer counts as working.
- Tasks of a plan that nobody does yet have a dashed edge and say what they wait for. An agent that does one shows it
  as its task.

`Ctrl+Alt+Right` from the last pane brings the keyboard there, and `Ctrl+Alt+Left` or `Esc` back. `Esc` first closes
what is open in the lower part.

"By turn" in the head of the view arranges the same agents by whose turn it is, and "Tree" goes back to the boxes:

- "Needs you" has those that need you, ask you something, have failed or have ended with an error, unless you have put
  that away. Who has waited longest is the first.
- "Finished" has those that are done and that you have not looked at since, "Working" those that work or are busy in the
  background, and "Idle" the others. There the last one to begin with that is the first.

Each row says where the agent is and for how long it waits, and in one line what it asks, why it failed, how its last answer
ends or what it works on. Click it to open the agent, or click it with the right button for its menu. With the keyboard, the
arrows go from row to row, `Enter` opens the agent and `Space` peeks at it. Agents from other tools are there too, but no
subagents. The last line, such as "3 ended", shows those that have ended. "This space" leaves out the agents of all other
spaces. Vein remembers both switches. While the pointer is over the list or a row has the keyboard, the rows keep their places for up to five seconds after
something has changed, and only their signs and words change at once.

"To merge", below the groups, has the worktrees of Vein in which no agent works and whose work is not in the main branch yet, or is
done there. Each says how it stands and has one button for what comes next:

| What it says | The button |
|---|---|
| Files are not committed | "Review" |
| Commits are not in the main branch yet | "Open pull request…", which shows the changes and then the box for it |
| It would conflict with the main branch | "Ask its agent…", which shows a message that you can change, send or copy |
| It is merged | "Tidy up…", which asks, and then removes the agent from the list and deletes its folder, but not its branch |
| It may be merged, by other commits than its own, as after a squash | "Review" |

"The main branch" is the one that the worktree was started from, here or at the remote as it was when git last fetched. Vein asks git
when the list opens, when an agent comes to rest, and when you press "Look again". That changes nothing, and Vein never merges or
fetches by itself. "Tidy up" looks once more first and deletes nothing if there is new work or somebody still runs there.

A red line joins two agents that have sent each other something in the last minute. The lower part of the view has
a button for all messages of an agent with another one. They come from `vein send` inside a thread, and from Claude
Code's own `SendMessage`; what you type yourself is not among them. The server keeps the last 500 in memory and
writes none to disk.

"Questions" at the right edge is a list of all agents that wait for you, the one that has waited longest first, each with its whole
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

### Pull requests and checks

Vein can show how the pull request of a worktree stands on GitHub. This is off at first. The review of an agent asks once for each
project: "Show pull requests of this project?" With "Show", Vein asks GitHub through `gh`, with your account, about this project
once a minute while the window is in front, and every five minutes otherwise. It does not ask while all pull requests of the
worktrees are merged or closed and nobody works there. With "No" it does not ask you again. To turn it off, open the settings: "Pull
requests" lists the projects.

The row of the agent then has the number and a sign, and the tip and the review say it in words: checks run, failed or passed,
approved or changes wanted, merged or closed.

| Button in the review | What it does |
|---|---|
| Open on GitHub | Opens the pull request in the browser |
| Show what failed… | Reads the end of the log of the first failed check, up to 200 lines |
| Comments… | Reads the comments, the reviews and the remarks on lines that are not resolved |

What others wrote is shown to you first, as the whole message that your agent would get, between fences and with its author. It goes
to the agent only when you press "Send", and you can change it before. Vein only reads: it writes no comments and runs no check again.

"To merge" uses this too. Work with an open pull request has "Open on GitHub" as its next step, and a pull request that was merged by
a squash counts as merged, as long as the worktree has no commit after it.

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

## Teams

You talk to one leader, and it runs the rest. It asks what you want, proposes a team, and starts the members after
you have agreed. A member is a thread like any other: you can watch it and type to it.

Start a leader with "Orchestration", which stands in an empty pane, and below "New thread" when a space shows
nothing, unless "Open next" stands there because an agent waits for you. The box has three presets and the folder of
the space. In a terminal of your own, `vein team new` does the same, and `--preset`, `--cwd`,
`--name` (of its worktree), `--chat` and `--notes FILE` (what the leader should know) say more.

| Preset | Agents at the same time | Levels below the leader | Checking | Effort |
|---|---|---|---|---|
| Quick fix | 2 | 1 | by the leader | medium |
| Everyday | 6 | 2 | one review for each branch of work | as you have set it |
| Big feature | 10 | 3 | every result by another agent | high |

A helper is a member below another member, and levels count how far below the leader a member can be. A branch of
work is a member directly below the leader with all below it. A member rests when it has nothing to do although its task
is not over. Antigravity has its effort in the name of the model, which Vein adds: with "Everyday" it is medium.

You cannot save presets for teams yet; those [for agents](#presets) are others. In all three the leader is Claude Code with `opus`, and you cannot choose
another one yet. The kinds of work are "Hard thinking" and "Reviewing" (Claude Code, `opus`), "Easier tasks"
(Claude Code, `sonnet`), "Design" (Codex, `gpt-6.3-astra`) and "Small, fast tasks" (Antigravity, `gemini-helium`).
A member needs the program of its agent, installed and signed in.

While a proposal waits, the leader counts as one that needs you. "See the team" above its pane shows each member with
its task and model. "Start this team" agrees, and "Not yet" tells the leader why not. If the leader suggests another
model for a member, yours counts unless you press the button that takes its suggestion. In a terminal:

```text
> vein team new --cwd C:\work\shop
t1
> vein team show t1                 # once the leader has proposed a team
t1 leads, 0 of 6 agents run, set up as Everyday
Proposal 1 waits for the person:
page    -     not started codex gpt-6.3-astra (edits)  Add a total row to the table
report  -     not started agy gemini-helium (edits)  Add a --csv flag
review  -     not started claude opus, the leader suggests sonnet (reads)  Read both changes
   Why sonnet: Two small changes
> vein team decide t1 1 yes         # or: no "why not"
```

`--model review=claude/sonnet` after `yes` takes that model, for any member, of Claude Code, Codex or Antigravity. To
a model of Antigravity, Vein adds `-medium` or `-high` unless its name ends in `-low`, `-medium`, `-high` or `-xhigh`.
The leader then starts the members with `vein team start NAME` and waits with `vein team wait`. A member tells the one
above it something with `vein team report`. Later the same team looks like this:

```text
> vein team show t1
t1 leads, 2 of 6 agents run, set up as Everyday
page    t2    working     codex gpt-6.3-astra (edits, vein/team-page)  Add a total row to the table
report  t3    working     agy gemini-helium (edits, vein/team-report)  Add a --csv flag
review  -     not started claude opus, the leader suggests sonnet (reads)  Read both changes
   Why sonnet: Two small changes
```

In a git repository with a commit, the leader works in a worktree of its own. So does each member directly below it
that changes files, and a helper shares the one of the member above it unless the proposal says `own`. One that only
reads works in the folder of the one above it, and no member that changes files can be below it. The leader merges
finished branches into its own, and merging that into yours is up to you. What you have not committed is not there.
Without git, or before the first commit, all work in the folder itself.

What runs without a question:

- With worktrees, the leader and the members that change files are started so that they can do that there: Claude
  Code accepts edits and may `git add` and `git commit` (the leader also `git merge`), Codex gets the sandbox
  `workspace-write`, and Antigravity accepts edits. You cannot switch this off yet. Without git, each asks as you
  have it set.
- Claude Code may also run the commands of Vein that its part needs, such as `vein team`, `vein plan`, `vein send` and
  `vein diff`.
- A member that only reads is started without the tools for editing (Claude Code), in a read-only sandbox (Codex) or
  in plan mode (Antigravity).

Everything else goes by your own settings. Requests for permission, and questions that a member waits with for a
decision, are for you: Vein does not pass them to the leader, and the leader is told to answer none. It can still read a
member's screen. What a member asks at the end of its answer the leader does hear, as it says below.

Limits, which Vein holds:

- No more members run at the same time than the preset says, not counting the leader. One that is idle counts, so a
  larger team takes turns. A team has at most 64 members, and no more levels than the preset says.
- Only members that you agreed to can be started. One that has ended can be started again without asking.
- An agent of a team cannot use `vein run`, and can send messages and change plans only within its team. It can still
  look at other plans. It cannot start a team or agree to one. What is refused because of a team ends with code 3.

What Vein cannot hold back:

- Subagents that an agent starts inside its own program do not count, and any program can run any command. From an
  agent of a team Vein does not refuse `vein answer`, `vein keys`, `vein kill` or `vein push`, for example.
- Vein knows an agent by `VEIN_THREAD`. A program without it counts as you.
- A member of Claude Code that only reads gets no permission mode from Vein, so your own setting decides, also when
  that is `auto`. It can then change files through commands, if your setting lets it.

A team was tried with real agents in two runs, both with "Quick fix" (2 agents, 1 level): Claude Code as the leader in
a terminal and as a reviewer, Codex and Antigravity as members. "Everyday" and "Big feature" were not tried, nor a
chat as leader.

- The leader, Codex and Antigravity asked first whether to trust their folder. Answer that in the pane.
- Claude Code did what Vein allows without a question when it ran each command of Vein on its own in Bash. In the
  first run the leader used PowerShell and asked for each of its 19 commands there.
- Codex could not commit its own work, because its sandbox lets it change files and not `.git`. The leader commits it
  with `vein commit`.
- Antigravity asked before each command, also before those of Vein.
- Vein showed Codex and Antigravity as idle while they asked about the folder, and Antigravity also while it asked
  about a command. Since 0.22.1 Codex is shown as one that needs you there.

The leader hears what members report, which tasks of its plan are done or failed, and which member has ended or rests. If
you have stopped one, it hears that too. It also hears, after 10 seconds, that a member has stopped with an error, or ended
its answer with a question, as far as Vein knows that of its agent. You still see such a question as "asks you something".
The leader answers it if it is about the work, and so can you. A question that waits for a decision stays yours alone. A
member that is busy in the background does not rest yet. If it does no work for 3 minutes, the leader hears once that it
rests and how much of it still runs, such as a server. A question that the leader has not read yet is dropped once the
member works again or has ended.

`vein team show` shows the team to you too, with `--json` for scripts. Of an idle member it says whether it has failed,
asks something or is busy in the background. The leader, or a member above, ends a member
with `vein team stop NAME`, which waits up to 5 seconds for its program. You stop one agent with "Stop thread…" in
its menu, which goes on for 6 seconds as everywhere, or with `vein kill ID`, which ends it at once.

`vein team end ID`, with the id of the leader, ends the whole team at once. It is for you: an agent cannot run it,
and there is no button for it yet. It does not ask first. It ends the programs of the leader and of all members, and
names them and the branches of the team, without looking whether they are merged. Threads and worktrees stay, but the
team cannot go on.

```text
> vein team end t1
ended t1  leader
ended t2  page
ended t3  report
Their threads and worktrees stay.
Branch vein/team: the leader, where merged work is
Branch vein/team-page: page
Branch vein/team-report: report
```

A branch does not have what was never committed, such as the work of Codex until somebody commits it: that is only in
the worktree. The list has only members whose threads are still there.

You can remove the thread of a member that has ended also while others go on. A worktree that others of the team have too
stays until the last of them is removed. A member that starts again without its old worktree gets a new one, and if the old
branch has commits that are not in it, `vein team start` names that branch.

If the leader's program ends, the members go on and nobody can start more. While one of them runs, Vein does not remove
the leader's thread, also not with `--force`, because the limits of the team would go with it: `vein team end` ends them
first. Once the thread is removed, Vein forgets the team. A team is only in memory and is gone when the server stops.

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
- A message that you send while the agent works waits until it is done. "Show" above the field opens the list of those that
  wait. Press one to see all of it and to change, move, copy or remove it, or to send it next.
  Ctrl+Shift+P finds the list as "Messages that wait".
- While you change one, it and those behind it stay, until you press "Save" or "Leave as it was" (Escape). What you were
  writing in the field comes back then. If the window closes or loses its connection, the message stays as it was and goes
  out when it is its turn, and [what you wrote is kept](#what-you-have-written-and-not-sent). If a change comes too late, the window says so and keeps what you wrote in the field.
- Messages from other agents wait in the same list and say who sent them. You can move and remove them, but not change
  them. If you remove one, `vein ask` ends with an error, an agent that leads a team hears it with its news, and any other when it
  next writes to that chat. At most 100 messages can wait in one chat.
- Interrupting the agent pauses all that waits, also what agents and scripts send afterwards, and they are told. The list then
  stands open. "Go on" lets them go out in their order. The button beside the field says "Send and go on": what you write
  goes after them. "Send next" only puts one first while they are paused.
- After an error, a switch that failed, or `vein interrupt` from an agent or script, only what you wrote is paused. Messages of agents
  and scripts go on by themselves, so the list shows them above yours, which say "Paused".
- When the agent has ended, the messages that it never got stay in the list, where you can copy or remove them. They go
  with the thread, and Vein asks first and says how many there are.
- The text is plain: no bold, no links to web pages, and no selecting with the mouse. A file that is named there opens with
  Ctrl and a click. The button beside a message copies all of it. It shows when the pointer is there.
- A conversation is kept as long as the server runs and its thread is there.

### Sending text to another agent

Mark text in a terminal and press Ctrl+Shift+M, or choose "Send to…" in the menu of the right button. In a chat the same key takes the
last answer. The field that finds agents then asks which one is to get it, those of the same space first. The text stands in the
field of that agent's chat, or on its card if it runs in a terminal: as a quote, below a line that says whose it is, its folder and its
branch. You can change it there, and nothing is sent before you press Enter. Agents that have ended, and those to which Vein cannot
write, are not in the list.

### Files and pictures

Drop files on a pane, and their paths are written there, in quotes that fit its program and with a space at the end. That is so in a
terminal, in the field of a chat and on an open card. At most 50 go at once. A name with signs that cannot be seen is refused, and
so is one that an unknown program could take for a command. An agent in a terminal that is asking something gets no path. Vein copies
nothing.

With a picture on the clipboard and no text, Ctrl+V in the pane of an agent, in the field of a chat or on a card saves it as a PNG
file and writes the path. In other programs Ctrl+V stays theirs. The pictures are in `%LOCALAPPDATA%\vein\pictures`, each at most 20
MB and 200 MB for each agent. They are removed with the agent, or after 30 days. Vein looks at a picture on the clipboard only when you paste.

Nothing of this presses Enter.

### What you have written and not sent

When the connection to the server is lost, Vein keeps what you have written: in the field of each chat, in your own answer to a
question, on a card, in the change to a message that waits, and as a first task. The window says how many drafts are kept.

- If the same server answers again and the agent is still there, each text is back where it was. Nothing is sent by that.
- If it is another server, or the agent has gone, the text is under "Kept drafts". That box opens by itself once. After that
  Ctrl+Shift+P finds it, and it is in the menu. There you can copy a text, put it into the field of an agent that you choose, or delete it.
- A message of which the window does not know whether the server got it "may have arrived". It goes into no field by itself. Messages that
  waited in the server are kept the same way until you meet that server again.
- The drafts are in `%LOCALAPPDATA%\vein\drafts.json`, so the file holds what you wrote. It is written when the connection is
  lost and when you close the window with a text in a field, and not while you type. It has at most 50 drafts and 1 MB, for 14 days.
  If it cannot be written, the window asks before it closes.
- An answer to a question that asks for something secret is never written to it, and neither is what you type into a terminal. Only Codex
  says that a question is secret.
- Each window keeps its own drafts. One that was brought back or deleted in one window is gone from the others. A window that opens takes
  over what is in the file.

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
  files that git ignores, such as `.env` or `node_modules`, unless the project names them, see below.
- Worktrees are kept in `%LOCALAPPDATA%\vein\worktrees`.
- "Review" shows everything the thread has changed since it left its branch, committed or not. For a
  thread without a worktree it shows what is not committed in the thread's folder. It opens
  beside the agent, see [The right edge](#the-right-edge).
- If you start an agent in a checkout where others were started that have not ended, the form names them above the
  box for a worktree. The reviews say how many agents were started there and that the changes can be from any of
  them: Vein cannot know who changed a file. They also count those that have ended, as long as they are in the list.
- If two agents that have not ended change the same file in worktrees of the same project, the rows of both get a sign of two arrows
  that meet, in the list and in "By turn". Point at it to read who else changes which files. In the review the file itself has the
  sign, and a click on it shows what the other agent does to that file; with three agents it goes on to the next one. Lock files and files that
  the project marks as `linguist-generated` do not count. Vein compares the files that differ since each branch began, committed or
  not, and changes nothing. It looks when an agent comes to rest and when a review opens, at most every 30 seconds for each
  project, so a sign can come a little late.
- Tick a file once you have seen it, with a click or with Space. Above the files you read how many that are. When the file changes,
  the tick goes and the file says "changed since"; "Next not seen" or N leads to what is left. You can commit without any tick.
  Ticks belong to a worktree, for at most 200 of them and 2000 files each. Vein keeps them in `seen.json` in its own folder, as
  numbers only, without names or text.
- Click the number of a line to write a note on it, and hold Shift and click to take all lines from there to here. Notes stand below
  their lines and, with a click on "Notes", in a list at the foot. Each can be changed and deleted. "Send 3 notes to fix login" first
  shows the whole message, with the file, the lines and what stands there. You can change it, and "Send" sends just that. This works
  for chats and for Claude Code and Codex in a terminal, but not while the agent asks something; for others there is "Copy".
- A note says whether it was sent. An agent that has just started gets notes once it has drawn its first picture, and until then they
  are "on their way". If the connection was lost on the way, it "may not have arrived", and only "Send again" sends it
  again. If you change a note that was sent, it goes with the next message. After a refresh a note moves with its line. Vein knows the
  line by what stands on it and around it. If that leaves no place or more than one, the note says "this line has changed" and goes to
  no other line that only looks the same. If you change the message and then cancel, your words are kept for the next time, until one
  of its notes changes, moves, goes or a new one comes. The box says so then.
- Notes that were not sent are kept in `%LOCALAPPDATA%\vein\notes.json`. They quote lines of your code, so the file holds code. It is on
  this computer only, in plain text. A note leaves the file when it was sent or you delete it, and there is no time limit before
  that; one that "may not have arrived" stays too. Sent notes stay in the list until you close the window. If the agent of a note is
  removed, a box shows the note once more, to copy or to delete, and again at the next start until you delete it. An agent has at
  most 200 notes.
- Several windows share these notes. A window takes over what was written, sent or deleted in the others when you come to it and before
  it shows a message, so nothing goes twice. If you have changed the same note in both, you have two notes. Of ticks the window that
  writes last has the say.
- If the file of notes cannot be read or written, "not kept" stands beside "Notes", and the reason if you point at that. Vein tries again
  after a while. If you close the window before that has worked, it asks once whether to close anyway, and you can copy the notes.
- "Commit" commits everything you see. If a file has changed since you looked, nothing is committed and
  you see the new state first.
- A file that git cannot add, such as one that a program has locked or one called `nul`, is marked
  "left out" with git's reason. The other files can still be reviewed and committed.
- "Open pull request" pushes the branch and opens a pull request into the branch that the worktree
  came from. If there is one already, you get its link.
- You can look at other agents while a commit, a push or a pull request is under way. If it does not work, a box says whose it
  was, and the reason is still there when you come back.
- Removing a thread that has ended also deletes its worktree, together with ignored files in it. If
  that would lose work, Vein asks first. A file that Vein copied there and that was changed since counts as
  work; other ignored files do not. It never deletes a branch and never force-pushes.
- After the server has been stopped, its threads are gone but their worktrees are not.
  `git worktree list` shows them, `vein run --cwd DIR` starts an agent in one, and
  `git worktree remove DIR` deletes one.

### Ignored files in a new worktree

A file `.worktreeinclude` at the top of the project names the ignored files that every new worktree gets a copy
of. It has the patterns of `.gitignore`, for example:

```text
/.env
/web/.env.local
```

- If there is no such file and git ignores a `.env` in the project, the form asks about it once when you tick
  "In its own git worktree". "Copy them from now on" writes `.worktreeinclude` into the main checkout, which the
  question names if the form has another folder, and you commit it or not. Vein never changes one that is there.
  About a folder on a network drive nothing is asked.
- Only files that git ignores are copied, and only from inside the project: no links, nothing behind a link and
  nothing of git's own. A folder that git ignores as a whole, such as `node_modules`, is only copied if it is named
  itself. Another repository or a submodule in such a folder is left out. At most 200 files and 50 MB are copied, and
  what is not done after 20 seconds is left out.
- Vein says which files it copied and which it did not, and why. What is in them is never shown.
- If git would show a copy as new in the worktree, Vein takes the copy away again.
- The copies are deleted with the worktree. Vein keeps the names of the copies and a checksum of each beside the
  worktree until then, to tell whether one was changed. If you remove the worktree with git, that list goes the next
  time that Vein makes a worktree.
- A changed copy that was renamed is not asked about: for Vein it is an ignored file like any other.
- If a start fails, its worktree and the copies go again. If Vein cannot do that, or cannot tell whether the agent runs, it
  says where the worktree is and which copies are in it.

## The command line

```text
vein run [--name N] [--cwd DIR] [--cols N] [--rows N] <program> [args...]
vein run --worktree NAME [--base REF] ... <program> [args...]
vein run --chat ... claude|codex|agy|grok|cursor-agent|opencode [args...]
vein run --as PRESET [--name N] [--cwd DIR] [--worktree NAME [--base REF]] [--chat] [TASK]
vein run --task TEXT | --task-file FILE|- ... <agent> [args...]
vein ls [--json]
vein read <id> [--lines N]
vein ask [--force] <id> [<text>] [--timeout SECONDS]
vein send [--force] <id> <text>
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
vein wake <id>
vein rm <id> [--force | --keep] [--unsent]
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

```powershell
$id = vein run claude             # starts the server if needed and prints the thread's id
vein ask $id "Fix the failing test" --timeout 600
```

`vein run --task "Fix the login" claude` starts an agent with its [first task](#the-first-task), and so does
`vein run --as reviewer "Look at the last commit"`. The command prints the id and does not wait until the task is sent.
`--task-file FILE` takes the task from a file, and `--task-file -` from stdin. Every program can read the command line of
another, so use one of these for what others should not see. `vein ls` says if the agent still waits with its task or did not
get it, and so does `vein wait`.

`vein ask` waits until the agent is ready, sends the text, waits, and prints only the answer. That saves
an agent that asks another one two commands and most of the text it would have to read. Claude Code tells
Vein its answer through a hook, and a chat has it anyway. From other programs you get what they printed
after the message, which can include parts of their screen such as the line where you type. If the screen can
also show what was said to someone else since, such as after a turn that a person has stopped, `vein ask`
prints no answer, says so and ends with code 1. One case it cannot see: if several messages reach Claude Code during
one turn, and it answers some of them there and a later one after it, all of them get the later answer.

A chat keeps a list of messages that wait, so `vein ask` puts its text there at once, and you see it above the field. `vein send`
prints what becomes of a text that the chat does not get at once: it waits for its turn, it is paused because a person has stopped
the chat, or a person is changing one before it. Neither is to be sent again. `vein ask t1` without a text then waits for the answer
to that one and never prints an older answer. `vein wait` says what is paused, and a chat does not count as idle while something
only waits for a person who is changing it. `vein interrupt` drops what the same sender has waiting there.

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
would pick an answer. It ends once Enter is pressed. If a question comes up in the moment before that, Enter is not
pressed: `vein send` says that the text stands in the agent's field, and ends with code 1. Do not send it again then, or
it stands there twice. Once the question is answered, `vein keys t1 enter` sends it. A menu that the agent draws in the few
milliseconds between Vein's last look and the typing can still get the text, but never Enter, unless you use `--force`. A
menu that takes single keys, such as `y`, can find one in the text. If two messages go to the same agent
within half a second of each other, and its menu repeats the words of the first, Vein cannot tell that menu from the first
message, and the second one can answer it.

In a terminal Vein surely knows only questions of Claude Code and Codex, and not all of them. Codex is shown as one that needs
you also when it asks whether to trust the folder, how to sign in, which model to take or in which folder to go on. In any other
menu of these two, a text is refused too, although no sign shows it: when the line with the pointer has a number, or when keys
such as `enter select · esc back` stand below it. Nor does one go into a field that is for something else, such as the API key or the
code with which they sign in. What they have said above their field never matters. So a draft in that field
that begins with `1.` makes Vein refuse a text as well.

Antigravity, Grok Build, Cursor, OpenCode,
Copilot, aider and Gemini get no text while the end of their screen looks like a choice: two lines or more that begin with
a number or a sign such as `❯`, keys side by side such as `[a]` and `[q]` or `enter submit` and `esc dismiss`, or words such
as `y/n`, `allow` or `esc to` near the cursor. The choices of Grok Build, such as `1 (●) Yes`, count anywhere on the screen. A
list in an answer with an empty field below it is none. Cursor is known as `cursor-agent` and as `agent`. What it asks before
it uses an MCP server has never been tried here, so look at it yourself when you send to Cursor. This is a guess on the safe side, and the agent is not shown as one that needs you. Look with
`vein read t4`; if it asks nothing, `vein send --force t4 "..."` sends the text all the same, and so does
`vein ask --force`. Into a question that Vein knows for certain, nothing is sent with `--force` either.

A text of several lines goes to an agent as one paste. Until the agent has told the terminal that it takes one, which it does when
it starts, each line break would press Enter, so such a text is refused. Send it in one line, or with `--force`. A program that is
no agent, such as PowerShell, gets the lines one by one, as you would type them.

A text that comes before Claude Code or Codex has drawn anything waits until the agent shows its empty field. Otherwise its Enter
could answer the question about the folder that is drawn first. If that question comes, the text is refused. If something else
stands still on the screen for 2 seconds, the text goes, and after 30 seconds without a field it is refused. Each text has its own 30
seconds. Keys do not wait. With `--force` a text waits as well, but after its time it is sent. If you stop `vein send` or `vein ask`
before the text is typed, or close the window that sends it, it is dropped. Only the first task, and what the agents of a team send
each other, stay.

An agent can print a line before its first question, and a text that comes just then does not wait. So in a new folder, wait for
the first screen of the agent before you send it something.

Vein knows an agent by the program that it has started. One that you start inside another, as with `ssh` or `wsl` or by typing its
name in PowerShell, is not protected in this way: a text goes to it whatever it asks.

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

Exit codes: 0 done, 1 failed, 2 bad usage, 3 refused to protect work or because of a team, 4 the agent
that was asked has a question itself, 124 the time ran out.

`vein help COMMAND` says more about one command. Inside a thread, `vein ls` marks which thread you are in, which
ones you started, and who started the others. At the end of a line it says if an agent has failed, asks you
something or is busy in the background.

A message that an agent sends with `vein send` or `vein ask` begins with a line that says which thread it comes
from, that this is not the user, and how to reply. Programs that are no agents get only the text, and so do texts
that start with `/`, unless an agent of a team sends them. Such an agent can also leave out the text of `vein send`
and give it on stdin, which is safe from quoting; it gives up if nothing comes there within 5 seconds. Windows PowerShell needs `$OutputEncoding=[Text.Encoding]::UTF8`
first, or letters outside ASCII become `?`. The line helps honest agents. It is no protection, because a program can
type anything.

`skills/vein/SKILL.md` teaches an agent all this in about 850 words. Copy the folder `skills/vein` to
`~/.claude/skills`, and `vein sync` offers it to Codex and Antigravity.

## How it works

- One server process owns every agent. It listens on `127.0.0.1` only, contacts no other host, and
  wants a random token that it keeps in `%LOCALAPPDATA%\vein\server.json`. Set `VEIN_HOME` to use
  another folder.
- Agents get the environment of the server, which Windows starts afresh, plus `VEIN_THREAD` and
  `VEIN_HOME`, and the folder of `vein` at the end of their `PATH`. Variables that you set in the terminal you
  call `vein run` from do not reach them. Set them for your Windows user, or write them in a
  [preset](#presets).
- An agent installed as a `.cmd` file cannot be given arguments that contain `" % & | < > ^ !` or a
  line break. Start it without them and use `vein send`.
- Agents live as long as the server. `vein server stop --force`, signing out or restarting Windows
  ends them. Claude Code and Codex can be [woken](#after-a-restart) afterwards.
- A chat is `claude -p` with JSON over its pipes, `codex app-server`, or for the other agents the
  [Agent Client Protocol](https://agentclientprotocol.com), version 1. These can change with an update. What Vein does not understand it leaves out, and a request that it cannot show it refuses.
- In terminals, Claude Code and Codex are recognised by their window title and the last lines of their screen. An
  update to either can change those. Claude Code also tells through its hooks when a turn begins and ends. A program
  can say itself how it is going, with the Program Status Protocol (OSC 7501), and is believed. Any other counts as
  idle after two quiet seconds.
