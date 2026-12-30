# The agent tree for people who lead many agents: design

## Why

The tree shows who started whom, who talks to whom, and who works, waits or has finished. It does not say what an agent is for, what came of it, or what holds things up, and from the tree a person can only open an agent. Agents that other tools started are not in it at all, and a lead that waits for several others has to ask about each one again and again.

## Goals

1. **Task, time and result in every box.** What an agent was asked, how long it has been doing what it does, and what it said at the end.
2. **Progress of a branch.** The box of a lead counts what is done, working and waiting below it, and what hangs below can be folded away.
3. **Answer from the tree.** A list of all agents that need the person, with the whole question and its buttons, for chats and for terminals.
4. **Agents of other tools.** `vein report` puts them in the tree.
5. **Plans.** A lead hands Vein tasks and what each waits for. The tree shows them, and `vein plan wait` wakes the lead once when a group is over.

## Not goals

- Starting, stopping or steering agents in the tree, a timeline, and signs of trouble such as two agents that change one file.
- Vein deciding anything: it does not start the next task, does not hand out work, and never answers a question for the person.
- Keeping any of this on disk. It lives as long as the server.
- The names of other tools in the product. `vein report` is for any of them.

## What must not happen

- An answer reaches another question than the one that was shown, or a question that was not shown whole.
- An agent is shown as working when nobody knows whether it is.
- What Vein adds costs an agent tokens that it did not ask for, or makes it wait.
- What an agent or a tool says is shown with characters that hide or change other text.
- A new window fails with an older server, or an older window with a new server.

## Approaches

| Question | Chosen | Instead of |
| --- | --- | --- |
| How does Vein learn what a terminal agent was asked? | A hook of Claude Code (`UserPromptSubmit`), in the background and without output, beside those there are. What `vein send` sent counts for every agent. | Reading the screen, which is a guess. |
| How is a question in a terminal answered? | The server reads the menu from the screen, gives it an id made from its text, and presses the key only while the very same question is on the screen. For a request for permission only "yes, once" and "no" are offered; everything else is answered in the terminal. | Sending keys from the window, which could hit the next question. |
| How do other tools report? | One command, one report at a time or many as lines of JSON. How long ago the last one came is always known, and an old one is shown as old. | A plugin for each tool. |
| Who says that a task is done? | The one who does it, or the lead, with `vein plan done`. An agent that ends before that has failed. | Taking the end of a turn for the end of a task. |
| How does a lead hear of it? | It runs `vein plan wait`, which ends when the group is over and prints only what is new. | Typing into its terminal. |

## Shared types

`proto/agents.blood` has the types and says what each field means. Windows that called `agents.watch` get `agents.about`, `agents.guest`, `agents.gone`, `agents.ask` and `agents.plan` whenever something changes. Tools and the command line call `guest.report`, `plan.set`, `plan.change`, `plan.show`, `plan.wait` and `chat.answer`, which now also works for terminals.

Ages are told in milliseconds, as for messages, so that no two clocks have to agree. Nothing is told again only because time has passed.

## In the window

Where the diagram is and how its boxes stand is in `2026-12-30-tree-sidebar-design.md`, which counts where the two differ.

- A box has the name, then what the agent does and since when, then its task, or its result once it has finished, or its question. A box with others below also has their progress, such as "3 of 5 done, 1 needs you", and a sign that folds them.
- A folded box stands for all that is hidden below it, also for the lines of messages.
- Tasks that nobody has begun hang below the lead as quieter boxes that say what they wait for.
- A guest of which nothing was heard for five minutes while it worked or waited says how long ago that was, and no longer counts as working. It has nothing to open.
- "2 need you" in the head opens the list of questions beside the diagram, where the messages of two agents are shown today. The plan of a lead opens there too.
