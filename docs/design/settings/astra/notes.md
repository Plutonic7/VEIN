# Vein settings

Window size comes first. Compare the preview header with the two terminal lines beneath it. The header follows window size alone. The command and result also follow terminal size and font. The grey timing shows what the brightness switch does. The count shows how many columns fit in the terminal behind the box.

Point at a font or use the arrow keys to try it in the preview. Click or press Enter to choose. Escape dismisses the list first. Escape, the cross or a click outside closes Settings. Changes last until reload.

A rule separates reading controls from new thread defaults. PowerShell selects Terminal and disables Chat. Restore defaults returns to 100%, matching terminal text, IBM Plex Mono, normal grey and Claude Code in Terminal.

## Measurements in points

- Centre a 628 × 641 box with a 1 point border, 6 point radius and 28 points of side padding. Header 68, preview 120, footer 64.
- Controls are 280 × 40 with 44 wide step buttons. Leave 16 between rows, 20 around groups and 10 between agent and view.
- Below 684 high, use 533 total height, 24 side padding, 52 header, 112 preview and 48 footer. Controls are 38 high. Gaps become 8, 12 and 8. List rows drop from 40 to 32.
- At 100%, use Plex Serif 23 for the title and Sans 16 for labels, 15 for controls, 14 for the footer and 13 for hints. Grow type through 140%. Keep button positions fixed and keep controls readable below 100% by holding their text at 100%.
- Window and preview use 1.1 times the chosen scale. Add terminal steps to 13 before scaling.
- The 16 point icon uses a 1.3 stroke. The shoulders echo the bat and the centre repeats the star over the i.

## To check

I’m unsure whether the column count helps when panes stack and the count jumps. The prototype checks common local fixed-width fonts. The app should list all installed fixed-width families.