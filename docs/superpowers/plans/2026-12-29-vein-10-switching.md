# Vein 10: Switching the Agent Inside a Chat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A chat goes on with another agent. The thread, its folder, its worktree and everything on screen stay.

**Architecture:** The new agent gets a `chat.Talk` and a program of its own beside the old one (`hub/switch.blood`). Once it is ready, its `Talk` takes over the entries of the old one (`chat/history.blood`), the thread gets its program, and the old program ends. The history goes to it as text in front of the next message that the person sends. No agent can open another one's session, so this works the same between all of them.

**Tech Stack:** Blood 0.0.26.

**Spec:** `docs/superpowers/specs/2026-12-29-agents-and-switching-design.md`, "Switching".

## Global Constraints

- Everything from plans 1 to 9 still holds: `blood check`, `blood lint` with 0 findings, `blood test` green.
- An approval that was given to one agent never counts for another, and none is given without a person.
- A switch never loses the conversation or leaves the thread without an agent because the new one did not start.
- The new agent is told when part of the history was left out, and that `vein read <id> --lines N` shows it.
- The history is at most 60,000 bytes. The person's new message is never shortened.
- Arguments that the thread was started with are not passed on.
- `VERSION` becomes `0.9.0`.

## Decisions

- **The history is one JSON object for each line.** What an agent wrote or found on the web stood in a place of its own before. Now it is inside a message from the person. As JSON it cannot hold a line that looks like the person's, however it is worded.
- **The output of tools is left out,** only the title and how it ended go along. It is most of a conversation's size, and the least trusted part of it.
- **While the new agent starts, the thread counts as working.** A message that is sent then waits for the new agent. "Interrupt" calls the switch off.
- **A new agent has 60 seconds to get ready.**
- **The answer to `thread.switch` comes when the switch is over,** so that the window and the command line can say how it went.
- **The history goes along again** if the agent neither said nor did anything after the message with it, as when it was not signed in.
- **Names stand at the messages once a chat has had more than one agent.** Before that the head of the pane says who it is.
- **The menu takes two clicks:** choosing an agent shows whom the conversation goes to and what that agent does without asking, and a second button switches.

## Review Focus

1. **The old agent starts a turn of its own while the new one starts,** as Claude Code does when a command in the background ends. The switch waits until that turn is over, and a question in it is still the person's to answer. (Task 3)
2. **The new agent does not start, ends at once, or never gets ready.** The old one goes on, and messages that waited are shown as not sent. (Task 3)
3. **A conversation whose first message alone is longer than the limit,** or whose oldest entries Vein no longer has. (Task 2)
4. **An answer that comes too late,** with the id of a question of the old agent. Ids go on counting, so it fits no question of the new one. (Task 2)
5. **An older server** that does not know `thread.switch`. The window shows no menu, and `vein switch` says what to do. (Tasks 4 and 5)

---

### Task 1: Every message says who wrote it

**Files:** Modify `proto/types.blood`, `chat/talk.blood`, `chat/text.blood`. Test `chat/talk_tests.blood`.

**Interfaces:** Produces `proto.Entry.by: str = ""`, the label of the agent for entries of kind `Agent` and `Tool`; `fn Talk.agents(t: Talk) -> Vec<str>`, the labels that occur, in order.

- [x] Failing test `"entries say which agent they are from"`: entries of kinds `Agent` and `Tool` have `by == "Claude Code"`, `Person` and `Note` have `""`; `text` has no name in a chat with one agent.
- [x] Implement in `Talk.add`. `Talk.text` puts `Codex:` on a line of its own before a message once `agents().len() > 1`.
- [x] Tests pass. Commit.

### Task 2: A conversation changes hands

**Files:** Create `chat/history.blood`, `chat/history_tests.blood`. Modify `chat/talk.blood`.

**Interfaces:** Produces
- `pub fn Talk.leave(mut t: Talk)`: from now on messages only wait, and the status is `Working` unless a question is open. `pub fn Talk.stay(mut t: Talk, why: str)` ends that: what waited is noted as not sent, and `why` is a note.
- `pub fn Talk.is_ready(t: Talk) -> bool`: the agent has said hello. `pub fn Talk.at_rest(t: Talk) -> bool`: no turn and no question.
- `pub fn Talk.take_over(mut t: Talk, old: Talk, id: str)`: `t`, which is ready, goes on with the conversation of `old` in thread `id`.
- `fn Talk.history(t: Talk) -> str`, empty when nobody has said anything.

- [x] Failing tests:
  - `"another agent goes on with the conversation"`: numbers, revisions and entries go on; the note reads `Switched from Claude Code to Codex.`; nothing is sent; a follower gets only what is new; the next message has the history and the text, the entry only the text; the message after that has no history.
  - `"an answer to the old agent is none to the new one"`: the old question's id is refused, and the new question has an id that has not been used.
  - `"the history is given again until the agent has done something"`.
  - `"nobody can write a line in the history that is not theirs"`: an agent's message with line breaks and `{"who":"person"…` is one line.
  - `"a long conversation is given in part"`: at most 60,000 bytes; the first message, the newest, and how many are missing with `vein read t1 --lines 1000`; the new message is whole.
  - `"a first message that is too long is cut"`, `"what Vein has forgotten is said"`.
  - `"messages wait while the agent changes"`: with `leave`, `say` sends nothing even when a turn ends; `take_over` sends them to the new agent; `stay` notes `Not sent: …`.
- [x] Implement. Commit.

### Task 3: The server switches

**Files:** Create `hub/switch.blood`, `hub/switch_tests.blood`. Modify `proto/types.blood`, `hub/chat.blood`, `hub/hub.blood`, `hub/handle.blood`, `hub/agents.blood`.

**Interfaces:** Produces the method `thread.switch` with `proto.SwitchParams { id, program }`, answered with the thread's `ThreadInfo` once the new agent has taken over, or with `ERR_SPAWN`.

- [x] Failing tests, with stand-ins for Claude Code and an agent of the Agent Client Protocol: it switches and the old program is gone; it switches back; the new agent ends at once, does not exist, is the same one, or never gets ready (time is passed in); a busy or asking agent, a terminal, and an unknown agent are refused; a message sent meanwhile goes to the new agent; `chat.interrupt` and `thread.kill` call it off; a question that the old agent asks meanwhile can be answered, and the switch goes on after it.
- [x] Implement. `ThreadInfo.agent` changes, and `name` too if it was the agent's. Subagents of the old agent are done. Commit.

### Task 4: `vein switch <id> <agent>`

**Files:** Modify `vein/args.blood`, `vein/main.blood`, `proto/client.blood`. Test `vein/args_tests.blood`, `proto/client_tests.blood`, `scripts/chat-smoke.ps1`.

- [x] `proto.has_switch(version: str) -> bool`, false before 0.9.0. The command waits and prints `t1 goes on with Codex.`
- [x] The smoke script switches a chat from one stand-in to the other, sends a message, sees that the history has arrived, and that a failed switch keeps the agent. Commit.

### Task 5: The menu in the window

**Files:** Modify `app/talk.blood`, `app/draw_talk.blood`, `app/model.blood`, `app/main.blood`, `app/form.blood`. Test `app/talk_tests.blood`, `app/draw_tests.blood`.

**Interfaces:** `TalkMsg.Menu`, `TalkMsg.Choose { agent: str }`, `TalkMsg.Switch`; `Effect.Switch { id: str, program: str }`; `Sent.Switch`; `TalkView.menu: Option<str>`, which is empty while no agent has been chosen.

- [x] Failing tests: the button has the agent's name and works only while it is idle and the server knows switching; choosing shows the warning; switching sends `Effect.Switch`; a refusal is shown; names stand at the messages once there are two agents.
- [x] Implement with small changes, because the new look changes the same files. Commit.

### Task 6: README, version, gate, real agents

- [x] README: "Chats", the command list, how it works. `VERSION`, `vein/package.blood` and `app/package.blood` are `0.9.0`.
- [x] Check, lint, all tests, builds, the five smoke scripts. A real conversation between two real agents, in a home and a folder of its own.
- [x] Push and open the pull request.
