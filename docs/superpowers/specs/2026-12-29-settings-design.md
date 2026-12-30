# Settings: design

The finished look, with working controls: `docs/design/settings/settings.html`. The first version by Astra 6.3, before
the changes that Quinn chose, is in `docs/design/settings/astra`.

## Why

Quinn used the window, and the text was small and hard to read. Reading comfortably is what this is for. Clutter was one
of the complaints about the old window, so there are five settings and no more.

## Goals

1. Vein is readable the first time it opens: the new 100% is a tenth larger than the window is today.
2. Whoever wants another size gets it at once with the keyboard, or in a settings box.
3. What was set is still set the next time.

## Not goals

- Colour themes, a light window, other shortcuts, notifications.
- Settings of the agents. They keep using their own.
- A font for the window itself. Only terminals can have another.

## What must not happen

- A setting makes Vein unusable, or hides the way back. Ctrl+0 always works, and the box fits at every size.
- A size changes under the hand: not while a number is being typed, and no button moves away from the pointer.
- Vein's window grows or moves on the screen because the size of its contents changed.
- Amber means anything but "Needs you", or Vein answers a question for a person.

## Approaches

| Approach | For and against |
| --- | --- |
| **A box in the middle (chosen by Quinn)** | Like the New thread form. It covers some of the text that is being changed, so it has a preview, and the window behind it is not darkened. |
| A panel at the side | Covers less, but it is a new kind of place in Vein. |
| A page in place of the panes | The most room, but the person's own threads are hidden. |

For the size of the window:

| Approach | For and against |
| --- | --- |
| **The scale of Blood's window library (chosen)** | Text, buttons and list grow together, and nothing gets out of proportion. |
| Larger fonts only | Every fixed height in the window would have to follow. |

## The settings

| Setting | Values | Standard |
| --- | --- | --- |
| Window size | 70% to 140% | 100%, which is the library's scale 1.1 |
| Terminal text | 80% to 150% of the size that the window gives it | 100%, which is 13 points |
| Terminal font | IBM Plex Mono, and the well-known fixed-width fonts that are installed | IBM Plex Mono |
| Brighter grey text | on or off: `ddd2d0` for `b5a8a8`, and `cdc1c0` for `9a8b8c` | off |
| New threads start with | Claude Code, Codex, Antigravity, Grok Build, OpenCode or PowerShell, and Terminal or Chat | Claude Code, Terminal |

**Sizes.** − and + go to the next full ten. A click on the number selects it, and any whole number can be typed, with or
without %. It counts on Enter, on Tab, or on a click elsewhere, never while typing: the 1 of 120 would already shrink
everything. A number beyond the limits becomes the limit, and anything else leaves the size as it was. Escape takes back
what was typed; a second Escape closes the box. The up and down arrows work like + and −.

**Keys.** Ctrl with + or =, Ctrl with −, and Ctrl+0 change the size of the window at any time, also without the box, and
no longer reach the program in a terminal. Ctrl+Shift+− still does, because some agents undo with it. Ctrl+comma opens
and closes the box.

**Fonts.** Pointing at one in the list, or going to it with the arrows, shows it in the preview. A click or Enter takes
it. If a chosen font is gone the next time, IBM Plex Mono stands in, and the choice is kept.

**New threads.** The form opens with that choice filled in. PowerShell has no chat, so Chat cannot be pressed for it.

## The box

- An icon between the tree and the plus in the header of the list opens it: a gear with the star of the logo, solid, and
  with a tooth at the top and at the bottom (`docs/design/settings/vein-settings.svg`). It goes into `fonts/Vein.ttf`.
- The box is 584 pixels wide on a screen of 96 dpi, and keeps its place and its size on the screen while everything
  behind it changes. Only its text grows, up to 140%. Below 100% its text stays at 100%, so that there is always a way
  back.
- From the top: the title, the preview, the four settings for reading, a line, new threads, a line, the footer.
- The preview has a thread's name with its grey line, in the size of the window, and a line from a terminal.
- It has Vein's own controls: the check box, the buttons and the title of the other dialogs. Focus has the bone ring.
- "Restore defaults" sets all five. It then says "Undo restore" until something is changed or the box closes. When there
  is nothing to restore, it cannot be pressed.
- The cross, Escape and a click beside the box close it. A click beside it does nothing else.
- In a window of 860 by 560 such pixels it still shows everything at the largest sizes. In a smaller one it scrolls.

## Keeping them

`settings.json` in Vein's folder, beside `window.json`, written when a setting has changed. No file, a damaged one, or a
value that does not exist gives the standard for what is missing. If it cannot be written, the settings still hold until
the window closes, and the footer says so in place of "Changes apply immediately". The server does not know about it.

## What was found in the library

- `Window.set_ui_scale` takes 0.75 to 1.6. 70% to 140% is 0.77 to 1.54.
- It also resizes the window on the screen, so that as many points fit in as before. Vein has to put the window back to the
  size it had, also when it is maximized. This is the riskiest part, so it is built and tried first.
- Another scale changes the size of a terminal's cells, and with that its columns. The programs are told as they are when a
  pane changes its size.
- There is no list of the installed fonts. Vein asks for each of a dozen well-known ones, as it does today for its own.

## Tests

- Limits, the next full ten, what counts as a number, and undoing a restore.
- The file: written and read, damaged, from a newer version, and with values that do not exist.
- The keys: they change the size in every pane, and Ctrl+Shift+− reaches the program.
- The box is whole at 70%, 100% and 140%, and + is at the same place on the screen before and after a press.
- In the real window: the window keeps its size on the screen, also maximized; a terminal gets its new columns; the
  settings are there after a restart.

## Left to the builder

The names in the code, how the brighter grey reaches the drawing, and which well-known fonts are asked for.
