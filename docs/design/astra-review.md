# What GPT-6.3-Astra suggests for the window

Asked on 2026-12-29 with pictures of the finished new look and the code. The answer is unchanged. Of
its points only the amber texts in the tree (part of 10) have been changed since.

## 1. Overall impression

Vein looks coherent and quite usable, but it still feels a little unfinished. The biggest problem is **visual hierarchy**. Too many things have nearly the same weight, size and brightness, so finding the thread that needs attention and identifying the pane receiving input take more effort than they should.

## 2. Changes, most useful first

1. **Make waiting threads unmistakable.** In pictures 1, 2 and 7, amber competes with blue unread dots and blue working indicators. Give waiting rows a subtle `#292219` background and a 3px amber left edge. Keep “Needs you” amber, but make the folder grey. Reduce unread dots from 8px to 6px. This separates requests for action from ordinary activity. **Small.**

2. **Strengthen pane focus.** In pictures 2, 7 and 9, the 1px blue outline is easy to lose, especially when both toolbars appear. Give the focused header a `#243247` background and a 2px blue top edge. Increase the divider from 4px to 6px. Make the focused sidebar row match that header. The connection between thread and pane becomes immediate. **Small.**

3. **Make the empty workspace useful.** Picture 1 says “Nothing is open” while two agents are waiting. Show “2 threads need you” and an “Open next” button with `Ctrl+Shift+J` underneath. That shortcut already exists. Retain the current empty state when nobody needs attention. **Small.**

4. **Give everyday text more breathing room.** In pictures 2 and 9, chat prose, tool calls and sidebar titles are all 13px. Raise prose to 14px with roughly 20px line spacing, headings to 16px and thread titles to 14px. Keep tool calls at 13px and metadata at 12px. Longer conversations will be considerably easier to scan. **Medium.**

5. **Make approval readiness visible.** In picture 2, the approval buttons look immediately usable. The code ignores answers for the first 500ms to prevent accidental approval. Show the disabled button treatment during that interval, then enable the blue “Allow once” button. This explains otherwise apparently missed clicks. **Medium.**

6. **Fix the New thread form’s movement and path visibility.** Between pictures 4 and 5, choosing Chat shifts the whole dialog upward by 23px. Reserve space for the trust warning, widen the dialog from 660px to 740px, and show long unfocused paths with a middle ellipsis. Keep the final folder visible so users can verify where the agent will run. **Medium.**

7. **Clarify what sending does while busy.** In picture 9, “Send” suggests immediate delivery. The code already displays queued messages afterward. While working, label the button “Queue” and use “Message Claude Code when finished” as the placeholder. This makes the consequence clear beforehand. **Small.**

8. **Distinguish closing from stopping.** In pictures 2 and 3, the × and “Stop…” have substantially different consequences. Add hover tooltips, especially “Close pane · thread keeps running”, and rename the menu item “Stop thread…”. Inset the menu’s focus outline another 3px so it doesn't crowd the outer border. **Small.**

9. **Polish Review.** Picture 8 has a dense header and an awkward commit placeholder. Use `vein/rounding → main`, “3 uncommitted files · 1 unpushed commit”, “Refresh” and “Commit message”. Add 8px padding around the file list and a 1px divider beside the diff. This gives the file selection clearer boundaries. **Small.**

10. **Make the tree summarize attention.** Picture 6 reports “2 working” while two agents need decisions. Show “2 need you · 2 working”, with only the first count amber. The tree code also uses amber for omitted agents and loading problems. Use grey and red respectively to preserve amber’s meaning. **Small.**

## 3. Keep as they are

- **The approval card’s placement and structure.** The command, explanation and decision belong together, with “Allow once” prominent.
- **The restrained tool-call rows.** Expandable details keep the conversation readable.
- **The two-column New thread layout.** Agent selection and configuration are logically separated and easy to understand.

## What became of it

All ten are in the window, in the colours of the logo where the review says blue. One part is missing: chat lines are 18 points
apart instead of 19 to 20, because the library does not know `line_height` on Windows.
