# Getting around: design

Status: written on 2026-12-30. Not built yet.

What marks a decision: **(owner)** was chosen by the owner of Vein on 2026-12-30, from a list of proposed changes. Everything
else is a proposal of the author. The numbers are those of that list. It builds on tabs in the top row and folders in the list
(`2026-12-30-tabs-on-top-design.md`).

## Why

Vein can do much that hides in menus and in twenty shortcuts, and an agent can be three clicks away. What an agent prints names
files that cannot be opened, and what is copied has to be tidied by hand. One wrong key tears an arrangement apart.

## Goals

1. One key finds every action and shows its shortcut (45). (owner)
2. The same field finds any agent in any space by a few letters (46). (owner)
3. What was closed comes back in its place, and a stopped agent can be saved for a few seconds (49). (owner)
4. A right click opens a menu on an agent, a tab, a folder and a space, with its folder, path and id (75). (owner)
5. One key arranges the panes of a tab, and a new pane finds a good place itself (84). (owner)
6. Ctrl and a click on a file that an agent names opens it in the editor at that line (61). (owner)
7. Two names that look alike when they are cut stay different (90). (owner)
8. Copied text comes without the indentation of the agent's box and without spaces at line ends (59). (owner)

## Not goals

- Moving tabs and panes with the mouse. That is change 74.
- Keys that a person can choose.
- Searching in what agents said, or in files.
- Commands of `vein` for any of this. The server does not change.

## What must not happen

- Output of an agent makes a click start a program, open a script, or reach another computer.
- An agent ends that a person has saved with "Undo", or one goes on for good that they stopped.
- A key that a program in a terminal needs is taken away from it without need.
- A menu or the field acts on another agent than the one it named when it was opened.
- Copying changes the text itself: no letter, no line of code and no indentation inside it is lost.

## Keys

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+P | Find an action or an agent |
| Ctrl+Shift+A | Find an agent |
| Ctrl+Shift+U | Bring back what was closed last |
| Ctrl+Shift+E | Arrange the panes of this tab |

Ctrl+Shift+L stays free for the design of teams. The bindings of Claude Code 2.1.358 that could be read from its program use
none of the four.

## Find (45, 46)

A field opens in the middle of the upper half of the window, over what is there, with at most ten lines below it. The terminal
behind it does not change its size.

- **What is found.** Actions: everything in the menus of the shown pane, its tab and its space, and all shortcuts. Settings: each
  one by its name; Enter opens the settings there. Agents: every thread of every space. Ctrl+Shift+A shows agents only.
- **One table of actions.** Name, sign, shortcut, whether it can be done now, and what it does come from one list, which the
  menus, the field and the README's table of keys share. A test compares the table of keys with the README.
- **What cannot be done now** is shown weaker with the reason in a few words, such as "Needs 54 more points of width", and
  Enter does nothing. It stands below what can be done.
- **An agent's line** has its sign for the state, its name, its space and folder, and its kind. "Open" stands at the right if it is
  in a tab.
- **Letters.** The words that were typed must all be found, in any order: at the start of a word, inside one, or as the first letters of
  words that stand next to each other, in order ("cts" finds "Close tab · shop", "cs" does not). Upper and lower case are the same. For an agent they look at name, id, space, folder, branch,
  kind, and the first line of its task. The best match is first; between equals, what was used last, then agents that need the person.
  In the line of an action, the name of what it is for counts like the rest of an agent's line, not like its name. A line that stops or
  removes an agent stands below the agents whose names fit. It is chosen by itself only if a word of the action was typed and the
  letters fit no agent's name; else Enter does nothing with it until an arrow or the pointer has chosen it.
- **Without letters** the field shows the agents that need the person and then the last five actions. Agents only: all of them, in the order of urgency
  needs you, asks you something, failed, done and not looked at yet, working, busy in the background, idle, ended.
- **Narrowing.** Tab goes through All, Needs you, Asks you, Failed, Working, In the background and Idle, when agents are shown. Asks you,
  Failed and In the background are left out while no agent is like that. The word stands in the field.
- **Keys.** Up and down choose, Enter does it, Escape closes and gives the keyboard back to where it was. The pointer works too. A key held
  down from before does nothing.
- An agent's line keeps the thread's id. If the thread ends or goes while the field is open, its line changes or goes, and the choice stays on
  the same line, never on the next one that moved up within the last half second.
- Choosing an agent does what a click in the list does, in its own space.

## Bring back (49)

- Closing a pane or a tab remembers it: name, panes, sizes, focus, and its place in the row. The last 20 for each space, in memory
  only. "Move to a tab of its own" and arranging are remembered in the same way.
- Empty panes are never remembered: removing one, or moving one to a tab of its own, leaves nothing to bring back, and a tab comes back
  without those that it had. An empty pane that is there now stays, and what comes back stands beside its old neighbour.
- Ctrl+Shift+U undoes the last one of this space, several times in a row. "Bring back the closed tab" is in the menu of the plus and of the row.
- An agent that is in another tab by now stays there. Its place gets an empty pane that says so, with a button that goes to it. That
  is made anew each time, and is not remembered either. If nothing but such places would come back, that is passed over and the one
  before it comes back. One that has been removed leaves its place out.
- If the window is too small for all panes, those that fit come back, agents before the places of those that are elsewhere. The other
  agents are named in a line, and come back once the window is larger.
- If the arrangement has changed since then, a closed pane comes back beside its old neighbour, or else in a tab of its own. If its old tab is
  still there and has no agent or program in it, it comes back into that, in the place of an empty pane, and the tab keeps its name. Nothing else that
  is there now is ever replaced.

**Stopping an agent.** "Stop thread…" still asks, because work can depend on it. After that a line stands at the bottom of the
window for 6 seconds: "Stopping fix login. It still works until then." with "Undo" and "Stop now". Then the window tells the server.

- Several at once are one line with a number, and "Undo" saves all of them.
- Until then its sign shows that it is about to be stopped, everywhere in the window. What it asks can still be answered.
- Each has 6 seconds of its own. The bar in the line shows how long the first of them still has. "Undo" saves all that are left, and
  "Stop now" ends all that are left.
- While a press on "Undo" or "Undo stopping" is down, the time ends nobody. Let go on it, it saves; let go elsewhere, or if another window
  takes the pointer, the time counts again.
- When the window has not looked at the clock for more than 2 seconds, because the computer slept or the window hung, all of them get
  6 new seconds.
- When the window closes in these seconds, the agent is stopped at once and the window waits for that, at most 2 seconds, except while
  a press on "Undo" or "Undo stopping" is down: then it runs on. If the window crashes, the agent runs on: the safe side.
- When the connection is lost, the time goes on, but nobody is stopped: "fix login runs on. It is stopped if the server answers while
  Vein is open." If the same server answers, those whose time is over are stopped then, and the others when it is. If the window closes
  before that, they run on. The line never covers "Start again".
- When another server answers, they are forgotten: "This is another server, so nothing was stopped."
- When the server refuses, a line says so with its reason. When it says nothing for 6 seconds, a line says that it has not said whether
  the agent was stopped. In both cases the sign goes, and the agent can be stopped again.
- "Remove from the list" of an ended agent has no such line. It asks when work would be lost, as today.

## Right click (75)

The menu that a pane has already also opens with a right click, at the pointer. Shift+F10 and the menu key open it for what has the
keyboard.

| On | Entries |
| --- | --- |
| Agent in the list or the tree | Open, open in a new tab, open beside; review; rename; the folder's entries; copy id; move to space; stop or remove |
| Tab | Rename, close, close the others, bring back the closed tab; for a single pane also that pane's menu |
| Folder | New agent here; the folder's entries; copy branch |
| Space | The folder's entries; close the space if it is empty |
| Pane's header | The menu of the pane |

**The folder's entries** are the same everywhere: show in Explorer, open in the editor, open PowerShell there, copy path.

- A right click inside a terminal goes to the program if it asked for the mouse. Otherwise it opens a menu with copy, "copy exactly", paste, and what
  is under the pointer: open or copy the link, or open the file, show it in Explorer, copy its path.
- PowerShell opens as a thread of Vein in that space, in a tab, and not as another window.
- Renaming an agent changes its name in the server, as the name in the form does. This needs `thread.rename`; if the server does not
  know it, the entry is not offered. It is the one exception to "the server does not change", and it takes a name of at most 80 characters in one line.
- Rare things and those that end something stand last, apart from the others. A menu has at most twelve entries.
- Explorer is given the folder as an argument of its own; a folder that is gone is said in a line.

## Arrange (84)

Ctrl+Shift+E goes through the arrangements that fit: columns, grid, and one large with the rest in a column beside it, which begins with the focused
pane. A line says which one it is, and "Undo" stands beside it.

- An outline is shown first, for as long as Ctrl and Shift are held, and letting go takes it. So the terminals get a new size once and not
  at every step. The last step is "As it is now", with the outline of the arrangement that is there: letting go there changes nothing, and
  the next E begins again with the first one. Escape is not the way out, because Ctrl+Shift+Esc opens the Task Manager. Another key, a click
  and losing the front also end it and leave everything as it is.
- From the menu and the field, each arrangement is an entry of its own and is taken at once.
- One that would make a pane smaller than the smallest size is left out. If none fits, the line says why.
- The order of the panes stays: from left to right, then down.
- "New pane" without a side, in the menu and the field, splits the largest pane along its longer side. Splitting to the right and down stay as they are.
- The function that computes "one large, the rest in a column" is by itself, with the share of the large one as a parameter, because the design of teams uses it.

## Files (61)

- With Ctrl held, a file that exists is underlined under the pointer, as links are, and a click opens it in the editor at the line and column that
  the text names. Without Ctrl nothing changes.
- Relative paths count from the folder of the agent. If the file is not there, from the top of its checkout. If it is in neither, it is no link.
- In chats the same holds for file names in answers and in what tools did.
- **What is opened.** Only a file that exists, on a local drive. Paths to other computers (`\\server\share`, `//server`), devices (`\\.\`,
  `NUL`, `CON`) and streams (`file:name`) are not even looked for, because Windows would send the person's name to another computer by looking.
  A drive that is a network drive is left out too.
- **How.** The file is always an argument for the editor. It is never opened "with Windows", so a `.bat` is shown and not run. A `.lnk` is given to no editor:
  some open what it leads to, and that can be on another computer.
- **The editor** is a setting: Visual Studio Code, Cursor, Zed, Sublime Text, Notepad++ and Notepad, of which those are offered that are there, and
  "Other" with a program and its arguments, where `{file}`, `{line}` and `{column}` stand for the place. To begin with it is the first that is there.
- The program itself is started, an `.exe`, with separate arguments. A `.cmd` or `.bat` is refused, because `cmd.exe` would read signs in a file's name as commands.
- Looking for a file does not hold up the window: it happens in the background, once for each name, and is remembered for ten seconds.

## Names that look alike (90)

When two names in the row of tabs, or two in the same folder of the list, would be cut to the same text, each is cut in the middle so that
the part in which they differ stays: "Implement auth… tests" and "Implement auth… docs". If the names are the same in full, the
shortest part of the folder that tells them apart stands behind them, or else the thread's id.

- It is worked out when a name, a width or the set of names changes, never because of a state.
- A name that a person has given a tab is cut in the same way. The tip always has it whole.
- The sign, the cross and the width of a tab stay as they are.

## Copying (59)

Text from a terminal is tidied when it is copied:

1. Lines that only the width of the pane has cut are joined. The terminal knows these; nothing is guessed.
2. Spaces at the ends of lines go.
3. Indentation that all lines have in common goes. The first line counts from where the selection begins only if it begins in the
   indentation; otherwise the others are compared among each other.
4. A frame that agents draw goes if every line has it: `│`, `┃`, `▎` or `|` at the start with a space after it, and the same at the end.

- The menu of the right click has "Copy exactly", which does only the first, and so does Ctrl+Shift+C with a rectangular selection.
- If less than one line is selected, nothing is tidied.
- Lines that a program has cut itself, with a line end of its own, stay cut. Vein cannot know if they belong together.
- Chats copy as today: their text has no frame.

## Steps

Each is a pull request, and after each Vein is whole:

1. **Find, right click, bring back** (45, 46, 75, 49), which share the table of actions.
2. **Arrange, files, names, copying** (84, 61, 90, 59).

## Tests

- Find: letters in any order, no match, 500 agents, one that ends while its line is chosen, a held key, every action once, the table in the README.
- Bring back: any order of closing, moving, arranging and bringing back, many times at random. Nobody is in two places, nothing is replaced, no
  agent ends. Stopping: undone, not undone, two at once, the window closes, the server goes, the agent ends by itself.
- Right click: each kind of thing, one that goes while its menu is open, the edge of the window, the keyboard, a program that wants the mouse.
- Files: every way in which an agent names one, with spaces, `:42`, `:42:7`, `(42,7)`, `#L42`, in quotes, wrapped over two lines, other computers, devices, streams,
  scripts, one that was removed since.
- Copying: code of several languages, a box, a table, a list, a shell prompt, one line, empty lines, tabs, Chinese signs.
- The real window for each step, with pictures.

## Left to the builder

The names in the code, the exact widths and colours within Vein's design, and the order of the entries within the groups above.
