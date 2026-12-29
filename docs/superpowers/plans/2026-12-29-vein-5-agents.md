# Vein 5: More Agents Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Antigravity, Cursor, Grok Build and OpenCode run as chats, in the window and from the command line.

**Architecture:** One new file, `chat/acp.blood`, translates between the Agent Client Protocol (version 1) and the conversation that `chat.Talk` already keeps. It does no I/O, like the adapters for Claude Code and Codex. The server, the window and the command line only learn the new names.

**Tech Stack:** Blood 0.0.26, Agent Client Protocol 1 (https://agentclientprotocol.com/protocol/v1), Antigravity CLI 1.6.2.

**Spec:** `docs/superpowers/specs/2026-12-29-agents-and-switching-design.md`. Switching is plan 6, written once this works.

## Global Constraints

- Everything from plans 1 to 4 still holds: `blood check`, `blood lint` with 0 findings, `blood test` green, Windows 11 x64 only.
- Vein never answers an approval by itself, and only ever chooses an option of kind `allow_once` or `reject_once`.
- What is approved is shown whole. What Vein cannot show can only be declined.
- Vein passes no model, mode or sandbox, offers the agent neither files nor terminals, and never starts a sign-in.
- Agents and their arguments, after a person's own: `agy` `acp`; `cursor-agent` `acp`; `grok` `agent stdio`; `opencode` `acp`.
- Shown as: Antigravity, Cursor, Grok Build, OpenCode.
- `VERSION` becomes `0.4.0`.

## Review Focus

1. **Text that comes after the turn's result.** Grok Build's documentation expects it. It belongs to the last message, and the thread stays idle. (Task 2)
2. **An approval that names only a tool call's id.** The protocol allows it. What was said about that call earlier is shown; if nothing was, it can only be declined. (Task 3)
3. **An approval from a subagent's session.** OpenCode sends these with another session id. A person must see them, or the agent waits for ever. (Task 3)
4. **Not signed in.** The error can come when the session is made or at the first message. Both must say which command to run. (Task 2)
5. **Interrupting while an approval is open.** The protocol demands the answer `cancelled`, not a refusal. (Task 3)

---

### Task 1: The new agents have names

**Files:** Modify `chat/talk.blood`, `hub/handle.blood`, `proto/client.blood`, `vein/main.blood`. Test `chat/talk_tests.blood`, `proto/client_tests.blood`.

**Interfaces:**
- Produces: `pub enum Agent { Claude, Codex, Antigravity, Cursor, Grok, OpenCode }`; `pub fn Agent.label(a: Agent) -> str`; `pub fn proto.has_agent(version: str, agent: str) -> bool`, false for anything but `claude` and `codex` when the version is before 0.4.0.

- [ ] **Step 1: Failing tests.** `"every agent has a name, a label and arguments"`: `agent_of("agy") == .Some(.Antigravity)`, likewise the others; `agent_of("agent") == .None`; `Agent.Grok.args() == ["agent", "stdio"]`; `Agent.OpenCode.label() == "OpenCode"`. `"an older server does not know the new agents"`: `!has_agent("0.3.0", "agy") && has_agent("0.3.0", "codex") && has_agent("0.4.0", "agy")`.
- [ ] **Step 2:** `blood test chat` and `blood test proto` side by side. Expected: both fail.
- [ ] **Step 3: Implement.** `Talk.program` uses `label`. The refusal in `Hub.run` reads `only claude, codex, agy, grok, cursor-agent and opencode can run as a chat`. `vein run --chat` prints `OLD_SERVER` when `has_agent` is false.
- [ ] **Step 4:** The same tests pass.
- [ ] **Step 5:** Commit `feat: names for the new agents`.

### Task 2: A conversation over the Agent Client Protocol

**Files:** Create `chat/acp.blood`, `chat/acp_tests.blood`. Modify `chat/talk.blood`.

**Interfaces:**
- Consumes: `Talk.write`, `wrote`, `start_tool`, `end_tool`, `ready`, `turn_over`, `finish`, `trouble`.
- Produces: `Talk.acp_hello()`, `acp_say(text: str)`, `acp_interrupt()`, `acp_take(c: std.json.Cursor) fails { std.json.Bad }`; the field `Talk.session: str`.

Requests have the ids 1 (`initialize`), 2 (`session/new`) and from 3 on (`session/prompt`). `session/new` gets the thread's folder and `"mcpServers":[]`.

- [ ] **Step 1: Failing tests,** with lines recorded from Antigravity 1.6.2, shortened, with made-up ids and paths:
  - `"hello, a session and a message"`: `Idle` after the answer to 2, `Working` after `say`, `Idle` after `stopReason: end_turn`.
  - `"pieces of a message become one entry"`: two `agent_message_chunk` with one `messageId` give one entry, and another `messageId` starts the next.
  - `"a tool runs and ends"`: `tool_call` and then `tool_call_update` with `completed` give one entry with step `Done`, the first title, and the command from `rawInput`. A `diff` in `content` shows its path and new text. An update without a `tool_call` before it makes the entry too.
  - `"text after the result belongs to the last message"`: status stays `Idle` and there is no new entry.
  - `"an agent that is not signed in says how"`: error `-32000` on id 2 ends the chat with a note that has `agy login`, `cursor-agent login`, `grok login` or `opencode auth login`; on a prompt it ends only the turn.
  - `"other ways to end"`: `max_tokens`, `max_turn_requests` and `refusal` each leave a note; `cancelled` after an interruption leaves `Stopped.`
  - `"another version of the protocol is not guessed at"`: `protocolVersion: 2` ends the chat with a note.
  - `"what Vein does not offer is refused"`: a request for `fs/read_text_file` gets error `-32601`.
- [ ] **Step 2:** `blood test chat`. Expected: fail.
- [ ] **Step 3: Implement.** Updates for another `sessionId` are ignored. Thoughts, plans, usage and commands are ignored. Interrupting sends the notification `session/cancel`.
- [ ] **Step 4:** `blood test chat` passes.
- [ ] **Step 5:** Commit `feat: conversations over the Agent Client Protocol`.

### Task 3: Approvals

**Files:** Modify `chat/acp.blood`, `chat/talk.blood`. Test `chat/acp_tests.blood`.

**Interfaces:**
- Produces: `Wording.Acp`; `Talk.acp_reply(o: Open)`, `Talk.acp_refuse(o: Open, why: str)`. `Open.keys` holds the ids of the `allow_once` and `reject_once` options, empty where there is none.

- [ ] **Step 1: Failing tests:**
  - `"allowing picks the option for once"`: offered `allow_always` first and `allow_once` second, `allow` answers with the id of the second. A request id that is a string comes back as a string.
  - `"declining picks the refusal for once"`; without one the answer is `cancelled`. The tool's entry gets the step `Declined`.
  - `"without a way to allow once it can only be declined"`: the question has the one choice `decline`.
  - `"the question shows all that is known"`: title, kind, places, every field of `rawInput`, and diffs, with hidden characters written out.
  - `"a request with only an id shows what was said before"`, and with nothing said before it can only be declined.
  - `"a subagent's request is asked too"`: another `sessionId`.
  - `"an interruption answers open requests with cancelled"`, for the one that is open and those behind it, before `session/cancel` is sent.
- [ ] **Step 2:** `blood test chat`. Expected: fail.
- [ ] **Step 3: Implement,** with `approval`, `refusal` and `visible` as they are. `refusal` moves from `chat/codex.blood` to `chat/talk.blood`.
- [ ] **Step 4:** `blood test chat` passes.
- [ ] **Step 5:** Commit `feat: approvals over the Agent Client Protocol`.

### Task 4: The window

**Files:** Modify `app/form.blood`, `app/draw.blood`, `app/model.blood`, `app/alerts.blood`. Test `app/form_tests.blood` (new), `app/draw_tests.blood`, `app/alerts_tests.blood`.

**Interfaces:**
- Consumes: `chat.agent_of`, `Agent.label`, `proto.has_agent`.

- [ ] **Step 1: Failing tests:**
  - `"the form offers every agent"`: Claude Code, Codex, Antigravity, Grok Build, OpenCode, PowerShell, Other…, in two rows that fit in the dialog.
  - `"a typed command can be a chat too"`: `C:\bin\cursor-agent.cmd` under Other… offers Chat; `npm run dev` does not.
  - `"an older server is explained"`: a chat with `agy` and server `0.3.0` gives the message that is there for chats and older servers.
  - `"a chat that rests is done, whatever its agent"`: an alert comes for a chat with `opencode`, and still none for a terminal with it.
- [ ] **Step 2:** `blood test app`. Expected: fail.
- [ ] **Step 3: Implement.** For a chat with Antigravity the form says: `Antigravity will not ask whether you trust this folder, and may change files in it without asking, depending on its settings.`
- [ ] **Step 4:** `blood test app` passes.
- [ ] **Step 5:** Commit `feat: start the new agents from the window`.

### Task 5: The real programs, and the documentation

**Files:** Modify `scripts/chat-smoke.ps1`, `README.md`, `skills/vein/SKILL.md`, `docs/superpowers/specs/2026-12-29-vein-design.md`.

- [ ] **Step 1:** `chat-smoke.ps1` gets a second stand-in, `opencode.cmd`, that speaks the protocol: one approval declined, one allowed, one interruption with an approval open. Its last check expects the new refusal for `cmd.exe`.
- [ ] **Step 2:** Build both programs side by side, then run the four smoke scripts side by side. Expected: four times `ok:`.
- [ ] **Step 3:** With the real `agy`, in a temporary repository: one approval, one refusal, one interruption. Only what was allowed may have happened. Write the result into the design's table.
- [ ] **Step 4:** The README names the agents, and says: `Cursor, Grok Build and OpenCode have only been tested with a stand-in that speaks their protocol.`
- [ ] **Step 5:** `blood check`, `blood lint` and `blood test` for each package side by side. Expected: all clean.
- [ ] **Step 6:** Commit `docs: more agents`, push, and open a pull request into `main`.
