# What GPT-6.3-Astra said about the sync box

Asked on 2026-12-30 with the first version of the mockup, its pictures and the code. Astra only read. The points are shortened here; the
order is Astra's, the most useful first.

## The first three seconds

Three agents, 33 items, seven differences and one obvious action are clear. Not clear were: which copies of an item agree, whether a tick
means "there" or "kept in sync", and whether Sync writes at once. The worst wrong guess: that choosing "Skills" limits what is synced.

## What became of each point

| | Astra's advice | What became of it |
| --- | --- | --- |
| 1 | Say beside Sync that the plan comes first and is for all kinds. Count differences and agents for the kind that is shown. In a small window keep the number and the kind of each item. No Sync when nothing differs | Taken. "Personal setup" as a further label was left out: one more thing to read, and Vein's README says it |
| 2 | "copy A, copy B, copy B" in place of three times "differs", with the letters again in the choices. "unchanged" in place of "older". Brighter dashes | Taken. Ticks have "there" as their name for screen readers; the headings "Skills in all three" say it for the eye |
| 3 | Keep the size of the box. Before the yes: how many changes to how many items, from where to where, and the warnings about keys and hooks once more. The backups for the undo hold keys as well | Taken. Checked in `sync/apply.blood`: the old and the new form of a server are saved whole |
| 4 | Do not promise that everything can be undone. List the folder setting, links that go and new marketplaces | Taken |
| 5 | A broken `config.toml` hides Codex's plugins too. Promise nothing to an agent that is not there. Look again after writing | Taken. Checked in `sync/plugin.blood` |
| 6 | One page with "Later" chosen is right. What goes along by itself comes first. "Only in Claude Code" in place of "Leave it". Answers that write nothing get their own yes. "Share all" leaves "Only here" alone | Taken |
| 7 | A sync that was stopped halfway gets its own view with what is done and what is not. Undo only what was written. A stopped undo can also be left as it is. Say when Vein runs inside Claude Code | Taken |
| 8 | Put what is not for every agent below the differences | Taken |
| 8 | Fold what all agents have: "19 skills in all three" | Not taken. Seeing what is synced is what the box is for, and the kinds at the top already shorten the list. Decided: the rows stay |
| 9 | Scroll an opened row into view. One stop for Tab, arrows within. Keep the place on "Back". A fresh press for "Write" | Taken |
| 10 | The place of the sign is right. A number in place of the red star, which means "new" | Taken. The design of the sync had asked for the number already |
| 10 | An amber "!" when a decision blocks the sync | Taken without amber, which only means that an agent waits for a person. The sign is in plain ink |

To stay as it is, says Astra: the dark look with IBM Plex and the red of the logo, the room below the window's buttons, the heads of the
columns that stay in place, rows of 28 to 30 points, the separate "Write" button, Escape, failures first, and the reminder to restart.
