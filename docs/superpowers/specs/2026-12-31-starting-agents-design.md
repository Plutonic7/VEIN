# Starting agents: design

Status: written on 2026-12-31. Not built yet.

What marks a decision: **(owner)** was chosen by the owner of Vein on 2026-12-30, from a list of proposed changes. Everything else is a proposal
of the author. The numbers are those of that list.

## Why

Starting five agents means five times: start, wait, open, type. The same three roles are set up by hand each time. In a new worktree the program often does not start, because
files such as `.env` are not there. And two agents in one folder mix their changes, which nobody notices before the review.

## Goals

1. The form takes the first task, and the agent gets it once it is ready (109). (owner)
2. A kind of agent can be saved under a name and started again, in the window and with `vein run --as` (110). (owner)
3. A new worktree gets the ignored files that the project names (113). (owner)
4. The form and the review say who else was started in the same checkout (155). (owner)
5. First: `vein send`, `vein ask` and the first task never answer a menu of an agent whose questions Vein does not recognise surely.

## Not goals

- Presets on the internet, or ones that come from a project's folder: a repository must not decide what runs.
- Storing keys or passwords.
- Keeping two agents out of one folder. Vein says it, and the person decides.
- The presets of teams. They stay as they are; an agent preset can later be used in them.

## What must not happen

- The first task, or the Enter after it, answers a question about trust or permission.
- A task is lost, sent twice, or goes to another agent.
- A secret ends up in a commit, in a log, in `window.json`, on a command line that other programs can read, or stays behind when its worktree goes.
- A file is copied from outside the project, or written outside the new worktree.
- A preset starts something else than what the person was shown.

## Menus that Vein does not know (first)

In a terminal Vein recognises the questions of Claude Code and Codex. For other agents (OpenCode, Grok Build, Cursor, Antigravity, aider, Copilot) the server looks more strictly before it types a text: if
the last 15 lines look like a choice, it refuses as it does for a known question. A choice is: two or more lines that begin with a number, a letter in brackets or a pointer sign such as `❯`, `>`, `›`, `●`, `○`; or one of
`y/n`, `yes/no`, `allow`, `approve`, `permission`, `trust`, `press enter`, `enter to`, `esc to` near the cursor's line.

- The refusal says: "t4 may be asking something. Look with vein read t4; vein send --force t4 sends it all the same." Only a person or an agent that has looked should use it. `vein ask` has the same.
- It looks before the text and again before Enter, as today. If a choice has come up in between, Enter is not sent, and the sender hears that the text stands in the agent's field. This holds for all agents.
- It is a guess on the safe side. It changes no sign and no state: a list in an answer is not "needs you".

## The first task (109)

A large field in the form: "What is it to do? (optional)". Ctrl+Enter starts, Enter makes a new line.

- "Start" closes the form. "Start and prepare another" (Ctrl+Shift+Enter) leaves it open with an empty task and name, everything else as it was.
- The server keeps the task with the thread and gives it once the agent is ready: for a chat at once, for a terminal when it has been idle for 1 second and nothing looks like a question, in both cases as `vein send` would.
- Until then the agent's row says "waits with its task", and its head, card and tip show the start of it with "Send now", "Edit" and "Drop". A question about trust in the folder comes first and needs the person, as today.
- If it is not ready after 2 minutes, or ends, the task stays there: "Its first task was not sent." Nothing is sent later by surprise: once a person has typed into that agent, the task waits for "Send now".
- A program that is no agent has no field for a task.
- `vein run --task TEXT` and `--task-file FILE` do the same. The task is also what the tree and the finding field show as the agent's work.
- The server holds it in memory. It does not outlive the server.

## Presets for agents (110)

A name, a program with its arguments, terminal or chat, worktree or not, and variables. In the form they stand above the programs, in the finding field as "Start Reviewer", and as `vein run --as reviewer [TASK]`.

- "Save as preset" in the form keeps what it shows, without folder, name of the agent and task. The settings have a page to change, rename and delete them, and to put them in order.
- They are in `presets.json` in Vein's data folder. Nothing in a project's folder is read for it.
- **Variables.** `NAME=value`, or `NAME=%OTHER%`, which takes the value of a Windows variable at the start. The page says: "Do not put keys here. Save them as a Windows variable and write its name." A name
  with KEY, TOKEN, SECRET or PASSWORD and a fixed value gets a warning before it is saved.
- Variables go to the new process only, by the server, never on a command line. `vein ls`, events and logs never have their values. Names that Vein uses itself (`VEIN_…`) are refused.
- The form shows the whole command and the names of the variables of the chosen preset before the start.
- An agent that runs `vein run --as` gets the same preset, with the same limits as its other starts. A team's rules for its members stay above it.

## Files that git ignores (113)

When Vein makes a worktree, it copies the ignored files that `.worktreeinclude` at the top of the project names, with the patterns of `.gitignore`.

- Only files that git ignores and that are inside the project are copied, never links, never what leads out of the folder, no folders like `node_modules` as a whole unless they are named, at most 200 files and 50 MB in all. What was left out is said in
  a line.
- Without that file, and if there are `.env` files that git ignores, the form says once for each project: "New worktrees will not have .env, .env.local. Copy them?" with "Copy them from now on" and "No". The first writes `.worktreeinclude` with these
  names; the person commits it or not.
- The copies are ignored in the worktree too, as the same rules of git hold there. Vein checks that after copying, and removes a copy that git would show as new.
- They go with the worktree. "Delete unsaved work?" does not count a copy that is unchanged; one that was changed is named there.
- `vein run --worktree` does the same, and says how many files it copied, by name.

## Who else is here (155)

- The form says above the checkbox "In its own git worktree": "fix login and tests were also started here.", if an agent that has not ended was started in the same checkout without one. The comparison is by the real path of the checkout's top.
- It does not stop anything: "Start" stays as it is.
- The review of such an agent says at its head: "2 agents were started in this folder. These changes can be from any of them."
  That counts agents that have ended and are still listed too, because their changes are in the folder as well.
- It says "started here", because Vein cannot know who changed a file. Programs that are no agents do not count.

## Steps

One pull request: menus first, then files and who else is here, then presets, then the first task.

## Tests

- Menus: screens of each such agent, made by hand from what is known, a list in an answer, a prompt with `>` alone, a menu between text and Enter, `--force`.
- First task: trust question first, an agent that is slow, that ends, that is stopped, a person who types first, two starts in a row, the server is stopped, several lines, a leading `/`.
- Presets: a name twice, a program that is gone, a variable that is missing, a broken file, values that never appear in `ls`, events, errors or `window.json`.
- Files: patterns, links, paths that lead out, a file that is open elsewhere, too many, a name with a line break, a tracked file that is named, removal with and without changes.
- Who else: other spelling of a path, a worktree, a subfolder, ended agents.
- The real window for each step, with pictures.

## Left to the builder

Names in the code, exact widths, and the wording of rare lines.
