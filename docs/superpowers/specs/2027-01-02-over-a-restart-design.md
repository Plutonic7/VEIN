# Over a restart, and usage limits: design and plan

Status: written on 2027-01-02. Plan number 23, group H. A simple first version, with one review for the whole group; what starts programs gets its own look in it.

**(owner)** marks what the owner of Vein chose on 2026-12-30, with the number of that list. Everything else is a proposal of the author.

## Goals

1. After Windows or the server has restarted, agents stand where they were, marked "asleep". A press, or "Wake all", goes on with the same conversation in the same folder. Never by itself, and one after another. Claude Code and Codex first (100). (owner)
2. At the foot of the list: for Claude and Codex how much of the five hours and of the week is used, and when that resets. Amber from 80 percent (163). (owner)

## Not goals

- Other agents than these two, and plain programs. They do not come back.
- The roles and plan of a team. Its agents come back as single ones.
- What a chat has said before: the agent knows it, the window does not show it again.

## What must not happen

- An agent starts, or a message goes out, without a press.
- A first prompt goes out a second time because it stood in the arguments.
- An agent comes back with more rights than it had, because an argument was left out.
- Two programs write one conversation.
- Variables of a start, which can be secrets, or a prompt get onto the disk.
- A sign-in file of an agent is read, or a status line that the person has made is replaced.

## Agents that come back

**What is kept.** The server writes `agents.json` into Vein's home whenever it changes: its name, the next free number, and for each Claude Code or Codex agent its number, name, program, options, folder, worktree, who started it, and the id of the conversation. Kept are those that run. One that a person or agent has stopped goes at once; one that ended by itself goes a minute later, because Windows ends the agents before the server when it shuts down.

**The same numbers.** If agents are asleep, the next server takes over the name and goes on counting. So tabs, drafts and `t3` in a text still mean the same agent. With nobody asleep it begins anew, as until now.

**Options.** Only those that Vein knows are kept, and the prompt is left out. If there is one that it does not know, or the agent got variables of its own, it is asleep all the same, but cannot be woken: the pane says why, and the line to type can be copied.

**Which conversation.** Claude Code tells its id with each hook. A Codex chat tells it too. For Codex in a terminal the next server looks at the first line of Codex's session files: if exactly one was begun in that folder since the agent started, it is that one. Otherwise waking opens Codex's own list for that folder, and the person picks. A Claude Code that was never told anything is not kept. If there were two Codex in one folder, nobody can tell whose it is, and both show the list. One whose program ends within half a minute of being woken is asleep again, with the last line that it printed.

**On the wire.** An agent that sleeps is a thread with `status: exited` and `asleep: true`; `asleep_why` says why it cannot be woken. An older window shows it as ended. `thread.wake` starts it with its old number, and `thread.remove` lets it go. It refuses if the folder is gone, or if an agent that runs has the same conversation.

**In the window.** The row says "asleep". Its pane has what it was, "Wake" and "Remove". Below the rows: "3 asleep", with "Wake all". That wakes the next one when the one before has come up, or after 15 seconds, and stops if one fails. A worktree with an agent asleep in it is not offered for tidying up. In the command line: `vein wake t3`, and `vein ls` says "asleep".

## Usage limits

**Claude Code** gives the numbers only to a status line. Vein sets one in the settings that it starts Claude Code with, `vein status-line`, which prints nothing. It does not if the person has a status line, in any settings that hold in that folder, or if the agent got variables of its own, because that can be another account.

**Codex** writes them into its session files. The server reads the end of the newest one, every 30 seconds while a Codex runs. A Codex chat tells them by itself.

Each window has a percentage and a reset time. Once that time has passed, the old number is not shown any more. Without numbers there is no line. They are kept in memory only, and reach only Vein's own window.

**In the window**, below the rows: "Claude 42% · week 18%", each with a small bar, and in the tip when each resets and how old the numbers are. From 80 percent amber, and then the line itself says "resets at 14:20".

## Steps

1. `proto`: `ThreadInfo.asleep`, `asleep_why`, `Report.session`, `AgentLimits`. 2. `hub/options.blood`: which options are kept. 3. `hub/kept.blood`: the file, what goes into it, reading it. 4. `hub/codex_files.blood`: which conversation, and the limits. 5. `hub/wake.blood`: `thread.wake`. 6. `vein`: hooks with the id, `status-line`, `wake`, `ls`. 7. `app/asleep.blood`: row, pane, "Wake all", tabs over a restart. 8. `app/limits.blood`. 9. `scripts/restart-smoke.ps1` with a stand-in agent: server killed, woken by a press, same number, same conversation. 10. Docs, 0.27.0, review.
