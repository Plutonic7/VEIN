# Move things with the mouse: design

Status: written on 2027-01-02. Number 74 of the changes that the owner of Vein picked on 2026-12-30. A simple first version. What is not in the task is a proposal of the author.

## Goals

1. A tab is dragged to another place in the row. A line shows where it will stand. The tab that is shown stays the one that is shown.
2. A pane is dragged by its head to the left, right, upper or lower edge of another pane of its tab. The place that it will have lights up.
3. An agent is dragged from the list to an edge of a pane, into an empty pane, or onto a space, which moves it there.
4. All of it can be done with the keys too.

## What must not happen

- A click becomes a drag, or the end of a drag becomes a click: no tab is shown, and no agent opened, because of it.
- An agent is stopped, started again, or in two places. Nothing here sends the server more than what the menus send.
- Something moves that the person did not mean, because the list or the tabs changed on the way.

## How it behaves

**Beginning and ending.** A press does what it did. After 6 points of movement it is a drag, and the press presses nothing any more. Letting go takes what is lit. Escape, another button, or another window in front ends it and nothing moves, and so does letting go anywhere else. Keys are for nobody meanwhile. If an agent comes, goes or ends, a tab or pane opens or closes, a box opens or the connection is lost, the drag ends, nothing moves, and a line says so.

**Where it lands.** In the row: between the two tabs whose middles are left and right of the pointer. Near an end of a row that is too long it scrolls. Over a pane: at the edge that is nearest, and in the middle of the pane nowhere, so that there is a place to change one's mind. What is lit is the place in the arrangement that would be taken, and not a drawing beside it. Without room, half of the pane is lit in grey and says "No room here". While one pane is shown alone it says "Show all panes first".

**Moving.** `App.move_tab`, `App.put_beside` and `App.move_to` do it, for the mouse, the menus and the keys alike. Within a tab it is a new arrangement, with "Undo" as after arranging. An agent of another tab leaves that one, as with "Open beside the others".

**With the keys.** "Move tab left" and "Move tab right" are in the menu of a tab and in the field (Ctrl+Shift+P). "Place beside…" is in the menu of an agent, and "Move this pane…" in the field and where the arrangements are. They light up a place as the mouse does: the arrows go to the other edges and panes, Enter takes it, Escape leaves it. Moving to a space has its menu already.

## Left out

Dragging a tab into the panes, a pane into the row or onto a space, a subagent, anything into another window, and changing the order of agents or spaces. No keys of their own for moving a tab.

## Parts

`app/drag.blood`: what is dragged, where it lands (plain functions of positions), what ends it. `app/draw_drag.blood`: the light, the line and the name at the pointer. `App.move_tab` in `app/tabs.blood`. `scripts/drag-smoke.ps1`: drags in the real window.
