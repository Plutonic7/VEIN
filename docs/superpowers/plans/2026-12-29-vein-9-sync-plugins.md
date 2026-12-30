# vein sync: plugins — plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans, task by task.

**Goal:** `vein sync` offers a plugin that one agent has to the others, and takes it back with `--undo`.

**Architecture:** Plugins become a third `Kind`. What is installed is read from the agents' files, like everything else; it is changed only with each agent's own command. Decisions, record, stopping and undoing stay as they are.

**Spec:** `docs/superpowers/specs/2026-12-29-sync-design.md`, section Plugins.

## What was tried first (in throwaway homes)

- `claude plugin marketplace add SOURCE --json`, `claude plugin install NAME@MARKET --json`, `codex plugin marketplace add SOURCE --json` and `codex plugin add NAME@MARKET --json` work without a person, also when it is there already. Without `-y`, Claude Code refuses a command that a marketplace wants to run.
- Antigravity knows neither marketplace. From a web address it takes the whole repository. From the folder of an installed plugin it converts it well. That copy is never updated by itself. Installing again keeps a plugin switched off, and an old copy can be put back.
- Only the installed copy shows what Antigravity does not use, with `agy plugin validate DIR --json`.

## Constraints

- Only plugins that a person installed for all projects. What comes with an agent or an account is left out: `@synced`, `@builtin`, and Codex's `openai-` marketplaces.
- The name counts, not the marketplace. Different versions in Claude Code and Codex are no conflict, because each updates its own. Antigravity's copy is behind if the version that it was made from is lower than all others, or another one if they are not numbers.
- Antigravity replaces and removes whole folders. So Vein knows its copy by a checksum of the files. One that was changed or is not from Vein is only replaced after a question, and never taken back. A git history, a link, or anything that Vein does not take for a plugin there stays.
- A marketplace is only added from `https://` or `git@`, without a branch or part of its own. If the other agent knows one of that name from elsewhere, nothing is installed.
- Names have only letters, digits, `-`, `_` and `.`, and start with a letter or digit, so that none can be an option.
- `-y` and `--accept-command` are never used. `--keep-data` is, when removing from Claude Code.
- A plugin that is switched off is not offered from there. One that would lose that by an undo is not removed.
- The plan says what a plugin brings, hooks above all, because they run by themselves.
- Tests use stand-ins and made-up homes only.

## Tasks

1. **Reading** (`sync/plugin.blood`): `plugins(h, side) -> Vec<Plugin>`, versions compared by number, `same_place(a, b)` for marketplaces. Tests: all three forms, what is left out, twice in one agent, a file that is not valid.
2. **Deciding**: `Kind.Plugin`, `Step.brings`, a source that can pass it on comes first, and in a conflict Antigravity's copy cannot be the source. Tests in `decide_tests` and `plugin_tests`.
3. **Changing and undoing** (`sync/install.blood`, `apply.blood`): install, remove, put back, what is not used. The folder for Antigravity is copied into the run first. Tests with stand-ins: new, behind, gone, refused, stopped, undone.
4. **Command line, README, smoke script, version 0.8.0.**

## Review focus

A plugin of the same name from elsewhere; a marketplace that asks to run a command; no network halfway; Codex having it twice; a plugin without a version.
