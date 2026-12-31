# What agents do: design

Group A of `docs/superpowers/2026-12-30-roadmap.md`: changes 19, 22, 18 and 168.

## Why

Every list, sound and wait in Vein rests on what an agent does just now. Vein reads that from the title and the last lines of the screen, and knows only Claude Code and Codex. When it is wrong, a person waits for nothing or misses a question. It also says "idle" for four different things: done, failed, still busy in the background, and "I have asked you something".

## What is known

- Programs can say their state themselves, with OSC 7501 (Program Status Protocol, revision 0.4). Claude Code does since a while; 2.1.358 also lists its background commands there. `vt` parses these reports as `Event.OscExt(.ProgramStatus { .. })` and answers the question whether they are understood.
- **Claude Code does not send them to Vein on Windows** (seen with 2.1.358 on Windows 11, build 26300). It asks first, and Windows' ConPTY keeps back the answer; and behind the question Claude Code asks for the kind of terminal, which ConPTY answers itself, before Vein can say anything. Claude Code takes that for the end and never reports. So of Claude Code, Vein knows what the hooks, the title and the screen tell. With the answer put into its input early enough it does report, which is how the rules below were checked. They count for each program that reports without asking.
- No such report of Codex is known. It keeps the reading of the screen, as does every program that reports nothing.
- The `Stop` hook of Claude Code has the whole last answer (up to 80,000 bytes) and the list of background tasks, of which Vein keeps only the subagents.

## Approaches

1. **New values of `proto.Status`.** Clear, but an older window or an older `vein` cannot read a value it does not know, and every wait, plan and message rule would have to say what the new ones mean.
2. **`Status` stays, and a thread gets a detail beside it.** All rules about waiting and sending go on as they are, and an older window just does not see the detail. Chosen.
3. **Only in the window, from the texts.** Then `vein ls`, `vein events` and a second window know nothing of it.

## States

`Status` stays `Working`, `Blocked`, `Idle`, `Exited`. `ThreadInfo` gets two fields with defaults:

- `detail: Detail = .Plain`, one of `Plain`, `Failed`, `Background`, `Asks`
- `why: str = ""`, one line of at most 200 characters

| Status | Detail | Meaning | `why` |
|---|---|---|---|
| Idle | Plain | done, or never asked anything | empty |
| Idle | Failed | its turn stopped with an error | the program's message |
| Idle | Background | its turn is over, and commands or subagents that it started still run | such as "2 commands, 1 subagent" |
| Idle | Asks | its last answer ended with a question | the question |
| Blocked | Plain | needs a person, as today | the program's message, if it gives one |
| Exited | Failed | the program ended with a code other than 0, and not by Ctrl+C (`0xC000013A`, or 130 from a shell such as that of Git) | "exit code 1" |
| Exited | Failed | the program has no exit code, and Vein did not end it: it crashed | "crashed" |

If several hold, the first of Failed, Asks, Background counts. Whether a person has looked at what is done stays a matter of the window.

An agent whose turn is over is `Idle` also while its background commands run, although Claude Code reports `working` then. Otherwise `vein ask` and `vein wait` would wait for a development server for ever.

- The hooks tell when a turn begins and ends. A program without hooks is as it says itself.
- `StopFailure` comes instead of `Stop` when an API error ends the turn: Idle and Failed, with its message, also if the program reports nothing itself. A chat has failed when its agent says that the turn ended with an error or for want of something, but not when someone has stopped it.
- `working` after the end of a turn means Idle only while something is known to run in the background: commands that the hook counted, subagents, or what the program lists as working in its own reports. If nothing is, the agent works: it goes on by itself.
- Some turns begin without a hook, such as one with `!command`. Title and screen show those (`esc to interrupt` stands there only during a turn), so an agent that looks at work is Working also beside something in the background.
- A message that Vein sends begins a turn, but not every message does, such as `/clear`. If no hook has told of a turn after 5 seconds, the last one is still over.
- No hook tells that a person has stopped a turn. Claude Code reports `idle` then, also beside something in the background, and what it lists as working still runs.
- The number of commands comes from the hook. Once the program has listed what it runs and lists nothing more, there are none. After a turn that was stopped or has failed the number is not certain, so `why` says "commands" without one until the next `Stop`.
- Each hook is a program of its own, so they do not always come in order. Claude Code gives each turn an id (`prompt_id`) and tells it with every hook: the prompt and the end of a turn have the same one. A message that comes while a turn runs is told at once with the id of that turn: it has *joined* it. That does not say that the turn takes it. Claude Code 2.1.358 takes it between two tools, or else answers it in a turn of its own after that one. If the turn has only just begun, a new one takes its place, answers all its messages, and the first one never ends. Of such a turn only the end is told, with an id that is new. `vein hook` passes the id on (`Report.turn`).
- What is told of a turn before the last one changes nothing. An end with an id that is new is that of a turn that began without a hook, such as one with `!command`, and is taken, however soon it comes, but not while a turn runs whose prompt was told, unless a message has joined that: then it ends the running turn and counts as the last one, also for what stands beside the status. Otherwise the running turn goes on until its end is told, or until the agent has rested for 2 seconds or works again after a rest, because no hook tells that a person has stopped it. A prompt that is told after the end of its turn begins nothing, unless its message was sent after that end.
- Each message that Vein sends belongs to the turn whose prompt it is or is part of, and the answer of a turn goes to those who wait for its messages. It does not matter which of prompt and end is told first. A turn can end more than once, when a `Stop` hook of the person's own lets it go on; what was told before a message was sent is no answer to it. The answer of any other turn is not handed to them, but for messages that have joined a turn. These wait for an end with an unknown id, and get what is said there. If the turn that they joined had no end by then, all its messages get it. Once the agent has rested for 2 seconds without such an end, they get the answer of the turn that they joined. If it works again sooner, that can be their own turn, so they get it only 2 seconds after a prompt has told of another turn, because the end of their own can be told later than that prompt. A turn that has ended without a word can still be told of again for as long; after that its messages have no answer. As soon as it is certain that nothing can be known for a message any more, its waiter is told so, also while the agent works, but not if it is the last message and no other turn was told of since: then the screen shows its answer once the agent is idle. If a prompt tells of a new turn before that, and the agent was not seen to rest in between, the new turn can have been theirs already: then their result is `unclear`, and the message of that prompt waits like one that has joined. A `!command` that a person types in just that time is taken for the turn that answers them, as is a turn after theirs if a person types during theirs once the agent has rested for 500 ms, because that prompt looks like the beginning of theirs, and so do all that joined get the answer of the last one if the turn took in only some of them, because no hook tells either. If no turn is told for a message, such as `/cost`, its waiter waits until the agent has been idle for 2 seconds and gets what was said last. If a turn is told but not its end, as when a person stops it, or it ended without a word, it gets what the screen shows then, but only if its message is the last one that was sent and no other turn was told of since. Otherwise the result has no text and is `unclear`, and `vein ask` says so and ends with 1. The same goes for programs without hooks.
- Who waits without having sent a message waits for the last message or turn that is known, unless that has its answer already, and otherwise until the agent is idle. If that has no answer by then, they get what the agent said last in words since Vein sent it a message, to whomever; a turn that ended without a word does not take that away. If nothing was said, they get what the screen shows. For them the result is never `unclear`.
- Messages are known by their text, without white space. Of those that are alike, the first one goes first.
- Questions to one agent are taken one at a time, because messages that come at once are answered together. A caller of `thread.wait` that wants to send a message then says so (`to_send`, false by default). Of these, the server lets go one at a time, in the order in which they began to wait, and only once the last turn is told of whole. The others wait on until the message of that one has come and its turn is over, or until it has closed or has sent nothing for 1 second. If the agent asks something or ends, all are told, and the timeout of each counts from its own start. `thread.send` itself is not held up, and neither is a person who types or an older `vein`.
- Messages, ids and answers are kept only as long as somebody can wait for them: while the connection that sent the message is open, somebody waits, or it is the last one. Texts whose prompt was not told, and answers without a message, go after 2 seconds of rest. The ids of the last 33 turns are known.
- Older versions of Claude Code give no ids. `vein ask` never gets an answer before the agent is idle then, and gets what was said last. For the state, the time decides: an end that is told within 500 ms after a beginning is most likely that of the turn before. It is kept, and counts once the agent has neither looked at work nor asked anything for 3 seconds, unless the next turn or a message came. Its question counts only if the agent had worked for a second before and stopped then. If a turn that was told of had not ended when the next one began, the second counts from that beginning. An error can come at once, so it is taken also right after a message; if the agent is seen to begin to work after it, it was that of the turn before.
- What a program said of itself before a turn began does not end that turn.
- Not mended: if the agent rests for 500 ms or more before a turn of which only the end is told, and another message comes during that turn, those who wait can get the answer of another turn.
- Not mended: if the screen shows for 500 ms or more during a turn that the agent rests, and the late end of a turn whose prompt was not told comes after that, as of a `!command`, that end counts as the last one, and what stands beside the status is that of it. A turn that a person has stopped looks the same.
- Not mended: if a person stops a turn, new work begins within half a second and the hooks come out of order, "asks" or "failed" can be missing from the state.

## Reports of programs

- The server keeps the records of each terminal as the protocol says: one for each id, replaced as a whole, removed with everything below it by `clear`, at most 64, the one that was changed longest ago goes first. `ESC c` removes all. The end of the program and a new prompt of a shell (OSC 133 A) remove `working` and `blocked`.
- While there is a root record, it decides: `working` is Working, `blocked` is Blocked, `idle` and `done` are Idle, `error` is Idle with Failed. The title and single phrases on the screen are not asked, because an answer can hold those as text. Two things are Blocked in any case: a question that Vein can read for certain, with its choices, and a menu that it cannot read, known by its keys (`esc to cancel` with `enter to confirm`, `enter to select`, `tab to amend` or `do you want to`; `enter continue` with `esc skip`). `vein send` types a text and Enter, which could choose something there, and not every program reports each menu: older versions of Claude Code did not report the question whether to trust a folder.
- Without a root record all is as today.
- In a shell, an agent can end without a word, and not every shell marks its prompts. So in a terminal whose own program is no known agent, `working` goes when nothing was printed for 60 seconds, and `working` and `blocked` go when a key or a message was typed and no report has come within 5 seconds after it. The screen decides then. `idle`, `done` and `error` go too, so that they do not stand for the next program: 5 seconds after Enter, and at once after a message, because a wait begins then. A key alone starts nothing. They stay for a program that is seen to be there still, although it has nothing new to report: one that fills the screen, or that went on printing for more than 2 seconds after its report, such as a clock. What the program has listed as working beside itself goes with it. There, `esc to interrupt` counts only while something was printed in the last 5 seconds: an agent that was killed leaves it behind.
- A known agent that has drawn nothing yet is starting. Only `working` and `blocked` end that.
- `settle` stays: an agent that was just sent something is not called idle before it has had time to react.
- The texts come from the program. They are only shown, in one line, without control characters and without marks that turn the direction of the text, and nothing is ever done because of them.
- This also works for an agent that a person started inside a shell.
- The name that someone gives a thread is made fit to be shown by the server too: one line of at most 100 characters, with hidden marks written out. If nothing is left of it, the thread is called after its program, as without a name.

## Questions at the end of an answer

- The last sentence of the last answer ends with `?`: the detail is `Asks`, and `why` is that sentence. White space, closing quotes, brackets and Markdown marks after the `?` do not count. A `?` inside code, also in an indented block, or in a link is none. `？` and `؟` ask too, and `。` ends a sentence. Chats follow the same rule with their last entry.
- It goes when the agent gets a message or a prompt, when it works again, and when a person puts it away (`thread.dismiss`, which also takes away Failed, of an idle agent and of a program that has ended with an error: that has only ended then, and keeps its exit code).
- It makes no sound and does not count as "needs you". It stands after those that are blocked.

## `vein events`

`vein events [--agent ID]... [--kind KIND]...` prints one JSON object on a line for each thing that happens, first the state of every agent as it is, and goes on until it is stopped or the server ends.

| Kind | Fields besides `kind`, `at` (milliseconds since 1970), `id`, `name` |
|---|---|
| `state` | `state` (working, blocked, idle, exited), `detail` (plain, failed, background, asks), `why`, `code` if it has exited |
| `question` | `title`, `choices`; when it is gone, `state` says so |
| `message` | `from`, `to`, `text` |
| `end` | nothing: the thread was removed |

- The questions that are open already come right after the first states.
- `id` of a message is who sent it. Each of the `choices` has `id`, `label` and `detail`. `code` is null if the program has none, such as one that a person has ended or that has crashed.
- Subagents are `working` or `exited`. Agents of other tools have what the tool says, and an `end` when it takes them back. The end of a thread is that of its subagents too.
- Everything but plain ASCII is escaped, so that no text can break a line or a terminal, and PowerShell reads it right.
- A line for a change comes once. A question that cannot be answered for a moment, such as after a change of the size, is not told again, and neither is one that is still there unchanged after a key.

With `--agent t2` it has that thread and what belongs to it, such as its subagents and the agents of other tools below it, but not other threads that it has started. If there is no such agent, it ends with exit code 1. When nobody reads its output any more, it ends without a word. The end of the server ends it with exit code 1 and a line on stderr. Words that are not in the table are not printed, so the form can be relied on. `vein ls` shows the detail in words at the end of the line, so that its columns stay as they are: "failed", "asks" or "busy in the background", and after a colon the reason.

## The window

- Three new signs, each with its word in the tip and the label: **failed**, **busy in the background**, **asks you something**. An ended program with an error has its sign with a slash. Lists, tabs and the tree use them; a tab shows the state that matters most: needs you, asks, failed, working, background, done, ended.
- The row of an agent that asks or has failed shows `why` in its second line or tip. A press on "Put away" in the menu calls `thread.dismiss`. It is there while the agent asks or has failed, and for an ended program that has failed, whose row, space and tab say "ended" after it.
- The taskbar and the sounds are as today.

## Not part of this

Windows notifications, rules for sounds, a list by urgency and answering from the list. The last two are group C.
