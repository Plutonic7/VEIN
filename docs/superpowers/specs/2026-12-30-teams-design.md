# Orchestration: a leader, its team, and presets for both: design

Status: approved by the owner on 2026-12-30.

What marks a decision: **(owner)** was asked for or chosen by the owner of Vein in the conversation on 2026-12-30.
Everything else is a proposal of the author, and approved with this document. The mockup to click through is
`docs/design/teams/teams.html`. Where it and this document differ, this document counts; the differences are listed under
"Where the mockup differs".

## Why

Vein has all the parts with which one agent can lead others: `vein run`, `vein plan`, `vein ask`, worktrees, the agent
tree. But nothing remembers a way of working. For every job, a person or a lead decides anew how many helpers there are,
which agent and model each one gets, who checks whom and when the person is asked, and arranges the panes by hand.

The owner wants to talk to one leader, explain the goal and the requirements, and have it set up the rest: the tree of
agents, the chain of command, the tabs and panes, and the best model for each task. Before that, a person says how sparing
with tokens it should be, how many agents there may be, and whatever else the leader should know. (owner)

## Words

- **Leader:** the one agent that the person talks to.
- **Lead:** an agent below the leader that has helpers of its own.
- **Team:** the leader and all below it. **Member:** each of them but the leader.
- **Branch of work:** an agent directly below the leader, with everyone below it.
- **Preset:** a saved setup for a team, in a file.

## Goals

1. A person starts an orchestration in the window, chooses its limits, and then talks to one leader. (owner)
2. The leader designs the team and the chain of command, and gives each task to the model that suits it. (owner)
3. The person sees the team and agrees before it starts. (owner)
4. Tabs and panes arrange themselves by level and by branch of work. The leader stands beside every branch of work. (owner)
5. The leader settles small things itself. What matters always reaches the person. (owner)
6. Limits hold, also when the leader forgets them.
7. Setups can be changed in every part, saved, passed on and imported. (owner)

## Not goals

- Vein leading by itself. It does not split work, start the next task, judge a result or send anything of its own accord. This
  is the rule of the roadmap, and it stays.
- A limit on tokens or money. Vein cannot count them.
- Keeping a running team over a restart of the server. That belongs to change 100.
- A shop or a list of presets on the internet, and downloading. Vein contacts no other host.
- Chats for members. They are terminals; a leader can be either.

## What must not happen

- The leader allows something that the person has kept for themselves, or that it has not read whole.
- A person believes that they are asked about everything dangerous, although Vein cannot promise that. The window says what it
  can and cannot hold back.
- An imported preset gives an agent rights, runs a program or changes a file by being imported.
- A question waits unseen because it is thought to be with the leader.
- Agents start that nobody agreed to, or more than the limit.
- Vein moves panes that a person has arranged, or takes the focus while someone types.
- Work in a worktree is lost when a team ends.

## Approaches

| Approach | For and against |
| --- | --- |
| Only instructions for the leader | Small, and works with what is there. Limits are only a request, nothing can arrange tabs, and long jobs drift. |
| **Vein knows the team (owner)** | The leader starts and directs everyone. Vein keeps the agreed team, holds the limits, arranges the window and records what the leader allowed. Needs work in the server, the commands and the window. |
| Vein runs the team | No step is forgotten, and coordination costs the fewest tokens. The largest and most rigid, and it breaks the rule that nothing starts or sends by itself. |

Where the leader stands:

| Approach | For and against |
| --- | --- |
| In a tab of its own | Every agent has more room. A person goes back and forth, and misses that the leader waits. |
| **At the left in every tab of its team (owner)** | It can be talked to from each of them. The other panes are narrower, so it can be hidden, and goes into a tab of its own in a small window. |

## How it goes

1. "Orchestration" beside "new agent" in an empty pane, and below "New thread" when a space shows nothing, opens the setup: in the first step a
   small box. The plus in the row of tabs has no menu, so it has no entry there.
2. The person chooses a preset, changes what they like, and presses "Start the leader". In the first step there is nothing else to change.
3. The leader starts and asks what is to be achieved. It asks back until the requirements are clear.
4. It proposes a team. The person sees it, can change models, and agrees or says "Not yet". In the first step it is a box that "See the team"
   above the leader opens, and the only change of a model there is to take what the leader suggests.
5. The leader starts the members. Tabs and panes appear as they do.
6. The leader waits, answers, checks, and reports. The person talks to it at any time.
7. The leader says when all is done, and what is where. The person merges, and ends the team.

## The setup

Always shown:

| Setting | Values |
| --- | --- |
| Preset | Those that come with Vein, and one's own |
| How much may it use? | Sparing, Balanced, Thorough |
| Agents at the same time | 1 to 16, without the leader |
| Folder | That of the space |

Folded away under "More", with one line that sums it up, such as "2 levels, one review per branch, Astra for design":

| Setting | Values |
| --- | --- |
| Leader | Agent and model, terminal or chat |
| Name of the job | Optional, for its worktree. Not part of a preset |
| Levels below the leader | 1 to 3 |
| Checking | The leader checks; one review for each branch; another agent reviews every result |
| Effort | Medium, as the agent has it set, High |
| Who does what | A list of kinds of work, each with an agent and a model |
| Notes for the leader | Free text, up to 8,000 characters: house rules, what is out of bounds, how to work |
| A team to begin with | None, or a team that the preset brings along (see "Presets") |
| What may happen without you | Four switches, see "Who decides" |

**How much may it use** sets the others to begin with. Each can be changed afterwards, and then stays as the person set it.

| | Sparing | Balanced | Thorough |
| --- | --- | --- | --- |
| Agents at the same time | 3 | 6 | 10 |
| Levels | 1 | 2 | 3 |
| Checking | The leader checks | One review for each branch | Every result by another agent |
| Effort of the models | Medium | As the agent has it set | High |
| What the leader is told | Do small things yourself, start a helper only if it saves more than it costs, prefer small models | Prefer the smallest model that does the task well | Prefer the stronger model when in doubt, and try two ways where it matters |

Below it stands: "This guides the size of the team, the models and the checking. It is not a limit on tokens, because Vein
cannot count them."

**Kinds of work** can be renamed, added and removed, up to 12. To begin with (owner):

| Kind | Agent and model |
| --- | --- |
| Hard thinking | Claude Code, `opus` |
| Design | Codex, `gpt-6.3-astra` |
| Reviewing | Claude Code, `opus` |
| Easier tasks | Claude Code, `sonnet` |
| Small, fast tasks | Antigravity, `gemini-helium` |

The leader is Claude Code with `opus`. `haiku` is offered as another model for small, fast tasks. The names of models change,
so each choice also takes one that is typed. An agent that is not installed is shown as missing, and a team that needs it
cannot start before another one is chosen. The leader gets the kinds as the person's wish. It cannot
change a model by itself, but it can suggest another one, see "The team".

How an agent and a model become a command:

| Agent | Model | Effort |
| --- | --- | --- |
| Claude Code | `--model M` | `--effort medium` or `high` |
| Codex | `-m M` | `-c model_reasoning_effort=medium` or `high` |
| Antigravity | `--model M-medium` or `M-high`, and `M-medium` for "as set" | in the name of the model |

A model name has letters, digits, `.`, `-`, `_`, `/`, `:`, `[` and `]`, and does not begin with `-`. Nothing else of a preset
gets into a command line. Other agents cannot be members in this version.

## Presets

Vein comes with three: **Quick fix** (Sparing, 2 agents, 1 level), **Everyday** (Balanced) and **Big feature** (Thorough).
They can be copied and hidden, not changed, so that a newer Vein can bring better ones.

**One's own.** "Save as preset" keeps all of the setup under a name. The list of presets in the settings of Vein has rename,
copy, change, delete, export and import. The setup opens with the preset that was used last.

**A team to begin with.** After a job, "Save this team as a preset" in the menu of the team also keeps its shape: the names of the
members, what each is for, their kinds, who is below whom, `reads` and `own`, but not the texts of the tasks. The leader gets it as a
suggestion and adapts it to the job. So a preset can be only limits, or a whole way of working such as "two builders and a
critic".

**The file.** One JSON file for each preset, in `teams` in Vein's own folder:

```json
{
  "vein_team": 1,
  "name": "Two builders and a critic",
  "about": "For features that touch the server and the window",
  "use": "balanced",
  "agents": 5,
  "levels": 2,
  "checking": "branch",
  "effort": "as-set",
  "leader": { "agent": "claude", "model": "opus", "chat": false },
  "kinds": [ { "name": "Design", "agent": "codex", "model": "gpt-6.3-astra" } ],
  "notes": "Never touch the checkout page.",
  "team": [
    { "name": "server", "for": "Everything in the server", "kind": "Hard thinking" },
    { "name": "tests", "under": "server", "for": "Tests for it", "kind": "Easier tasks", "own": false },
    { "name": "critic", "for": "Reads all of it", "kind": "Hard thinking", "reads": true }
  ],
  "may": { "edit": true, "answer": true, "allow": true, "start": false }
}
```

A file with a higher `vein_team` is refused with the advice to update Vein. A field that Vein does not know is named and left
out. Files over 256 KB are refused.

**Import (owner).** From a file, with "Import" or by its path in `vein team import FILE`, and from text on the clipboard.
Before anything is saved, the window shows all that is in it: the limits, the kinds with their models, the team, and the whole
notes, with characters that cannot be seen written out as in requests. In a terminal of the person's own the
same is printed, and `--yes` saves it. Called from a thread, `vein team import` never saves: it hands the file to the window, which
shows it for the person to decide, and `--yes` is refused.

- An import runs nothing. A preset cannot hold a command, arguments, variables or paths; a file with such fields loses them.
- What it wants under `may` is shown, but comes switched off. The person switches it on for themselves. The same holds for a
  preset that was put into the folder by hand: Vein keeps which presets it has saved with a person's consent, by a hash of the file.
- Notes are instructions for an agent, written by someone else. The window says so above them.
- For an agent or a model that is not there, the person chooses another one.
- A name that is taken gets a number, or replaces the old one if the person says so.

**Setups from elsewhere.** Other tools describe teams in many forms, mostly as text and as files for single agents. Vein does
not read these itself. "Make a preset from something else" starts an agent of the person's choice with a fixed task: read what
the person points it at, and write a file in Vein's form with `vein team import`. What comes of it is shown like any other import.

**Export** writes the file to where the person chooses, and says that the notes go along.

## The leader

It starts like any agent, as a terminal or, if chosen, as a chat. Its first message is
one line that comes with the start of its program: `Run this command and do what it says: C:/.../vein.exe team brief`.
For Claude Code it says "in Bash", because in PowerShell it writes the path in a way that no rule allows. The brief is not in the command line, because it is long and could not
go through `cmd.exe`, and because the leader can read it again after its conversation was summarized.

`vein team brief` prints, for the thread that calls it:

- its role, the setup and the notes of the person, marked as such;
- what to do: first understand the goal and the requirements and ask about gaps; then propose a team; then start, wait, check;
- how to split: branches of work that touch different files, a plan with `vein plan`, no agent for what is quicker done oneself;
- the commands below, with an example for each;
- who decides what, and that it must not use other ways to start agents.

A lead below it gets a shorter one with its part, and a helper gets three lines: its task, to whom it reports and how. So the
brief of a helper costs next to nothing.

**Its own checkout.** In a git repository the leader gets a worktree, `team-1` and so on, or by the name given in the setup.
Every branch of work gets a worktree that starts from there, and the leader merges finished branches into its own. Only the
person merges that into theirs. As with every worktree, changes that are not committed are not in it; the setup says so if
there are any. Without git, all work in the folder itself, the setup warns of that, and the switches "Edit and commit" and "Allow
safe commands" are off and cannot be switched on. Questions about the work still go to the leader.

**`vein` in a thread.** Today a thread only finds `vein` if the person has put it on `PATH`. From now on every thread gets the
folder of the running `vein` at the end of its `PATH`. A trial showed that the shell which Claude Code uses can still miss it, so the first
message and the briefs name the whole path, as long as no shell needs quotes for it.

**Its own rights.** So that Claude Code does not ask for every step, the file of settings that Vein already gives it with
`--settings` allows the leader and leads `vein team`, `vein plan`, `vein ls`, `vein read`, `vein diff` and `vein send`, and
helpers `vein team brief`, `vein team report`, `vein plan done`, `vein plan fail`, `vein diff` and `vein send`. A leader or lead that may edit is also allowed `vein commit`.
The server knows who is what and refuses the rest. Not among them are `vein run`, `vein keys`,
`vein push`, `vein pr` and `vein rm`. An agent of a team can send messages only within its team, because a shell would run the text as a command,
and each message says who sent it. It can also change plans only within its team, and look at any. If whoever it writes to has a question open, it hears that this is for the person and to try again
later, and not how to answer.

**Editing and committing.** With the switch "Edit and commit in the team's own worktrees" on, members start so that they can change files
there and commit them without a question: Claude Code with `--permission-mode acceptEdits` and with `git add` and `git commit`
allowed in that file, Codex with `--sandbox workspace-write`, Antigravity with `--mode accept-edits`. A member with
`reads` gets no line of git in that file. Nobody gets one for `git status`, `git diff` or `git log`, because the last two can write any file with `--output`; Claude Code runs what only reads without one. The
leader may in addition `git merge` in its own worktree. Each member commits its own work before it ends its task, but not one of Codex: a trial showed that its
sandbox lets it change files and not `.git`. The brief of whoever is above it says to commit that work with `vein commit`, which a leader or lead may run for this. With the switch off,
no such argument is given, and each agent asks as the person has it set. Every other setting of the person stays.
That is also so for a member of Claude Code with `reads`: Vein gives it no permission mode, so the person's own decides, also when it is `auto`.

**A known limit.** The server knows an agent by `VEIN_THREAD`. A program without it counts as the person, so an agent that takes it
away could do what only the person may, such as agreeing to a proposal. What stands against that is the agent's own check of commands.

## The team

**Proposing.** `vein team propose [FILE]` reads the team as lines from a file or stdin:

```text
design [Design]: Look and colours of dark mode
icons under design [Small, fast tasks]: Redraw 12 icons
build [Hard thinking]: Theme switch, and joins the parts
tests under build [Easier tasks]: Tests for the switch
review [Reviewing] reads: Reads both branches
suggest review claude sonnet: Two small changes, no new logic
```

A name, whom it is under, its kind of work, `reads` for one that is not to change files, and what it does. Vein refuses more
levels than were set, a kind that is not in the list, names that are there twice, circles, and a member that changes files under one with
`reads`, because nobody in charge of its work could merge it. There may be more members than
may run at the same time, up to 64; the leader is told that they have to take turns.

**Suggesting another model (owner).** The person has set Opus for reviewing, and the leader thinks that Sonnet is enough: with a line `suggest
NAME AGENT MODEL: WHY` it says so. That goes both ways, also for a stronger model. It can name any agent and model that the setup offers. The proposal then shows "Claude Opus, as you
set it" and below it "The leader suggests Claude Sonnet: Two small changes, no new logic", with a button "Use Sonnet". Until the person
presses it, their own choice counts, also if they start the team without looking at it. If the team starts without being shown, the person's
choice counts too, and the suggestion stands in the menu of the team. The leader can also suggest one later, for a member that has not started or that is to
start again, with `vein team propose`. `suggest` cannot be the name of a member.

The command waits until the person has decided, prints the team as agreed with changed models, and ends with 0. After "Not
yet" it ends with 3 and prints what the person wrote. `--timeout` ends it with 124, and the proposal stays. With "Start the team without showing it to me first" it is
agreed at once, and shown all the same.

In the window, the proposal stands at the right of the leader: the tree, for each member what it does, where it works and its
model, which can be changed. Below are "Start this team" and "Not yet", with a line to say why. As with questions, a
press counts only once the proposal has been shown for half a second. It counts as something that needs the person.

**Starting.** `vein team start NAME [TEXT]` starts an agreed member with its agent, model, worktree and parent, marks the task of the same
name in the plan as begun, and prints the id. The server keeps `TEXT` and gives it out in the member's brief. The member's program starts with the
same first message as the leader's, so nothing has to be typed into a terminal that may not be ready. If the agent first asks whether to trust
the folder, that question goes to the person, because agreeing to a team does not answer it, and the member goes on by itself afterwards. One command
instead of four saves the leader steps and tokens. A lead starts those below it, and the leader anyone.

The server refuses, with exit code 3 and the reason in a line:

- a member that was not agreed, or one that runs already;
- one more than the number of agents at the same time. Everyone counts whose program runs, also when idle;
- `vein run` from any thread of a team.

**Changing.** `vein team propose` again shows the person only what is new or different, and leaves the others as they are. A member
that has ended can be started again without asking.

**Where members work.** Each branch of work has one worktree, which its helpers share, unless a line of the proposal says
`own`. A member with `reads` gets none: it works in that of the one above it, so a reviewer below the leader works in the leader's. It reads what is not merged yet with
`vein diff ID`, which every member may use. It is started without the right to change files as far as its agent can do that (Claude
Code without its tools for editing, Codex with `--sandbox read-only`, Antigravity with `--mode plan`), and its brief says so. The brief tells leads to give helpers in one worktree different files.

**Waiting.** `vein team wait [--timeout S]` ends as soon as something needs the caller and prints it: a task that is over, a
question for it, a member that ended or failed, also whether the person has stopped it, one that rests for 10 seconds
although its task is not over, a change by the person (see below). What happened between two calls is not lost. Claude Code runs it in the
background and is woken by its end; others wait in the foreground.

**Reporting.** `vein team report TEXT` is for members: a line to the one above. `vein plan done` stays the way to end a task.

**What the person can change meanwhile.** In the menu of the team: the number of agents, the levels, the switches, and the model of members that have
not started. They can stop any single member. The leader hears of each through `wait`. A lower number stops nobody; it only holds back the next start.

**If the leader ends** by itself, its members run on, all questions go to the person, and nobody can start more. "Start the leader again" in its pane starts
a new one in the same worktree, whose brief also has the team, the plan and what is open. The team is only over when it is ended.

**Ending.** The leader may stop its members with `vein team stop NAME`, when their work is accepted. "End the team" in the window stops all of
them after a confirmation that names those still at work. It removes no
thread and no worktree, and lists the branches that are not merged into the leader's. Removing them is as today: work that is not
committed is protected, and a branch stays when its worktree goes. A worktree that several threads share goes with the last of them.

**What Vein cannot hold back.** Agents can start subagents inside their own program, and any program can run any command. The limits
stop a leader that forgets, not one that wants around them. The README says this, as it does for messages between agents.

## Who decides

Four switches, all under "What may happen without you":

| Switch | To begin with |
| --- | --- |
| Members edit and commit in the team's own worktrees | on (owner) |
| Leader answers its team's questions about the work | on |
| Leader allows safe commands inside the team's own worktrees | on |
| Start the team without showing it to me first | off |

Always for the person: deleting things outside the worktrees, publishing, spending money, and changing what was asked for. (owner)

**The way of a question.** If a member is asked for permission or asks something with choices, and the switch for it is on, it first goes to
the leader, which hears of it through `vein team wait` with the whole question and its id.

- `vein team allow NAME ID` and `vein team decline NAME ID [WHY]` answer a request for permission, "yes, once" or no.
- `vein team answer NAME ID CHOICE...` answers a question about the work.
- `vein team ask-person NAME ID [WHY]` passes it on, with a line of the leader's own.

Ids are only unique within a thread, so each command names the member too.

A member can also end its turn with a question in its text ("asks you something" in the design of the agent states). It has no
id and no choices. If the switch for questions is on, the leader hears of it in the same way and answers with `vein send`. The rest of
this part holds for it as well, the two minutes too.

It goes to the person at once if its switch is off, if Vein cannot read all of it, if it is a
question in a terminal of an agent other than Claude Code and Codex, or, for a request for permission, if the member works outside the worktrees of the team, among which is the leader's.
It also goes to them after two minutes without an answer, and when the leader has ended or waits for the person itself.
Until then it is shown as "with the leader", without amber. The person can answer it first at any time.

**Reading the whole request.** Vein answers a question in a terminal only if all of it is on the screen, and a low pane cuts it off. So a helper only
gets a place in the column if at least 24 rows fit; the others keep the size of 40 rows with which they started, and are in the list. Changes
to files by Codex can never be read from its screen, but with `workspace-write` it does not ask for those in its worktree. The step for
questions begins with a trial on real requests of all three agents. If more than one in five still goes to the person only because it could
not be read, the whole request of Claude Code is taken from its hook `PermissionRequest` instead.

**Never allowed by the leader.** The server refuses `vein team allow` for a request in which it recognizes one of these, and
passes it on: `git push`, `gh`, `git reset --hard`, `git clean`, `rm`, `del`, `rmdir`, `Remove-Item`, `npm publish` and
its like, `curl`, `wget` and `Invoke-WebRequest`, `ssh`, `scp`, `docker push`, `terraform`, `kubectl`, `vercel`, `netlify`,
`aws`, `gcloud`, `az`, and Vein's own `vein answer` and `vein keys`. This is a net below the judgement of the leader and not a promise, because a
script can do the same under another name. The window says so at the switch: "The leader judges what is safe. Vein only
stops commands that it knows."

**In a team, only its leader and the person answer.** `vein answer` and `vein keys` from any thread for a member are refused.
For that, both commands say from which thread they come. Outside of teams nothing changes.

**The record.** Every answer of the leader is kept with the time, the member, the whole request and the answer, in memory, the
last 500. "Allowed 3, answered 1" in the head of the leader opens it.

## In the window

```
^ Vein            | ~ design | ! build | o review | +                      - [] x
Spaces          + +--------------------+----------------------+-----------------
  shop            | Leader        Opus | Build lead      Opus | settings page
                  |                    |                      |
Agents in shop    | Both branches are  | The switch works.    |
  Leader          | under way.         | For the contrast ... +-----------------
v dark-design     |                    |                      | tests
    Design lead   | Allowed 3,         |                      |
v dark-build      | answered 1         |                      |
    Build lead    |                    |                      |
```

- **The leader's tab** is the first in the row and always there. It is the tab of the setup, which becomes that of the leader. In it, the
  leader has the whole width, or the proposal beside it. It is saved like any tab.
- **Tabs.** Each branch of work has one, called after the agent directly below the leader. It is made when the first
  agent of the branch starts, at the right end. The shown tab and the focus do not change.
- **Panes.** The lead of the branch is large at the left, its helpers stand in a column beside it, as many as get 24 rows each, at most three. Helpers of
  helpers come after them if there is room. All others are in the list and in the agent tree, and open with a click.
- **The leader** also stands at the left in every tab of its team, with 40 percent of the width to begin with; the gap can be dragged. That is the agent of the first tab, shown
  a second time but never twice at once. A tab that does not belong to the team is shown without it.
- **Ctrl+Shift+L** hides it and brings it back. Its tab in the row is amber when it needs the person, also then.
- **In a small window,** when a pane would get narrower than the smallest that Vein allows, the leader is only
  in its own tab, and comes back beside the others when there is room.
- **A person's hand counts.** What someone has moved, resized or closed stays so. New members then only come into places that are
  free, and otherwise into the list. "Arrange the team again" in the menu of the tab restores the order.
- **Two teams** in one space each have their own tabs and leader.

This is an exception to the design of the tabs, in which an agent that others started opens no tab. It counts only
for members of a team, because the person has agreed to these.

## In the server

- `hub/teams.blood` has the teams: setup, agreed members and which thread each is, the open proposal, questions that are with
  the leader, and the record. In memory, like plans. It ends when its leader is removed, which is refused while a member runs.
- `proto/teams.blood` has the types, the check of a proposal and the reading of a preset, which the command line, the
  server and the window need alike.
- New methods: `team.new`, `team.propose`, `team.decide`, `team.start`, `team.wait`, `team.answer`, `team.change`, `team.show`, `team.end`, `team.offer` for an import from a thread, and
  `agents.team` as news to windows. An older window ignores it, and a newer one with an older server does not offer orchestration.
- `vein team new` starts a leader and `vein team decide` agrees to a team or not. The window uses them, and so can a person in a terminal of
  their own. Inside a thread both are refused, like `team.change` and `team.end`, so that a leader does not agree to its own team by mistake. This is no
  protection either.
- The command line makes the worktrees, as for `vein run --worktree`.

Commands, in all: `vein team new`, `decide`, `brief`, `propose`, `start`, `wait`, `allow`, `decline`, `answer`, `ask-person`, `report`,
`stop`, `show [--json]`, `presets`, `import`, `export`. The Vein skill gets two lines on them, because the brief says the rest.

## What it needs first

- Tabs in the top row (`2026-12-30-tabs-on-top-design.md`), for everything in the window.
- Agent states (`2026-12-30-agent-states-design.md`), so that "failed" and "asks you something" of a member reach the leader.

It takes the place of change 3, "the lead in the middle", and uses the arrangement "one large, the rest in a column" of change
84. Agent presets, change 110, are for single agents. If they come first, a kind of work can name one.

## Steps

Each is a pull request, and after each Vein is whole:

1. **The team in the server and the commands,** with `PATH`, the brief, limits and `wait`. In the window only what it cannot do without: a box
   to start a leader with one of the three presets, and a plain box to agree to the team. As built:

   - The commands are `vein team presets`, `new`, `decide`, `brief`, `propose`, `start`, `wait`, `report`, `stop`, `end` and `show`. The others come
     with their steps.
   - "Orchestration" opens a box with the three presets and what each is for, the folder of the space and "Start the leader". What `vein team
     new` says on stderr stays in it.
   - An open proposal makes its leader need the person, in the list, the tabs, the tree and the alerts. "See the team", above the leader and in
     the list of questions, opens the box with the team.
   - Nothing changes the leader, the kinds or the four switches of a preset yet, so the switch for editing and committing is always on, and that
     for allowing does nothing.
   - A person ends a team with `vein team end ID`; the button "End the team" in the window comes later. Removing the leader's thread makes
     Vein forget the team, and is refused while a member's program runs, because the limits would go with it. There is no "Start the leader again" yet.
   - `vein answer` and `vein keys` are not refused yet to agents of a team.
   - Since the agent states are there, `wait` tells of a member that ended its turn with a question, or that failed, and one which is busy in the
     background does not "rest" until it has done no work for 3 minutes, because what runs there can be a server. Its question is dropped
     if it works again or ends before the leader has read it. The switch for answering only decides whether the leader is told to answer such a question. It is never only
     with the leader: until step 4, with its two minutes, the person sees it as "asks you something" all the while.
2. **Setup and presets** in the window, with saving, import and export.
3. **The proposal** beside the leader.
4. **Questions to the leader,** the net and the record.
5. **Tabs and panes** that arrange themselves, and the leader at the left.

## Checked

A reader who did not know the conversation went through this document and the code on 2026-12-30. What they found is settled above as the
author's call, except the switch for editing and committing, which the owner decided.

## Tests

- Limits: one too many, not agreed, a level too deep, `vein run` from a member, two starts at the same moment.
- A suggestion: taken, left alone, for an agent that is not there, for a name that is not in the team, and with a team that starts without being shown.
- A proposal: circles, names twice, a kind that is not there, changed while the person looks at it, agreed twice, a leader that ends meanwhile.
- Questions: each way to the person, after two minutes, changed between reading and answering, answered by both at once, cut off, and each
  entry of the net, also in capitals, with a path, in quotes and behind `&&` and `;`.
- Presets: each field missing, wrong or too long; a newer version; signs that cannot be seen; a file that wants rights; one changed on disk after it was agreed to.
- Panes: any order of starting, ending, moving, closing and resizing, tried many times at random. Nobody is in two places, and a
  pane that a person has moved does not move.
- A real team in the real window: one leader and three members of three agents, on a small repository, from setup to end.

## Where the mockup differs

- It does not show a suggestion of the leader for another model, and has no kind "Reviewing".
- It shows all of the setup at once. "Who does what", levels, checking and the switches are folded away here.
- It has no import, no notes, no team to begin with, and kinds cannot be added.
- It offers the leader in a tab of its own as a choice. Here that is only for a small window.
- Its leader and its reviewer work in the main folder. Here the leader has a worktree, in which the reviewer reads.
- It has no switch for editing and committing.

## Left to the builder

The names in the code, the wording of the briefs within what is said above, the look within Vein's design, the exact widths, and
how the list of presets stands in the settings.
