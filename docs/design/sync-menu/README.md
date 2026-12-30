# The sync box: design

A mockup. Nothing in the app or in `sync/` has been changed for it. The skills, servers and plugins in it are made up.

| File | What it is |
| --- | --- |
| `index.html` | The working mockup. Open it from disk; the strip below the window shows each state and the smallest window |
| `menu.png` | The box at rest, in a window of 1240 by 760 points |
| `astra-advice.md` | What Astra 6.3 said about it, and what became of each point |

## The idea

A list with a column for each agent. Three ticks are quiet, and whatever is not a tick stands out as a word. "copy A" and
"copy B" show which agents agree when an item differs. What differs is at the top, then what is not for every agent, then
skills, MCP servers and plugins that all have. Pressing Sync writes nothing: it leads through the questions, then to
the exact list of what would be written, and only there is the yes.

| Step | What is there | What the person can do |
| --- | --- | --- |
| Sync | What each agent has, what differs, when the last sync was | Sync, undo the last one, look at details |
| What should happen? | A question for each difference, with "Later" chosen. Changes to what is shared already are chosen to be passed on, as in `vein sync` | Answer, go back |
| Write this? | Every single write, in the order in which it is made | Write, go back |
| Writing | The same list, with a mark for how far it is | Close the box; it goes on |
| Done, or what did not work | The same list with the result. Failures are at the top with their reason | Undo, try again |

## Where it opens

A sign with two arrows in the header of the list, between the tree and the settings, and Ctrl+Shift+Y, which is free today.
Beside it stands how many differences there are, as the design of the sync asked for, in plain ink and not in amber: no agent
waits for it. While a sync is written, the arrows turn, and one that was stopped halfway has a sign of its own. The four signs
and a number of two digits just fit into the 240 points of the list.

## Rules

- "Write" does nothing for the first half second, like the answers to an agent, because it is where "Review 8 changes" was.
  The keyboard starts at "Back", and holding Enter does not go on into the next step.
- The box looks again each time it opens and after each sync. It never works out the new state by itself.
- What matters for the yes is said again there: the names of keys that are copied, hooks that run by themselves, and what an
  undo leaves, such as a marketplace or Antigravity's folder setting.
- "Share all" is only there for new skills. Servers can copy a key and plugins can bring hooks, so each of them is asked about
  by itself. It does not touch what was answered "Only here".
- Escape, the cross and a press beside the box close it. The answers stay until the window closes or the plan is another one.
- The box is 760 by 620 points at most, always as large in all of its views so that no button moves, and begins below
  the 32 points of the window's own buttons.
- Tab goes from part to part, the arrows within the kinds, the rows and the choices of a question.
- Below 700 by 440 points the kinds stand beside the title, the rows are lower, and the choices go below their question.

## What `vein sync --show --json` has, and what it does not

Tried on 2026-12-30 with made-up home folders. It has `problems`, `halfway`, `folder`, `kept_apart` and `steps`, and each step
has its kind, name, `what`, `from`, `to`, `notes`, `secrets`, `left`, `brings` and `edited`. That is enough for the questions.
It is not enough for the box at rest:

| Missing | Why the box needs it |
| --- | --- |
| **What is the same everywhere.** It is a step (`Known`) only until it is remembered; after that nothing is said of it | It is most of the list |
| What one agent alone can have (`Cannot`), once that is remembered | "cannot", with the reason |
| Kind and sides of what is kept out: `kept_apart` only has names | "kept out" in the right column, and "Ask me again" for one item |
| Which agents are there, and what could not be read, by kind and agent. `problems` is only text | The heads of the columns, and "unknown" in place of "not there" |
| What differs in a conflict: `differences` is only used for the questions in the terminal | The line below the name |
| Antigravity's own links that go (`own_links`), and what an agent has twice (`twice`) | The terminal says both |
| When the last sync was and what it changed, and how far one is that was stopped | "Last sync", the list before an undo, "4 of 8" |

All of it is known inside the package `sync` (`Seen`, the record, `run.json`), so it is a question of handing it out.

## What building it takes

1. **`sync`:** a function that gives a row for each item with a word for each agent, from `Seen` and the record, without files, so
   that it can be tested like `decide`. One that gives the last run as a list.
2. **`vein`:** `--show --json` with the missing parts, and a way to answer without a terminal, such as `vein sync --answers` with JSON on
   stdin. An answer has to carry the step it was given for, and is refused if the plan is another one by then. The command
   prints a line before and after each change; today `apply` says nothing until everything is done. The same for undoing and
   finishing. `--again` for one item.
3. **`app`, running it:** a new job beside those for git, but one that is not ended with the window: `Jobs.finish` stops what takes
   too long, and that would leave a sync halfway. It looks when the window opens and when a thread ends, and never writes by
   itself.
4. **`app`, drawing it:** one more dialog with the four views. Tabs, columns, lists, buttons and rings are boxes, text and strokes as in
   the settings box; the turning ring is the one for a working thread. The sign may need a letter in `Vein.ttf`, as the gear did.
5. **Tests:** the row for every kind of difference; 60 items; the box in 560 by 300 points; no write without a yes, also for a
   double click; a plan that changed between question and answer; closing the window while it writes.

To watch for:

- Claude Code takes no servers from inside one of its own sessions. If Vein's window was started from one, those changes are
  refused. The box says so first, and does not try to get around it.
- Codex and Antigravity read skills from one folder, so their two columns are always the same for skills, except while
  Antigravity has not been told of the folder. Then its column is empty, and the first change is that setting. An undo leaves it.
- One broken `config.toml` hides both the servers and the plugins of Codex. They are "unknown" then, not "not there".
- `wants_folder` can ask for Antigravity's setting although no skill is written. Then it is the only change in the list.
- If Claude Code refuses a server, `sync` puts the old one back, and says so when even that fails. The box shows that text as it is.
- For the undo, the last 20 syncs are kept in Vein's folder with the values of keys in them. The box says that before the yes.
- "behind" and `edited` of a plugin in Antigravity are asked like a conflict, with "Bring up to date" as the choice.

## Left to decide

- What all agents have is listed row by row. Astra would fold it into "19 skills in all three". The box is there to show what is
  synced, so it stays open here; folding is a small addition to the headings.
- The icon is a plain stand-in until the new icons are chosen.
