# Tabs and spaces: design

**Partly out of date:** where tabs are, how they come about and how the left side looks is now in
`2026-12-30-tabs-on-top-design.md`. What this document says about spaces still counts.

What marks a decision: **(Quinn)** was chosen by Quinn in the conversation on 2026-12-30. Everything else is a proposal of
the author, and approved with this document. A mockup to click through is in `docs/design/spaces/tabs.html`; it shows
behaviour, not colours or spacing.

## Why

Quinn worked on two projects at once and had one list and one arrangement of panes for both. And with many agents running,
the panes run out of room. So a **space** keeps a project apart, and a **tab** gives its agents more room.

## Goals

1. Choose a project on the left, and see only its agents, with their subagents in dropdowns just below. (Quinn)
2. Every agent can have the whole room for panes, and agents that belong together can share it.
3. Going to another project and back changes nothing: the same tab, panes and focus are there.
4. An agent that needs a person is noticed from any space.

## Not goals

- Commands for spaces and tabs, or agents that choose them. That would be for the server, see Approaches.
- Dragging agents, tabs or spaces in the list, and giving spaces other names than that of their folder.
- One window for each project.
- Following an agent that changes its folder while it runs. What counts is where it was started.

## What must not happen

- Closing a pane or a tab, or switching, moving or removing anything in this design, ends an agent or loses a message that
  was being written.
- Opening an agent pushes another one out of its pane, as it does today.
- An agent is in no list. Every thread is in exactly one space, and is shown there also when it is in no tab.
- Amber means anything but "Needs you", or a state is told by colour alone.
- A folder on a drive that does not answer holds up the window.

## Approaches

**What keeps track of spaces and tabs**

| Approach | For and against |
| --- | --- |
| **The window (chosen by Quinn)** | Goes on from `window.json`. The server stays as it is, so nobody has to end agents for the update. Only the window knows of spaces, and with two windows the last change counts, as with panes today. |
| The server | Two windows always agree, and commands could use spaces. Server, commands and window all change, and the server has to restart, which ends every agent once. |
| One window for each project | Little to build, but the choice of project would not be on the left of one window. |

**Where tabs are**

| Approach | For and against |
| --- | --- |
| **In the list of agents (chosen by Quinn)** | The panes keep the full height, and the list says who shares a tab. The list is longer. |
| In a row above the panes | The left side stays simpler, for one row of height. |

**How an agent gets into a tab**

| Approach | For and against |
| --- | --- |
| **Every agent has its own (chosen by Quinn as the standard)** | Nothing to look after. A group has no name. |
| **A person makes the tabs (chosen by Quinn as a setting)** | Names and order are up to the person, who also has to keep them tidy. |

## The left side

```
^ Vein              tree  gear      ^ Vein              tree  gear
Spaces                       +      Spaces                       +
  shop            2 working           shop            2 working
  blog          1 needs you           blog          1 needs you
  notes                               notes
------------------------------      ------------------------------
Agents in shop               +      Agents in shop               +
| v fix login       Working         Login
|     find the callers              v fix login         Working
|     check the tokens                  find the callers
|     2 done                            2 done
|   login tests     Idle              login tests       Idle
  > add search      Working         Search
    update readme   Idle            > add search        Working
                                    In no tab
                                      update readme     Idle
                                    + New tab

  Tabs: One for each agent            Tabs: I make them
```

**Spaces** stand in the order in which they came. Those of agents that come together stand in the order of the agents,
whichever answer of git is first; until the pointer has left the list, a late one stands below. The chosen one is marked. At its right a space says one thing: how many
agents need a person, in amber, else how many ask something, have failed or are working, of which it says the first that is so. A space that is opened for the first time shows the first agent that this counts. The red star for news, which threads have today, is there too
when an agent in it has some. If there are many spaces, their part scrolls and never takes more than a third of the height.
The tip of a space is its whole path.

**Agents in …** has the threads of the chosen space, as today with status and star, and a plus for a new one.
The plus in the title row goes away. The button for the agent tree stays, and the tree still shows all agents of all spaces.

**Dropdowns.** An agent that has started others has an arrow. Below it are:

- agents that it started with `vein run`, if they are in the same space;
- subagents of Claude Code that are running;
- one line such as "2 done" for the finished subagents. A click on it lists them.

A dropdown is closed at first, with the number of running ones beside the arrow, and Vein remembers which ones a person
opened. An agent in a closed dropdown that needs a person, has news or has the focus is shown anyway.

## Spaces

**What a space is.** A folder. For everything in a git repository it is the folder of the main checkout, also for its
worktrees, whether Vein, git or another program made them. It is called by the last part of the
path, with the part before it if two spaces would have the same name, and `~` for the person's home folder.

**Which space an agent is in** is decided once, when the window first hears of the thread:

1. If it was started by an agent in the very same folder, the space of that agent.
2. If its folder is in a git repository, the space of that repository. A submodule is a repository of its own. If the home
   folder itself is a repository, that only counts for agents started right there.
3. Else the space whose folder is the closest one around it. The home folder only counts for itself, not for all in it.
4. Else a new space for its folder.

So an agent is in the project that it works in, whoever started it (Quinn). An agent whose starter is in another space
stands at the top of its list.

**How a space comes and goes.** By itself with the first agent in a new folder, or with the plus beside "Spaces", which asks
for a folder. A folder inside a repository gives the space of the repository, and one that has a space already only chooses
it. A space stays when its agents are gone and when the server or Windows restarts. One without threads has a faint cross,
which takes it off the list. The folder itself is never touched.

**Moving an agent.** The "…" menu of a pane gets "Move to space", with the other spaces and "Another folder…". The agent,
and the agents of the same space that hang below it, go there, and the window shows it there. Its folder does not change.

**Choosing a space** shows the tab that was last shown in it, with its panes and focus. A space with no agents
says so and offers a new one. One where nothing is open says that, as the window does today.

**An agent that was not started in this window**, with `vein run` or by another agent, only appears in the list, or as a
new space there. What is shown does not change.

**A new agent** from the plus or with Ctrl+Shift+N starts with the folder of the chosen space filled in. From an empty pane
it is the folder of the agent that was split, as today. If the person types a folder of another project, the agent goes to
that space, and the window shows it there.

## Tabs

**Out of date:** there is no setting for tabs any more. What is current is in `2026-12-30-tabs-on-top-design.md`.

A tab belongs to one space and has one arrangement of panes, with everything that panes can do today. An agent is in one
tab at most.

**One for each agent** is the standard.

- A new agent has a tab of its own and with it all the room.
- Clicking an agent shows its tab with the focus on it.
- "Beside", at the right of an agent under the pointer, brings it into the shown tab: to the right of the focused pane,
  else below it. If there is no room for either, the button is dim and says so.
- Splitting a pane gives an empty one, as today. It offers a new agent and the agents of this space that are not in this
  tab. While it has the focus, a click on an agent in the list puts it there. It goes away when another tab is shown.
- Agents that share a tab stand together in the list, where the first of them would be, with a line at their left. One that
  shares a tab without the agent that started it stands with its tab and not in the dropdown.
- Closing a pane gives its agent a tab of its own again. An agent that is alone in its tab has no button for that.

**I make them** differs in this:

- Every tab has a heading with its name. "+ New tab" below the list makes an empty one, which shows an empty pane.
- A tab takes the name of its first agent until a person gives it another, with a double click on the heading or F2.
- A new agent, or one from no tab, opens in the focused empty pane, else in a new tab.
- A closed pane leaves its agent under "In no tab", or in the dropdown of the agent that started it. A tab stays when its last
  agent has left.
- The cross at the heading closes the tab. Its agents are then in no tab, and the tab before it is shown, else the next.

**When a thread is removed**, its pane goes. If it was alone in the shown tab, the tab before that one is shown, else the next.

**The setting** is called "Tabs", with "One for each agent" and "I make them", and is kept in `settings.json`. It is the
sixth in a box that was meant for five; Quinn asked for it. "Restore defaults" counts it too, and the box still has to fit
as its own design says. A change works at once. Tabs that exist stay as they are. Going to "I make them", each tab gets its
name. Going back, empty tabs go, and agents in no tab get one. Names are kept for the next change.

**Subagents.** A click on one opens its conversation beside its agent, in that agent's tab. If there is no room, it takes the
place of another subagent's conversation there, else it is shown alone until something else is opened. Closing it only closes
it.

**A hidden tab** costs nothing: the window tells the server that it no longer shows those threads, as with a closed pane
today, and asks again when the tab is shown. Its terminals keep their size until then. What was being written in a chat is
there again. How far a terminal was scrolled back is not kept.

## Keys and signs

| Keys | What they do |
| --- | --- |
| Ctrl+Shift+N | New agent in the chosen space |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous agent in the list of the chosen space, also those in closed dropdowns |
| Ctrl+Shift+J | Next agent that needs a person, first in this space, then in the others |
| Ctrl+Alt+Page Down, Ctrl+Alt+Page Up | Next and previous space, if there is more than one |
| Ctrl+Shift+W | Close the pane; does nothing for an agent that is alone in its own tab |

The others stay. The taskbar button flashes as today, for every agent that is not in the shown tab or whose window is not
in use. The number in the window's title counts all spaces. An agent in the tree opens in its space and tab.

## Coming back

`window.json` keeps the spaces and the chosen one, and, together with which server it was, the space of each thread, the
tabs of each space with their panes, focus and name, and the open dropdowns. After a restart of the server only the spaces
are used, because the threads are other ones. Threads that are gone, empty panes and subagents are left out. A part that
makes no sense is left out too, and the rest counts.

Without a chosen space, the window shows the one with the agent that most needs a person. A file from before this
version has one arrangement: each space gets a tab with those of its panes that belong there.

## Limits, also for the README

- An agent stays in the space where it was started, even if it goes to work in another folder. It can be moved by hand.
- Two windows share one file, and the last change counts.
- Commands such as `vein ls` do not know of spaces and tabs.

## Steps

Two pull requests. After each one Vein is whole.

1. **Spaces and the left side**, with dropdowns, moving, keys and `window.json`. Each space has one arrangement for now, in
   which opening an agent works as it does today.
2. **Tabs**, with the setting.

They build on the window without a title bar and on the icons that Quinn has approved, both on branches of their own at the
time of writing. The window's own buttons are in the header of the pane at the top right, so tabs in the list are not in
their way.

## Tests

- Which space: a repository, a folder in it, a worktree of Vein and one made with git, a submodule, no repository, the
  home folder, a helper in the same folder and in another one, paths that differ only in case or slashes, a folder that is gone.
- Every thread is in exactly one space and at most one tab after opening, "beside", closing, moving, removing, and changing
  the setting both ways.
- No action here asks the server to end a thread. Opening one never takes another out of the shown tab.
- A chat keeps its unsent message when its tab or its space is left.
- Someone who waits is seen: in another space, in another tab, in a closed dropdown.
- `window.json`: written and read, damaged in one part, from another server, from before this version.
- In the real window: two projects with two agents each, there and back, with the panes, focus and text as they were.

## Left to the builder

The names in the code, how spaces and tabs are stored, how Vein finds the repository without holding up the window, the look
of rows, headings and the line of a shared tab within Vein's design, and the wording of tips.
