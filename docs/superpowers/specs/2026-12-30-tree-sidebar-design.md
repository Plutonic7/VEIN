# The agent tree in a sidebar: design

Adds to `2026-12-30-orchestration-design.md`, and replaces what that says about the place and the shape of the diagram. What stands under "What was decided" is settled; the rest is a proposal of the author. Drawn in `docs/design/tree-sidebar/`.

## Why

Today the diagram covers the panes, and closes when an agent is opened. A person who leads many agents needs both at once: the picture of who works for whom, and the agent they are talking to. It has to be easy to organize and to understand.

## What was decided

- The diagram opens in a sidebar at the right, beside the panes.
- A press on an agent opens its tab or pane.
- It is a diagram of boxes joined by lines. The list at the left is the outline.

## Goals

1. In two seconds: who needs me, who works for whom, what is done.
2. Nothing scrolls sideways, at any width. Long trees scroll downwards.
3. Opening an agent leaves the diagram as it was.

## Not goals

- Moving boxes by hand, zooming, and starting or stopping agents here.
- A second outline, or a choice of several views.

## What must not happen

- A box moves because an agent changed its status. Boxes move only when agents come, go, get their first helper, or are folded, and when the width changes.
- The sidebar makes a pane narrower than the smallest pane, or changes how the panes are arranged once it is closed.
- An agent that needs the person is hidden without a sign of it.

## Approaches

| Layout | For and against |
| --- | --- |
| **Boxes joined by lines, wrapped to the width (chosen)** | Shows the workflow as a picture. Needs more height than a list. |
| Indented tree | Most compact, but it is what the list at the left already is. |
| Groups by status | Quickest to see who waits, but hides who works for whom. The button "1 needs you" does that part. |

## The sidebar

- The tree sign in the title row opens and closes it, as today. It starts 320 points wide. Its left edge can be dragged, from 280 points to what the panes can spare. Whether it is open and how wide are kept in `window.json`.
- A sign in its head makes it large: it takes all the room of the panes, as the diagram does today. The same sign makes it small again, and so does opening an agent.
- If the window is too narrow to keep every pane at its smallest size, the sidebar lies over the panes, and opening an agent closes it. That is the only case in which it closes by itself.
- The window's own buttons are at the right of its head. Below the head is one row: "1 needs you", if so, and how many are working.
- Escape closes what is open in its lower part, then makes it small. It never closes the sidebar while a pane has the focus, because Escape belongs to the terminal there.

## The diagram

- **Direction.** A lead is above, those that it started are below it, joined by lines.
- **Wrapping.** Helpers stand side by side, and those that do not fit go to a next row, joined by a line at the left. A helper with helpers of its own stands there with its whole branch, on a slightly lighter ground, after those without. The same rule makes two columns at 320 points and one wide tree in the large view.
- **Agents without helpers** stand side by side after the trees.
- **A box** is 128 points wide and has the name, what the agent does and since when, and for a lead how far its branch is: "3 of 5 done", or "1 needs you" if someone hidden below it does. When there is room for boxes of 200 points without another row, they are that wide, and have the task, the result or the question as well.
- **Finished helpers.** More than two finished helpers of one lead, without helpers of their own, are one small box "3 done". A press shows them. So a long job stays small.
- **Folding, guests and tasks** are as in the other design.
- **The agent in the focused pane** is marked in red as in the list, and scrolled into sight when the focus changes, unless the pointer is on the sidebar.

## Pressing and pointing

- A press on a box opens the agent as the list does: in its space and tab once there are tabs, else in its pane, or in the focused one. The conversation of a subagent opens as it does now. A guest has nothing to open.
- **The lower part** of the sidebar shows more of the agent under the pointer, or that has the keyboard: its whole task, result or question. It has a fixed height of about four lines, so that nothing jumps, and is there only while the sidebar is at least 480 points high.
- "1 needs you" opens the list of questions in the lower part, which then takes up to half of the height. The messages of two agents and the plan of a lead open there too, one at a time. An answer is given only there.
- **Messages.** A line joins two agents while they talk, and fades within a minute. Pointing at a box shows all its lines. Always drawing all of them would cross the boxes in a narrow diagram. A press on the number on a line opens the messages.

## Sizes that have to work

1240 x 760 with one, two and three panes, 560 x 300, and the large view; 3, 12 and 60 agents; four levels deep. If two boxes do not fit in a row at some depth, there is one.

## Tests

- Placing: no two boxes overlap, none is outside of the width, each is joined to its lead, for made-up trees of all these sizes and at widths from 280 to 1600.
- A change of status, time or text moves no box.
- Opening an agent keeps the sidebar, its folds and how far it was scrolled.
- Closing the sidebar gives back the panes exactly as they were.
- One that needs the person and is folded, or out of sight, is still counted and marked.
- In the real window: pictures at the sizes above, dragging the edge, and an idle window that stays idle.

## Left to the builder

The names in the code, exact gaps, the signs for large and small, and how the pointer's agent is found without drawing the window more often.
