# Who needs you: design

Status: written and built on 2026-12-31, as 0.21.0. Where building it changed something, this text says what is true now.

What marks a decision: **(owner)** was chosen by the owner of Vein on 2026-12-30, from a list of proposed changes. Everything else is a
proposal of the author. The numbers are those of that list. It builds on what each agent does (`2026-12-30-agent-states-design.md`) and on find,
menus and bringing back (`2026-12-30-getting-around-design.md`).

## Why

Vein knows which agent waits and what it asks, but one has to go and look: at a panel, in another space, or by changing the arrangement on the screen
for a visit of five seconds. Two agents called "tests" can ask for the same command in different folders, and nothing says which is which.

## Goals

1. Every question says where it comes from and how long it has waited (27). (owner)
2. The question that has waited longest is always in sight and can be answered there (17). (owner)
3. All agents of all spaces stand in one list, by whose turn it is (24). (owner)
4. One can look at an agent and answer it without opening it (33). (owner)
5. The head of a pane says in words what its agent does, with a line in the colour of its state (42). (owner)

## Not goals

- Answering by itself, or suggesting an answer.
- A new place in the window beside list and tree.
- Commands of `vein`. The server gets nothing new, except the three mends named below.

## What must not happen

- A click or key meant for one question answers another.
- Text goes to an agent that is showing a menu or a question, or to a shell as a command.
- Looking at an agent changes its size, its arrangement, its focus or its state, or counts as having read its answer.
- Something moves on the screen while nothing works, or moves although the person has turned motion off in Windows.

## Where a question comes from (27)

A quiet line above each question: `shop / cart-fix · t7 · waits 4 min`. It is the name of the project's folder, the branch or else the folder in it, the
id, and the time since the agent began to wait.

- The folder is that in which the agent was started. Vein does not know another one, so the tip says "Started in" with the whole path, and the branch.
- The tip lies over what is there. Nothing in the list moves for it. The same line stands in the peek and in the list by turn.
- Without git: only the folder. Less than a minute: "waits less than a minute". A guest has its tool's name in place of the id.
- When there is little room, the project's folder is cut first, then the branch. The time always stays.

## Next (17)

At the foot of the list at the left, in every space, for whoever has waited longest of all that need the person:

```
Next                       2 more
fix login · waits 4 min
May it run npm test?
[Allow] [Deny]            Go there
```

- **Who.** First those that need the person (blocked), then those that asked something at the end of an answer; in each the longest wait first. An agent that is put away is left out.
- **What it stands for stays.** It changes only when that agent no longer waits, never because somebody else would now be first.
- **Buttons for the answer** under the same rules as in the list of questions: only where Vein has the whole question and all its choices, and only
  after the question has stood there for half a second. A question may take up to five lines in a window of at least 640 points of height, and two in a
  lower one. One that needs more lines, or more than three buttons, shows its start and only "Go there".
- For an agent that asked something at the end of its answer there is "Answer", which opens the peek with the field, and "Go there".
- "Go there" opens it as a click in the list does, in its own space. For a guest it opens its box in the agent tree.
- If nobody waits, there is nothing: no line, no empty box. It takes as much height as it needs, at most 200 points, and 132 in a window lower than
  640 points; the list above scrolls. In a window lower than 420 points it is one line:
  the name, the time and "Go there".
- A screen reader hears a new question once, politely, not each change of the minutes.

## By turn (24)

The agent tree gets a switch in its head: **Tree** and **By turn**. The second is another arrangement of the same panel, over all spaces:

| Group | Who |
| --- | --- |
| Needs you | needs you, asks you something, failed, ended with an error, unless put away; the longest wait first |
| Finished | done, and not looked at since; the newest first |
| Working | working, or busy in the background; the newest first |
| Idle | all others that have not ended |

- Each row has the sign, the name, where it is (the line of 27) and one line of text: the question, the reason, the last sentence of its answer, or its task while it works.
- Ended ones are not there; the last line says "3 ended" and shows them on a press.
- Subagents are not in it; their agent is. Guests are. A group with nobody has no heading. The headings have the number.
- Two chips at the top: "All spaces" and "This space". Vein remembers both switches in `window.json`.
- A row does not change its place while the pointer is over the list or a row has the keyboard, for up to 5 seconds after its state changed; its sign and words do.
- A click opens the agent as in the list, a right click has the same menu, Space peeks.
- "Hide", folding and the panel's width stay as they are. "2 need you" goes on opening the list of questions.

## Peek (33)

Space on an agent in the list, in the tree or by turn, "Peek" in its menu, or "Peek" in the field for finding. A card opens beside it:

- **Head:** sign, name, the line of 27, "Open" and "Close".
- **Body:** a question with its choices, as in the list of questions; or else the last answer of a chat; or else the last 12 lines of its screen, in the font of the terminal, without
  empty lines at the end. While the card is open they are asked for anew at most once a second, and only when something has changed.
- **Field:** "Write to fix login". Enter sends, Shift+Enter makes a new line. The text goes the same way as `vein send`, so the server refuses it when a
  question has come up in the meantime; then the text stays in the field and a line says why.
- **When there is no field:** while the agent asks for permission or a choice, for a program that is no agent, for a subagent, a guest and one that has ended. A line says why.
- **Who has one at all:** chats, and Claude Code and Codex in a terminal. Of any other agent in a terminal Vein does not surely see a question: a menu there can pass for idle,
  and the Enter after the text would choose something in it. The line says "Vein cannot see when this one asks something. Open it to type there." "Answer" in "Next" follows the same rule.
- While the agent works there is a field: "It reads this when it is ready."
- After sending, the card stays and says "Sent". Text that was not sent is kept for that agent until the window closes or the connection to the
  server is lost, and is there at the next peek. It goes with the connection because another server can have the same ids.
- Escape or a press elsewhere closes it, and the keyboard goes back to the row. Up and down in the list, with the card open and nothing written, go to the next agent.
- A card is for one agent, by its id. If it ends or goes, the card says so and has no field; the written text can still be copied. If that card closes, or none was open, a line at the
  bottom says "What you wrote to NAME was not sent". It has no "Copy": that line takes no press from what is below it.
- What the server refuses while the card is closed or shows somebody else is said there too: "Not sent to NAME: why". A screen reader hears "Sent", a refusal and "It asks something now".
- Looking does not mark an answer as seen. Sending does.

## The head of a pane (42)

At the right of the name: "working 4 min", "needs you 2 min", "asks you something", "failed", "done", "idle", "busy in the background". A line of 2 points stands at the
lower edge of the head, in the colour of the state.

- "done" is an answer that nobody has looked at yet; once the pane has the focus and the window is in front it becomes "idle".
- The minutes come only from the first full one on. When there is little room, first the time goes, then the words get their short form, then they go; the name keeps 90 points, as when an agent is stopped.
- The line: amber for needs you and asks, red for failed, light and moving slowly for working, broken in the middle for idle, none for a program that is no agent.
- It moves once across in 4 seconds, faintly. It stands still if Windows is set to no motion, if the window is behind others or closed to the bar, and when nothing works nothing is drawn anew.
  The cost: at most 10 pictures a second, and less than 1 percent of one processor core for four working panes. If that cannot be reached, it stands still and only its colour tells.
- As today, a tab with a single pane has no head. The tab says it.

## First: three mends in the server

An old report of a program inside a shell is taken for the state of the next one when (a) a changed size made the shell print something, (b) a full-screen program that
reported has left and another one started, (c) a failure was put away and the next program reports only `error`. All three are mended first, each with a test.

## Steps

One pull request. The first step is 27 with the mends and the head of a pane, then "Next", then by turn, then the peek.

## Tests

- 27: two agents with one name in two worktrees, no git, a long branch, a guest, less than a minute, hours.
- Next: who comes first; a change under the pointer; the half second; one that ends while it stands there; none; a low window; 140 percent.
- By turn: every state in its group, put away, finished and then looked at, a hundred agents, a row that must wait before it moves.
- Peek: each kind of agent; a question that comes up between two letters and at Enter; an agent that goes; another server; text kept; a held Space or Enter from before.
- Head: every state in wide and narrow heads; no motion; nothing drawn anew while nobody works, counted in a test.
- At random: no text and no answer ever reaches an agent other than the one on the card, and none reaches one that asks.
- The real window for each step, with pictures.

## Left to the builder

Names in the code, exact widths and colours within Vein's design, and the wording of rare lines.
