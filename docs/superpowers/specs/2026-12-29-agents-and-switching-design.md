# More agents, and switching between them: design

## Why

Quinn wants several AIs in one chat, as T3 Code has it: change the agent in the middle of a conversation and carry on. Quinn also wants Google Antigravity, Cursor and OpenCode beside Claude Code and Codex.

Cursor was renamed Grok Build on 2026-11-30, and its command line is now `grok`. The old `cursor-agent` is still handed out, so Vein takes both.

## Goals

1. Antigravity, Cursor (also as Grok Build) and OpenCode run as chats, with the same messages, tool calls and approval buttons as Claude Code and Codex, in the window and with `vein run --chat`.
2. A chat can go on with another agent. The thread, its folder, its worktree and everything on screen stay.

Two pull requests, in that order.

## Not goals

- Two agents that answer at once in one chat, and `@codex` in a message.
- Choosing a model, a mode or a login in Vein. Each agent uses what its own command line is set to.
- Better status rules for the new agents in terminals. There they count as programs that Vein does not know.

## What must not happen

- An approval that was given to one agent counts for another, or is given without a person.
- A switch loses the conversation or leaves the thread without an agent because the new one did not start.
- The new agent acts as if it knew everything when part of the history was left out.

## Approaches

| Approach | For and against |
|---|---|
| **One adapter for the Agent Client Protocol (chosen)** | All of them speak it over pipes: `agy acp`, `cursor-agent acp`, `grok agent stdio`, `opencode acp`. One piece of code to keep up, and other agents that speak it become cheap to add. What only one agent has is not shown. |
| An adapter for each agent's own protocol | Shows more of each agent. Three times the upkeep, and OpenCode's needs a server of its own. |
| Terminals only | Works today without any code, but a terminal has no conversation that could go to another agent. |

For switching, the chosen way is a new session that is given the history as text. No agent can open another one's session, so there is nothing else that works between all of them.

## Agents

- The new agents are named `agy`, `cursor-agent`, `grok` and `opencode` after their programs, and shown as Antigravity, Cursor, Grok Build and OpenCode. The form offers Grok Build and not Cursor, because that is what a new installation gives. `agent` is not taken, because both products have used that name.
- Vein asks for protocol version 1 and offers neither files nor terminals of its own, so agents use their own tools.
- A permission request is shown whole. Only "once" is ever chosen: Vein never agrees to a rule for later. A request that offers no way to allow once can only be declined.
- An agent that is not signed in ends with a note that says how to sign in. Vein never starts a sign-in by itself.
- The form says that Antigravity does not ask here whether the folder is trusted. In a test on 2026-12-29 it also wrote a file in the folder without asking, as its own settings can allow.
- The program is started in the thread's folder, because Cursor looks for a project's rules where it was started.

## Switching

- The message row of a chat has a menu with the agent that is there. It can be used while that agent is idle.
- The new agent is started first. Only when it is ready does the old one end. If it does not start, the old one stays and a note says why.
- The conversation gets a line "Switched from Claude Code to Codex", and every message says which agent wrote it.
- The history goes along with the next message that the person sends, so that switching alone costs nothing.
- Going back starts a new session with the history too.
- Arguments that the thread was started with were for the old agent and are not passed on.
- The menu says that the conversation is sent to the other agent's provider.
- `vein switch <id> <agent>` does the same.

### What the history holds

Who said what, and for each tool call its title and how it ended. A short conversation goes whole. If it is longer than 60,000 bytes, it holds the first message of the person, then as much of the newest as fits, and says how much was left out and that `vein read <id> --lines N` shows it. The person's new message is never shortened.

## Left to the builder

The wording and look of the menu, the exact form of the history, and how much of a tool's output it holds.

## Tests

- Antigravity: recorded lines, and a real conversation with one approval, one refusal and one interruption.
- Cursor, Grok Build and OpenCode are not on Quinn's PC. They are tested with a stand-in that speaks the protocol. Quinn tests the real ones later, and until then the README says that they are untested.
