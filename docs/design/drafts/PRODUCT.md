# Product

<!-- impeccable:product-schema 1 -->

What these drafts take as true. It was read from the README and the specs, and the owner answered two
questions; lines marked (assumed) are guesses that the owner may correct.

## Platform

web

(The mockups are web pages. Vein itself is a native Windows 11 window drawn with Blood's `ui` library.)

## Users

One developer at a Windows PC who runs several coding agents at once for hours, mostly Claude Code in
terminals. Usually one to three run at the same time (the owner's answer). The window is open beside an editor and a browser. The job: know which agent needs a
person, go there, answer, look at what was changed, go on.

## Product Purpose

Vein runs coding agents in a background server, so that they go on when the window closes. It shows
which ones work, which wait for a person and which are done, gives each its own git worktree, and lets
a person review, commit and publish what they did.

## Positioning

A thread belongs to the server, not to the window. Terminals and chats, from any vendor's command
line, stand in one list with one set of states, and agents can start other agents.

## Known Complaints

The owner's answer to what bothers most in today's window: all four of "it looks unfinished", "too much
clutter", "seeing who needs me" and "telling panes apart".

## Capabilities and Constraints

- States: Working, Needs you, Idle, Ended.
- Panes in rows and columns, never narrower than 320 points or lower than 160 with their header.
- An approval shows the whole request. Vein only ever allows once and never answers for a person.
- The window is drawn with Blood's `ui`: boxes, text in Segoe UI Variable and Cascadia Mono, about 170
  named Segoe Fluent icons, strokes and curves on a canvas, springs. No web view.
- A terminal shows what its program draws. Vein can choose the 16 colours, not the layout.

## Brand Commitments

- The name is Vein. There is no logo.
- Plain words. No names, logos or copied looks of other tools.

## Product Principles

1. Whoever waits for a person comes first.
2. The terminal is the work; everything around it is quiet.
3. A state is never shown as known when it is not.
4. Nothing is allowed, stopped or deleted by accident.

## Accessibility & Inclusion

Never colour alone for a state; every control has a name for screen readers; the keyboard reaches
everything (assumed to stay as today).
