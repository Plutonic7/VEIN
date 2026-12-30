# The agent tree in a sidebar: design

Adds to `2026-12-30-orchestration-design.md`, and replaces what that says about the place and the shape of the diagram. What stands under "What was decided" is settled; the rest is a proposal of the author. Drawn in `docs/design/tree-sidebar/orderly.html`, layout 1.

## Why

Today the diagram covers the panes, and closes when an agent is opened. A person who leads many agents needs both at once: the picture of who works for whom, and the agent they are talking to. It has to be easy to organize and to understand.

## What was decided

- The diagram opens in a sidebar at the right, beside the panes.
- A press on an agent opens its tab or pane.
- It is a diagram of boxes joined by lines. The list at the left is the outline.
- Every level has a column of its own, and it is read from left to right.

## Goals

1. In two seconds: who needs me, who works for whom, what is done.
2. Orderly: one size of box, straight columns, straight lines. Where a box stands says what level it has.
3. Opening an agent leaves the diagram as it was.

## Not goals

- Moving boxes by hand, zooming, and starting or stopping agents here.
- A second outline, or a choice of several views.

## What must not happen

- A box moves because an agent changed its status, except that finished helpers are gathered in one box, see below. Else boxes move only when agents come, go, get their first helper, or are folded, and when the width changes.
- The sidebar makes a pane narrower than the smallest pane, or changes how the panes are arranged once it is closed.
- An agent that needs the person is hidden without a sign of it.

## Approaches

| Layout | For and against |
| --- | --- |
| **Columns, from left to right (chosen)** | A real tree that shows all teams at once. Three levels need about 400 points of width. |
| One team at a time, others as tabs | The calmest, but never shows all teams. |
| A card for each team, without lines | Compact, but teams in teams are boxes in boxes, and it is hardly a tree. |
| A lead above its helpers, wrapped to the width | Was drawn and turned down: boxes began at different places and lines went around them. |
| Indented tree, or groups by status | The first is what the list at the left is. The second hides who works for whom. |

## The sidebar

- The tree sign in the title row opens and closes it, as today. It starts 400 points wide. Its left edge can be dragged, from 280 points to what the panes can spare. Whether it is open and how wide are kept in `window.json`. If the panes need room, it gets narrower first, down to 280, and is as wide as before when they need it no more.
- A sign in its head makes it large: it takes all the room of the panes, as the diagram does today. The same sign makes it small again, and so does opening an agent.
- If that is not enough to keep every pane at its smallest size, the sidebar lies over the panes, and opening an agent closes it. That is the only case in which it closes by itself.
- The window's own buttons are at the right of its head. Below the head is one row: "1 needs you", if so, and how many are working.
- Escape closes what is open in its lower part, then makes it small. It never closes the sidebar while a pane has the focus, because Escape belongs to the terminal there.

## The diagram

- **Columns.** Leads, and agents on their own, are in the first column, their helpers in the second, the helpers of those in the third, and so on. The columns have the headings "Lead", "Helpers", "Their helpers", then "Level 4", which stay in sight when the diagram scrolls.
- **Boxes** all have one size at a time, 8 points apart. They share the width evenly between the columns there are, from 88 to 200 points each, with 20 points between columns. If they do not fit even so, the diagram scrolls sideways; the large view has room for more.
- **Rows.** The first helper stands beside its lead, the others straight below. A team takes as many rows as its largest part needs, and the next one begins below it, after a faint line. The order is that in which the agents were started. Agents on their own come after the teams.
- **Lines** go straight from a lead to the middle of the gap, down, and straight to each helper.
- **In a box** are the name and one line: the sign of the status with what the agent does and since when, or, for one with helpers, "3 of 5 done". "Needs you" goes before both. If someone hidden below needs the person, the line says "1 needs you". Boxes of 160 points and more have a third line, all of them: the task, the result or the question.
- **Finished helpers.** More than two finished helpers of one lead, without helpers of their own, are one box "3 done", the last of its team. A press shows them.
- **Folding, guests and tasks** are as in the other design. The sign that folds is at the right of a box, at the line that goes out of it.
- **The agent in the focused pane** is marked in red as in the list, and scrolled into sight when the focus changes, unless the pointer is on the sidebar.

## Pressing and pointing

- A press on a box opens the agent as the list does: in its space and tab once there are tabs, else in its pane, or in the focused one. The conversation of a subagent opens as it does now. A guest has nothing to open.
- **The lower part** of the sidebar shows more of the agent under the pointer, or that has the keyboard: its whole task, result or question. It has a fixed height of about four lines, so that nothing jumps, and is there only while the sidebar is at least 480 points high.
- "1 needs you" opens the list of questions in the lower part, which then takes up to half of the height. The messages of two agents and the plan of a lead open there too, one at a time. An answer is given only there.
- **Messages.** While two agents talk, and for up to a minute after, a line shows it: between a lead and its helper it is the line that is there, in red; between others it is a line in the gap at the right of their column. The lower part says for the agent that it is about "3 messages with login tests", and a press on that opens them there.

## Sizes that have to work

1240 x 760 with one, two and three panes, 560 x 300, and the large view; 3, 12 and 60 agents; four levels deep.

## Tests

- Placing: no two boxes overlap, all of one level begin at the same x, all have one size, no line goes through a box, and each is joined to its lead, for made-up trees of all these sizes and at widths from 280 to 1600.
- A change of status, time or text moves no box.
- Opening an agent keeps the sidebar, its folds and how far it was scrolled.
- Closing the sidebar gives back the panes exactly as they were.
- One that needs the person and is folded, or out of sight, is still counted and marked.
- In the real window: pictures at the sizes above, dragging the edge, and an idle window that stays idle.

## Left to the builder

The names in the code, exact gaps, the signs for large and small, and how the pointer's agent is found without drawing the window more often.
