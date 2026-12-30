# One setup for all agents: design

## Why

Quinn uses Claude Code, Codex and Antigravity side by side. A skill, plugin, MCP server, hook or subagent that is set up in one is missing in the others until it is set up again by hand. Skillshare does this job, but it has been unreliable for Quinn, so Vein gets a sync of its own, written in Blood, that needs nothing from Skillshare.

## Goals

1. Something that is set up in one agent can be had in all of them with one yes, and later changes follow, whichever agent they were made in.
2. Before anything is written, Vein shows all that it would do. Afterwards it can be undone.
3. Where an agent cannot take something, or only part of it, Vein says so. It never looks as if it had worked.

## Not goals

- What belongs to one project (`.claude/`, `.codex/` or `.agents/` in a repository). Only the person's own setup is synced.
- Several computers.
- Logins, permissions, models, and instruction files such as `CLAUDE.md`.
- Cursor, OpenCode and Grok Build for now. They are not installed here, so nothing could be checked. Each needs only an adapter later.

## What must not happen

- Something the person made is lost or overwritten without a question.
- A setting that Vein does not manage changes, or a file is left half written.
- A guard, such as a hook that blocks a command, seems to work in an agent where it does not.
- A key or token is shown on screen, in a log or in a command line.
- An agent's own check is passed over, such as Codex's review of new hooks.

## Approaches

| Approach | For and against |
|---|---|
| One master folder that copies outwards | Simple. But what is installed in an agent directly is not shared, and edits made there are lost or in the way. |
| **Pick up from any agent (Quinn's choice)** | Everything can be installed and edited where one happens to be. Vein has to remember the last state to know which side changed, and has to ask about removals and conflicts. |
| One "Vein" plugin in each agent | Easy to switch off. But names of skills can change, and a plugin cannot hold other plugins. |

## How it decides

An **item** is one skill, MCP server, plugin, subagent or hook. Items of one kind with the same name are the same item. For each, Vein remembers a checksum of what every agent had after the last sync, never the content. It compares that with what is there now:

| What Vein finds | What it does |
|---|---|
| New in one agent | Asks: share, or keep it only here. The answer is remembered. |
| The same in several agents, not known yet | Remembers it. Nothing is written. |
| Changed in one agent | Offers to pass the change on. |
| Changed in several, differently | Conflict: shows the differences and asks which one counts. |
| Gone in one agent | Asks: remove it everywhere, keep it only elsewhere, or put it back. |
| An agent cannot take it, or only in part | Says what is missing and why. |

What only one agent knows, such as a timeout, stays as it is in that agent and does not count as a change.

## What the person sees

```
> vein sync
  new       impeccable (plugin)    Claude -> Codex, Antigravity
  changed   learn-taste (skill)    edited in Codex -> Claude
  conflict  blender (MCP)          differs in Claude and Codex
  partly    superpowers (plugin)   Antigravity: skills, but not its startup hook
```

- `vein sync` shows the plan, asks about each new item, conflict and removal, then once more before it writes.
- `vein sync --show [--json]` only shows it.
- `vein sync --yes` passes on changes to items that are shared already. It leaves everything that needs a question, and says what it left.
- `vein sync --undo` takes back the last sync. What was changed after that sync is left alone and named.
- Without a person at the terminal, `vein sync` acts like `--show`.
- The window gets a "Sync" button with the number of open items. It looks when the window opens and when a thread ends. It never writes by itself.

## Each kind

### Skills

- Real copies, no links, because links to folders have been reported to go missing on Windows. Two places are enough: `~/.agents/skills`, which Codex reads, and `~/.claude/skills`. Antigravity reads `~/.agents/skills` if its `skills.json` names it; Vein adds that entry if it is missing.
- A skill that is a link today, as Skillshare makes them, is offered as "make this a real copy". Only the link is replaced, never what it points to. Other links to the same skill in Antigravity's folders are listed in the plan and removed with it, so that the skill does not appear twice.
- Skills that come with an agent, a plugin or an account (such as Claude's `synced` folder) are left out.
- A new version is copied beside the old one and then takes its place. If a program holds a file open, the old one stays and Vein says so.

### MCP servers

- Command, arguments, folder, address, variables and headers are synced. References to environment variables are rewritten to the way each agent writes them. If an agent has none, or does not know the kind of connection, the server is not shared with it.
- Claude Code: through `claude mcp add-json --scope user <name> -`, with the text on stdin, because Claude Code writes `~/.claude.json` all the time. If adding fails, the old entry is put back. Claude Code refuses this inside one of its own sessions, so that no agent adds a server unseen. Vein keeps to that: the plan says that these items need `vein sync` in a terminal of its own. Codex: only that table in `config.toml`. Antigravity: only that entry in `mcp_config.json`. Everything else in these files stays byte for byte.
- If a server has a key or token written into it, the plan names the variable, never the value, and says that it will be copied.
- Claude Code has no setting for the folder a server starts in, and takes only letters, digits, `-` and `_` in names. A server that needs more is not shared with it.
- Vein never starts a server to look at it.

### Plugins

- Each agent installs them with its own command: `claude plugin`, `codex plugin`, `agy plugin`. Vein adds the marketplace first if the agent does not know it. It never confirms a command that a marketplace wants to run.
- Codex takes Claude's plugins as they are. Antigravity converts them; what did not come along is read from `agy plugin validate --json` and shown.
- Plugins keep updating the way each agent does it. Different versions are shown. A plugin that one agent has twice, from two marketplaces, is shown too, and nothing is removed without a question.

### Subagents

- Name, description and instructions are synced: Markdown for Claude Code, TOML for Codex, and for Antigravity Markdown in a plugin folder named `vein`, the only place its guide names.
- Limits on tools cannot be carried over exactly. If a subagent would be allowed more in another agent than in its own, Vein says so and asks about that one by itself.

### Hooks

The same hook cannot simply be copied. The agents run it in different shells and give it different input: for an edited file, Claude Code sends a path and Codex a patch.

- In the other agents, the hook calls `vein hook-run <name> <checksum>`. That gives the original command the input that it knows, in the shell that it was written for, and turns its answer into what the agent expects.
- The checksum changes whenever the hook does, so that Codex asks for its review again. Vein refuses to run a hook whose checksum does not fit.
- Only events and tools with a true equivalent are shared: running a command in all three, starting a session and stopping where the answer means the same. Everything else is shown as "only here", with the reason.
- If `vein.exe` is gone, a shared guard does not guard any more. The plan says so when a hook that can block is shared.
- Vein's own hooks and those of plugins are left out.

## Keeping it reliable

- Every write goes to a new file that then takes the place of the old one. Just before, Vein checks that the item is still as the plan showed it. If not, it is skipped and named.
- Before the first write, the old version of every item and a list of the steps are saved in Vein's folder. If Vein is stopped halfway, the next `vein sync` says so and offers to finish or undo. The last 20 syncs are kept.
- Undo puts back items and not whole files, because agents write to the same files in between.
- After writing, Vein reads everything again. Only what is really there counts as synced.
- A file that Vein cannot read as valid is not touched. One item that fails does not stop the others, and the exit code says that something failed.
- Only one sync runs at a time.

## A rule that changes

The README says that Vein changes none of Claude Code's settings. From now on it changes them in one case: when the person says yes to an item in `vein sync`. Starting threads still changes nothing.

## Parts

- A new package `sync`. Deciding what to do is one function without files or programs: what was remembered and what is there go in, the plan comes out. Each agent has an adapter that reads items and writes one item.
- `vein` gets the command, and `app` the button and a panel with the same plan.

## Order

Each is a pull request that is useful alone:

1. The plan, the record, undo, skills and MCP servers, on the command line.
2. Plugins.
3. Subagents and hooks.
4. The window, once the new look is merged, because both change the same drawing code.

## Testing

- Every row of the decision table, for two and three agents, without files.
- Reading and writing in made-up home folders, with stand-ins for the agents' commands. No test touches the real ones.
- A stop after every single step of a sync, then finish and undo.
- Files with unusual but valid content: comments, other line ends, unknown fields, long paths, names with spaces.
- Before the first real sync, `--show` on the real setup, which Quinn looks at.

## To confirm first

Tried on 2026-12-29:

- Antigravity lists skills from folders that its `skills.json` names, and a skill that is in several places only once.
- `claude mcp add-json` refuses a name that exists, keeps `timeout`, and silently drops `cwd` and fields it does not know.
- Blood sees a linked folder as a link, and removing the link leaves the folder that it points to alone.

Still to try, before the subagents and hooks:

- What each agent does with a hook that ends with an error, and in which shell it runs it on Windows.
- Antigravity finds subagents in a plugin folder that was not installed by command.

## Left to the builder

Names inside the package, the format of the record, how differences are shown in a conflict, and the wording.

## Changes after the review of the first part

- Sides that differ always give a question or have an answer. If none of them changed, or one was away while
  the others changed, it is a conflict. A change is only passed on to those that have the item; one that
  never had it is asked about by itself.
- "Only here" and "leave it so" count for the agents that were asked about, end when the item is gone, and
  can be asked about again with `vein sync --again`.
- Each change is written down before it begins, so one that was stopped in its middle can be finished or
  undone. An undo that was stopped, or that a file in use held up, is settled before the next sync.
- A skill with a `.git` folder is a source only. Vein neither replaces nor removes it.
- The entry in Antigravity's `skills.json` is a change of its own that needs a yes. Antigravity's own links
  only go once it is there, and the plan names them.
- The plan names settings that are not carried over, such as `enabled = false`.
- What could not be put back as it was is not removed.
