# The board above the panes: design

Status: written on 2027-01-02. Pick 7 of the list of ideas. A simple first version.

## Goals

1. One shortcut, Ctrl+Shift+B, or "Show the board above the panes" in the list of commands, puts four columns above the panes: Waiting, Working, Done and Idle. Each has its sign, its count and its own scrolling. The window remembers whether the board is on.
2. A card has the name of an agent, its state, and one line of what it asks or does. A press opens its terminal in the panes below, and the board stays.
3. The columns are the groups of the list "By turn", from the same functions and in the same order, so that the two never disagree.

## What must not happen

- A card moves away under the pointer or the keyboard. The list holds its rows for five seconds then. The board and the list share what is held, so each holds both.
- "Done" has somebody who is not known to have finished. In it are only agents that rest after something that nobody has looked at since. One whose first task is still to come, or whose messages are paused, is idle.
- Terminals get too low to read. Below the board the panes keep 240 points, or what their arrangement needs if that is more.
- An agent stops or is interrupted. The board only opens agents. Escape in the board gives the keyboard back and does not reach a chat.
- Letters go to an agent by surprise. If the board goes by itself while it has the keyboard, a box says so first.

## The place

The board takes its height from the top of the panes, about a third of it, between 132 and 280 points. The view at the right edge keeps its full height. Without 600 points of width, or without the height, the board gives way: a line of 30 points says how much is missing, and has the button that closes the board. Splitting a pane is refused only where it would be without the board, which gives way then.

## The keyboard

Ctrl+Alt+Up from the top pane leads to the board, and the same keys or Escape lead back. In it, Up and Down go through a column, Left and Right to the next column that has a card, Enter opens, and Space peeks. Each card and button has a name for a screen reader.

## The head

"All spaces" and "This space" are the switch of the list, for both. Beside them stands how many have ended. They have no column, as in the list, where they are behind a line.

## Left out

Dragging cards, a menu for a card, subagents, a height that can be changed, columns that can be chosen, and the worktrees that wait for a merge, which the list has.

## Steps

1. `app/turns.blood`: what is held also while only the board is on, and who is finished. 2. `app/board.blood`: the place, the keyboard, the messages. 3. `app/draw_board.blood`. 4. The shortcut, the command, the file of the window. 5. `scripts/board-smoke.ps1`.
