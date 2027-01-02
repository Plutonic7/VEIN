# The view of a lead and its helpers: design

Status: written on 2027-01-02. Pick 3 of the list of ideas. A simple first version.

## Goals

1. For an agent that leads others, its conversation is in the middle and its helpers stand at the right in a column, grouped by whose move it is: needs you, finished, working, idle, and at the end those that have ended.
2. A press on a helper opens it in the place of the column. The lead stays where it is, with the same size. One press on "Helpers" in the head of that pane, or Ctrl+Shift+W there, brings the column back.
3. It is offered where a lead is: in the menus of its row and its pane, and in the list of commands. Nobody gets it without asking.

## What must not happen

- An agent stops, starts anew or is interrupted because the view opens, changes or closes. The window only shows other terminals.
- The panes from before are lost. The view is no tab. The tab that was shown stays as it was stored, with its sizes, its focus and its empty panes, and comes back when the view closes. A lead from another space is shown without leaving this one.
- An agent outside of the team is out of reach. The list, the board and the tabs work as always: opening one that is no helper closes the view first.
- A helper moves away under the pointer or the keyboard. The column holds still for five seconds, with the same function as the list.
- Letters go to another agent by surprise. If the lead or the helper in the view is removed, a box says so, as for every pane.

## Who is a helper

Every agent that the lead has started, and those that these have started, in any space, also guests of other tools. Subagents inside of an agent are not: they have no state of their own that somebody could wait for. A leader of a team without members yet can be shown too.

## The place

The right part has two fifths of the width, but at least 320 points, whether it has the column or a helper, so that the terminal of the lead gets no other size. Below 646 points for both it is not offered, with the number of points that are missing, and a window that gets narrower closes it and says so. In the view panes cannot be split, arranged, moved to a tab or shown alone.

## The keyboard

Ctrl+Alt+Right from the lead leads into the column, the same keys or Escape lead back. Up and Down go through the helpers, Enter opens, Space peeks. From an open helper Ctrl+Alt+Left leads to the lead.

## Left out

Two helpers at once, a width that can be changed, remembering the view for the next start of the window, a shortcut of its own, and the plan of the team, which is at the right edge.

## Steps

1. `app/turns.blood`: the groups for any set of agents, and holding still as a function of its own. 2. `app/lead_view.blood`: who, where, opening, going back. 3. `app/draw_lead_view.blood`, with the cards of the board. 4. Menus and commands. 5. `scripts/board-smoke.ps1`.
