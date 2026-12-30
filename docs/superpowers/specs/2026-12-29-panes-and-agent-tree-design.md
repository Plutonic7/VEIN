# Split panes and the agent tree: design

## Why

Quinn runs several agents at once, mostly Claude Code in terminals, and wants two things: to arrange terminals side by side and above each other, as in herdr, and to see at a glance which agents run and which subagents they have, as a tree in which a click leads to the agent.

Today the window has at most four columns of equal width, and a subagent that Claude Code starts by itself is not visible anywhere in Vein.

## Goals

1. **Panes.** Any pane can be split to the right or downwards, borders can be dragged, and the arrangement comes back with the window.
2. **Agent tree.** A diagram of all agents with the ones they started below them, up to date while it is open. A click opens the agent's terminal or chat.

Two pull requests, in that order.

## Not goals

- Tabs, zooming one pane, swapping panes by dragging, and changing a pane's size with the keyboard.
- Subagents of Codex and other agents that run in a terminal. Nothing there announces them.
- Typing to a subagent. It has no terminal of its own.
- Starting, stopping or rearranging agents in the diagram.

## What must not happen

- Closing, splitting or moving a pane ends an agent or loses a message that was being written.
- Vein changes Claude Code's settings files, or turns off hooks that a person has set.
- A slow or missing Vein server holds up Claude Code or one of its subagents, or sends it back to work.
- The diagram shows an agent as running when nobody knows whether it is.

## Approaches

**Panes**

| Approach | For and against |
| --- | --- |
| **A tree of rows and columns (chosen)** | Any arrangement that splitting can make. Dragging a border changes two neighbours only. |
| A grid with a fixed number of cells | Simple, but a tall pane beside two short ones does not fit. |
| Free windows inside the window | Everything is possible, and a person has to tidy up. |

**Subagents of Claude Code in a terminal**

| Approach | For and against |
| --- | --- |
| **Hooks that Vein adds when it starts `claude` (chosen)** | Claude Code says itself when a subagent starts and stops. Added with `--settings`, on top of the person's own, for that run only. |
| Watch the files that Claude Code writes | Nothing to add, but start and end would be guesses. |
| Read the screen | Breaks whenever Claude Code looks different. |

## Panes

**Splitting.** Two small buttons in the header of every pane split it to the right and downwards; Ctrl+Shift+D and Ctrl+Shift+S do the same to the focused pane. The pane gives half its place to a new, empty one, which gets the focus. If half is too little, the panes of that row or column share it equally. If that is too little as well, the buttons are dim and the keys do nothing. A pane is never made narrower than 320 points or lower than 160 with its header.

**An empty pane** offers "New agent" and a list of the threads that are not open. Whatever is opened next goes there, also from the sidebar. A new agent starts in the folder of the pane that was split.

**"Beside"** in the sidebar puts a thread to the right of the focused pane, else below it, else in its place. An empty pane that has the focus is filled instead.

**Borders** between panes can be dragged and stop where a pane would get too small. The pointer shows the direction.

**Moving.** Ctrl+Alt+arrow moves the focus to the pane on that side. Ctrl+Shift+arrow would be the obvious choice, but selects words in shells and text fields.

**Closing** a pane, or removing its thread, gives its place to the pane before it in the same row or column, or to the one after it if it was the first. The focus goes there too. The thread keeps running.

**Coming back.** The arrangement and the focused pane are kept in `window.json` in Vein's home folder, together with which server it was. After a restart of the server its threads are other ones, so then the arrangement is not used. Threads that are gone and empty panes are left out. If nothing is left, or the file cannot be read, the window opens the thread that most needs a person, as today. With two windows the last change counts. The size of the window itself is not kept.

## Agent tree

**What was tried.** With Claude Code 2.1.358 on Windows and hooks from `--settings`, `SubagentStart` came with `agent_id` and `agent_type` for each subagent, and `SubagentStop` with the path of its conversation as well. Three things follow:

- `SubagentStop` came twice for the same subagent. A second one must change nothing.
- The start does not say what the subagent is for. That is in `agent-<id>.meta.json` beside its conversation (`description`), and may come a little later.
- A subagent can be resumed, and then starts again under the same `agent_id`.

**How Vein hears of it.** When Vein starts Claude Code in a terminal, it adds `--settings` with hooks for these two events that run `vein` itself. If the person gave `--settings` too, Vein adds nothing and the diagram says that subagents are not shown. The command reads the event, passes it to the server that `VEIN_THREAD` belongs to, prints nothing and always ends with 0 within two seconds, also when no server answers. In chats, Claude Code's own messages say the same without hooks.

**The diagram** takes the place of the panes, like a review, with a button above the list and Ctrl+Shift+G. Boxes hold the name, the status and the program; lines lead from an agent to those it started. Agents with no parent stand side by side at the top. It scrolls when it does not fit.

**A click** on an agent with a thread opens it and goes back to the panes. A click on a subagent opens its conversation, read-only: messages and tool calls, following along while it runs.

**Ends.** A finished subagent turns grey and stays until its parent's thread is removed. When the program of a thread ends, its subagents have ended too. The server keeps this in memory.

**Limits**, also in the README: threads that ran before the update show no subagents; the built-in subagent that reads web pages does not announce itself; an administrator can forbid hooks.

## Left to the builder

How the panes are stored, the look of the buttons and boxes, how the diagram is laid out, and the names of messages between window, command and server.
