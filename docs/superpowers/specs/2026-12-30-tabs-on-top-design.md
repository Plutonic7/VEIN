# Tabs in the top row, folders in the list: design

Status: written on 2026-12-30. Being built, see `docs/superpowers/plans/2026-12-30-vein-13-tabs-on-top.md`.

What marks a decision: **(owner)** was chosen by the owner of Vein in the conversation on 2026-12-30. Everything else is a
proposal of the author, and approved with this document. The mockup to click through is
`docs/design/spaces/tabs-on-top.html`. Where it and this document differ, this document counts; the differences are listed
under "Where the mockup differs".

It changes `2026-12-30-tabs-and-spaces-design.md`. Its spaces stay as they are and are already in Vein. Its part "Tabs" was
built on the branch `tabs` (ca02be7) and never merged; what of it stays and what goes is under "What is there already".

## Why

With tabs in the list on the left, that list had two jobs: which agents there are, and what is open. After trying it, the
owner wanted tabs at the top, so that the list can show agents by the folder that they work in.

- **Left:** what there is. Spaces, and below them the agents of the chosen one, by folder.
- **Top:** what is open in that space.
- **Right,** when it is opened: the agent tree, with who started whom. It does not change.

## Goals

1. The tabs of the chosen space are in the top row of the window. (owner)
2. Spaces keep a section of their own above the agents. (owner)
3. Another space has other agents and other tabs. (owner) Coming back changes nothing: the same tab, panes and focus.
4. The agents of a space stand below the folder or worktree that they work in. (owner)
5. Every open tab takes one place in the row, also with a single pane. (owner)
6. An agent can run without a tab, and is found in the list.

## Not goals

- Moving tabs or agents with the mouse.
- A tree of all files, or folders in which no agent works.
- Commands for spaces and tabs. `vein ls` and the others know of neither.
- A setting for where the tabs are.

## What must not happen

- Closing a pane or a tab, or switching anything here, ends an agent or loses a message that was being written.
- Opening an agent takes another one out of its pane.
- An agent is in no list. Each one is in exactly one space and below exactly one folder, also without a tab.
- An agent that needs a person is not noticed because it is in another space or tab, or in a closed folder.
- A state is told by colour alone.
- Asking git about a folder holds up the window.

## Approaches

**Where tabs and folders are**

| Approach | For and against |
| --- | --- |
| Tabs in the list, as on the branch `tabs` | Finished. The list has two jobs and no place for folders. |
| Tabs on top, and one tree of spaces, folders and agents | All projects at a glance. The list gets long, and spaces were no longer apart. Shown as a mockup and turned down. (owner) |
| **Tabs on top, spaces apart, folders below (owner)** | Each place has one job. A tab with several panes has one row less height for them. |

**How to build it**

| Approach | For and against |
| --- | --- |
| **On top of the branch `tabs` (proposed)** | How tabs are kept, switched, named and written to `window.json` is there, tested and reviewed. Its way "I make them" already lets an agent be in no tab. What is drawn changes, and the other way and the setting go. |
| Anew from `main` | No detour in the history. The same rules and tests are written twice. |
| Both places, as a setting | Everybody gets their way. Two of everything to draw and test, for a way that the owner did not choose. |

## The window

```
^ Vein   tree sync gear | ~ fix login + fix the cart | ~ add search x | +          ... - [] x
Spaces                + +----------------------------+---------------------------------------
  shop      1 needs you | ~ fix login         ...  x | ! fix the cart                 ...  x
  website     1 working |                            |
  notes                 |                            |
----------------------- |                            |
Agents in shop        + |                            |
v main folder           |                            |
  v ~ fix login         |                            |
      find the callers  |                            |
      2 done            |                            |
    ! fix the cart      |                            |
v dark-mode             |                            |
    o dark mode         |                            |
```

## The top row

From the left: the tabs, the plus, a free part, the "…" of a tab with one pane, and the three buttons of the window.

**A tab** shows a sign for its state, its name, the red star if there is news in it, and a cross.

- *State:* that of the agent in it that matters most: needs you, then working, then idle, then ended. If one needs a person
  the sign is an amber drop. A tab that is not shown is then amber as a whole; the shown one stays wine red.
- *Name:* that of its agent; with two "fix login + fix the cart"; with more "fix login + 2 more"; "New tab" without one. A
  person can give it another with a double click or F2, and an empty name gives the usual one back.
- *Width:* as its name needs, from 96 to 230 points. A longer name is cut and is whole in the tip.
- *The cross* is there on the shown tab and under the pointer. A press with the middle button closes too.

**A full row** scrolls, with the wheel and with an arrow at each end. The plus and the "…" stay in place. The shown tab is
always scrolled into view. At least 40 points of the row stay free, to move the window by.

**One pane** has no header of its own: the tab has its name and state, and the "…" at the right of the row is its menu.
**Several panes** each have their header, as today. Showing only one of them for a while keeps its header, because there is
the way back. "Review", which a header shows under the pointer, is in the menu for a single pane.

**With no tabs** the row has only the plus, and below it stands "Nothing is open in shop" with a button for a new agent.

What free place in the row there is moves the window, and a double press makes it large, as today. The buttons of the
window belong to the row and no longer to the pane at the top right. The panes, the review and the agent tree begin below it.

## Tabs

A tab belongs to one space and has one arrangement of panes. An agent is in one tab at most, and may be in none.

| What a person does | What happens |
| --- | --- |
| Clicks an agent that is open | Its tab is shown, with the focus on it |
| Clicks one that is not open | It goes into the empty pane that has the focus, else into a new tab at the right end |
| Presses "beside", at an agent under the pointer | It comes out of its tab, if it has one, and stands beside the focused pane. Without room the button is dim and says so |
| Presses the plus in the row | A new tab with an empty pane: start an agent, or choose one that is not open |
| Starts an agent | It opens as one that was clicked and is not open |
| Splits a pane | An empty pane, which offers a new agent and those of this space that are not in this tab |
| Chooses "Move to a tab of its own" in the menu of a pane | A new tab right after this one, and it is shown |
| Closes a pane | The agent runs on in no tab. With its last pane the tab goes |
| Closes a tab | All its agents run on in no tab. The tab before it is shown, else the next, else "Nothing is open" |
| Removes an agent, or moves it to another space | Its pane goes, as when it is closed. A moved one gets a tab in the other space |

An agent that was started elsewhere, with `vein run` or by another agent, only appears in the list. No tab is opened and
none is changed.

**Subagents.** A click on one opens its conversation beside its agent, in that agent's tab, which is made if there is none.
Without room it takes the place of another subagent's conversation there, else it gets a tab of its own.

**A hidden tab** costs nothing, as on the branch: the window tells the server that it does not show those threads.

**The setting "Tabs" goes.** There is one way. A file that has the setting is read as if it had not.

## The list

**Spaces** stay as they are: name, how many need a person or are working, star, cross for one without agents, at most a
third of the height.

**Agents in …** has the agents of the chosen space below their folders.

- *A folder* is a checkout: the main folder of the space, or a worktree of its repository, whoever made it. What counts is
  where the agent was started. One that was started deeper inside a checkout stands below that checkout, and its tip has
  the whole path. A space without git has only its main folder.
- *Only folders with agents* are listed, the main folder first, then the others in the order in which they came.
- *Names:* "main folder", and for a worktree the last part of its path, with a branch as its sign. Its tip has the path,
  and the branch where Vein made the worktree.
- *No folders to see:* if all agents are in the main folder, they stand there without it.
- *The arrow* closes a folder, and the number of its agents stands in it then. Vein remembers which ones are closed. An agent
  in a closed folder that needs a person, has news or has the focus is shown anyway.
- *The plus* at a folder under the pointer opens the form for a new agent with that folder filled in.

**An agent** takes one line of 30 points instead of two: arrow, state, name, star, logo. The line below it said the folder,
which stands above it now. Its tip has the folder, "Terminal" or "Chat", and its state in words. "Needs you" is told by a
sign of its own beside the colour, and in words at the space. The name is white for an agent that is open and grey for one
that is not; a screen reader hears "open".

**Agents that others have started** stand below the one that started them, as today, if both are in the same folder. Else
they stand below their own folder, and the agent tree says who started them. Subagents stand below their agent.

## Keys

| Keys | What they do |
| --- | --- |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous tab of this space. Today: the next agent in the list |
| Ctrl+Shift+T | New tab |
| Ctrl+Shift+W | Closes the pane, and with the last one the tab |
| Ctrl+Shift+J | Next agent that needs a person, first in this space, then in the others. It opens if it is not open |
| F2 on a tab, left and right on a tab | Its name; the tab beside it |

The others stay, also Ctrl+Alt+Page Down and Page Up for the spaces. The README has the list.

## Coming back

`window.json` keeps what the branch `tabs` writes, and in addition the closed folders. Empty panes, empty tabs and subagents
are left out. The order of the tabs and the names that a person gave are kept.

With a file from Vein 0.14, each space gets one tab with the panes that it had. A space that was never shown opens the
agent that most needs a person. One in which everything was closed says so when it is shown again.

## What is there already

On the branch `tabs`:

| Part | What becomes of it |
| --- | --- |
| `app/tabs.blood`, `app/spaces.blood`, `app/saved.blood` | Stay. The branches for `by_hand` go, and what it did is the only way. After the last tab closes, none is made in its place |
| `app/list.blood`, `app/draw_list.blood` | The headings, "In no tab", "+ New tab" and the line for a shared tab go. Folders come |
| `app/settings.blood`, `app/draw_settings.blood` | The setting goes |
| `app/draw.blood` | The header is only drawn for several panes. A new file draws the row |
| `app/frame.blood`, `app/layout.blood`, `app/model.blood` | Panes begin below the row. What made room for the buttons in a header (`under_buttons`, `is_tight`) goes |
| `app/draw_review.blood`, `app/draw_tree.blood` | Begin below the row, and their heads no longer leave room for the buttons |
| Tests of naming, sharing, saving and held keys | Stay, or say the new way |

The folder of an agent is known without asking git more often. For a worktree that Vein made it is in the thread
(`Tree.path`, `Tree.branch`). For all others Vein already asks git once for the top of the checkout (`--show-toplevel`) and
only throws the answer away; it has to be kept. Until git has answered, or if it does not, the agent stands below the main
folder. Nothing changes in the server, the commands or what they say to each other.

## Where the mockup differs

- The main folder is called "main" there. That would be taken for the branch, which can be another one.
- A click on an agent makes a new tab there even if an empty pane has the focus.
- It has no star on tabs, no "Ended", no tips with the folder, and at most three panes in a row.
- The agent tree, sync, settings, minimize and close do nothing there.

## Steps

The pull request with Vein's own window buttons comes first, because the row is drawn beside them. Then two, and after each
one Vein is whole:

1. **Tabs in the top row.** The branch `tabs` with the row, one way instead of two, and without the setting. The list is as in
   0.14, where the second line of an agent says its folder.
2. **Folders in the list,** and with them agents in one line.

After that the Vein skill gets its lines about spaces, folders and tabs.

## Tests

- Every agent is in one space, below one folder and in at most one tab, after any row of opening, "beside", splitting,
  closing, moving and removing. A test tries many at random; the same kind of test found a real error in the mockup.
- No action here asks the server to end a thread, and a message that was being written is still there afterwards.
- Someone who needs a person is seen: in another space, in another tab, in none, in a closed folder.
- Which folder: the main one, one inside it, a worktree of Vein, one made with git, a submodule, no repository, git that does
  not answer, an agent started by another in the same folder and in another one.
- The row: one tab, none, more than fit, a long name, the smallest window, and 100% to 200% size. The shown tab is in view, the
  buttons of the window stay free, and there is a place to move it by.
- A single pane has no header and its terminal has the height that it has today.
- `window.json`: written and read, damaged in one part, from 0.14, with closed folders that are gone.
- In the real window: two spaces with two agents each, there and back.

## Left to the builder

The names in the code, how closed folders are stored, the look of the row and of the folders within Vein's design and the
mockup, and the wording of tips.
