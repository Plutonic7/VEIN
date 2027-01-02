# The code on one page

Vein is two programs. `vein.exe` is the command line and the server behind it. `vein-app.exe` is the window. Both the window and every
`vein` command talk to one server, which owns all agents.

```
 you ── vein-app.exe ─┐                       ┌─ a terminal (ConPTY): any program
                      ├─ 127.0.0.1, JSON ── server ─┤
 agents ── vein … ────┘   one line each       └─ a chat (pipes): claude, codex, or ACP
```

Closing the window ends no agent, because they belong to the server. The server never asks anything of another host. The window
asks GitHub through `gh`, if a person has turned that on for a project.

## The seven packages

Lines of code without tests, rounded, in January 2027.

| Package | Lines | What it does | Start reading at |
|---|---|---|---|
| `proto` | 1,700 | What the programs say to each other, and how they find and start the server | `types.blood` |
| `chat` | 1,900 | One conversation with an agent, from Claude Code, Codex or the Agent Client Protocol, and the messages that wait for it | `talk.blood`, `queue.blood` |
| `hub` | 6,200 | The server: processes, screens, states, teams, and who is told what | `serve.blood`, then `handle.blood` |
| `vein` | 2,600 | The command line | `args.blood`, then `main.blood` |
| `app` | 21,000 | The window | `model.blood`, then `main.blood` |
| `work` | 1,200 | Git: worktrees, diffs, commits, pull requests | `tree.blood`, `changes.blood` |
| `sync` | 2,700 | Keeps skills, plugins and MCP servers the same between agents | `decide.blood` |

`proto` stands at the bottom, and the window never uses `hub`.

## Three things to follow

**A command.** `args.blood` reads it, and `main.blood` sends it with `proto/client.blood`. In the server, `serve.blood` takes the line and
`Hub.answer` in `handle.blood` finds the method. All methods are listed there.

**A press in the window.** `App.update` in `app/model.blood` changes what the window knows and puts what it wants into `effects`.
`app/main.blood` sends those to the server, and what comes back goes into `App.receive`. The `draw*.blood` files only draw.

**A message to a busy chat.** `chat/queue.blood` keeps it and decides whether it goes, waits, is paused or is held. `hub/waiting.blood`
tells whoever sent it, and `app/waiting.blood` is the list above the field.

## Where to look

| To change | Look in |
|---|---|
| What an agent seems to be doing | `hub/detect.blood`, `hub/choice.blood`, `hub/turn.blood` |
| The words and signs for that | `app/state.blood` |
| What can be done, with its keys | `app/actions.blood`, `app/shortcuts.blood` |
| Colours, fonts, buttons | `app/look.blood` |
| Stopping agents | `app/stopping.blood`, the only file of the window that ends any |
| Worktrees: who changes the same file, what is still to be merged | `app/after.blood`, `app/merge.blood`, `work/standing.blood` |
| Pull requests and checks on GitHub | `app/pulls.blood`, `work/hub_page.blood` |
| Text from one agent to another | `app/pass_on.blood`, `app/quote.blood` |
| Dropped files and pasted pictures | `app/given.blood`, `app/pictures.blood`, the end of `app/windows.blood` |
| Agents that come back after a restart | `hub/kept.blood`, `hub/options.blood`, `hub/codex_files.blood`, `app/asleep.blood` |
| Usage limits | `hub/limits.blood`, `chat/limits.blood`, `app/limits.blood`, which gets the time and the local clock passed in |
| Moving things with the mouse | `app/drag.blood`, `app/draw_drag.blood` |
| The board above the panes | `app/board.blood`, `app/draw_board.blood` |
| A lead beside its helpers | `app/lead_view.blood`, `app/draw_lead_view.blood`. It is no tab: `with_shown` leaves the stored one alone while it is on |
| A window for one agent | `app/only.blood`, `app/draw_only.blood`, `hub/windows.blood`. Over the protocol: `window.own`, `window.give_back`, `ThreadInfo.window`, and `windows` in the answer to `hello` |
| Text that was not sent | `app/drafts.blood`, `app/drafts_file.blood` |
| Teams and plans | `hub/teams.blood`, `hub/plan.blood`, `vein/team.blood` |
| The help, the guide, what agents are told | `vein/help.blood`, `docs/guide.md`, `skills/vein/SKILL.md` |

## Rules of the code

- The model of the window and the server's `Hub` get the time passed in. That is why tests need no waiting.
- The tests of `x.blood` are in `x_tests.blood` beside it. `scripts/*-smoke.ps1` try the built programs.
- Each file begins with what it is for. If a file is not in the tables above, its first lines say where it belongs.
- `docs/superpowers` has the designs and plans, and its roadmap says what comes next.
