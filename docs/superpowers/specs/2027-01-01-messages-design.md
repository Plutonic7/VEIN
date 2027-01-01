# What you write to agents: design

Status: written on 2027-01-01. Not built yet.

**(owner)** marks what the owner of Vein chose on 2026-12-30 from a list of proposed changes, with the number of that list. Everything else is a proposal of the author.

## Why

What you write to agents is the most valuable thing in Vein's window, and it is treated worst. A lost connection deletes half a message. A message that waits for a working chat cannot be changed, and "Stop" throws it away. To pass one agent's finding to another you copy, switch, paste, and explain by hand where it is
from. And a picture of a fault cannot be given to an agent at all.

## Goals

1. What you have written stays through a lost connection, and comes back to the same agent or can be copied (107). (owner)
2. Messages that wait for a working chat can be seen whole, changed, moved, removed, or sent next; "Stop" keeps them, paused (128). (owner)
3. Marked text of one agent gets into the message field of another, with a line that says where it is from (130). (owner)
4. A file dropped on a pane, or a picture on the clipboard, gets to the agent (78). (owner)

## Not goals

- Sending anything by itself after a lost connection, or without a press.
- Messages that wait in front of an agent in a terminal: its own program has a queue, or none.
- Editing pictures. Pictures to an agent on another computer.

## What must not happen

- A text goes to another agent than the one it was written for, because a new server uses the same thread number.
- A message goes out twice, or goes out while it is being changed, or vanishes without a word.
- A dropped file or a picture sends something, or its path runs as a command.
- Text of one agent reaches another looking like the person's own words, or with control characters.
- A picture from the clipboard is written anywhere before the person pastes it, or stays for good.

## Drafts through a lost connection (107)

Each server says a random name of its own in `hello` (`server`). A draft belongs to a server's name and a thread.

- When the connection goes, every text that is not sent is kept: the message field of each chat, the answer field of a question, the card, and what was typed ahead. The line about the connection says "2 drafts are kept".
- The same server is back, and the thread is there: each text is back where it was, with the cursor, and nothing is sent.
- Another server, or the thread is gone: the texts stand in a box "Kept drafts" with the name of the agent, its folder and the time; each can be copied, put into the field of an agent that you choose, or deleted. It opens by itself once, and then from the menu and Find.
- A message whose arrival is unknown is kept too, marked "may have arrived", and is never put into a field by itself.
- Written to Vein's data folder when the connection goes and when the window closes with a text that is not sent, so that a crash or a restart of the computer loses little: at most 50 drafts and 1 MB, for 14 days. Not for answers to a question that asks for something secret, where the program says so.

## Messages that wait (128)

Only in a chat, where the server owns the list. Above the field: "2 wait", a press opens the list, each with its first lines.

- **Change** opens it in the field's place. The server holds it, and all behind it, until it is saved or left; if the window goes meanwhile, it stays as it was and the hold ends.
- **Up, down, remove, send next.** "Send next" puts it first; it never interrupts.
- **"Stop" keeps them, paused**: "Paused. 2 wait" with "Go on". A new message that is sent while paused goes at the end and lets all go on only if the person presses "Go on" or sends with the list open and sees it; the button says which. An error that ends the turn pauses too.
- Every change names the id of the message and its version, so that two windows, or a message that has just gone out, cannot be confused: "This one has gone out already".
- When the agent's program ends, they stay, paused, for the next start of the conversation, and can be copied. With the thread they go, and the question before removing says how many.
- `vein ask` and messages of other agents wait in the same list, with their sender; a person may remove them, and the sender is told.

## To another agent (130)

- Marked text in any pane: "Send to…" in its menu, in Find, and by a key. A list of agents, those in the same space first, with Find's field. The text then stands in the message field of a chat, or in the card for an agent in a terminal, where it can be changed. Nothing goes without the person's press.
- Above it a line: "From fix login (t3), C:\shop, branch login:", and the text as a quote, with a fence that is longer than any in it, control characters left out. Its size is shown from 2000 characters on.
- In a chat's field, `@` opens the same list; the choice puts the last answer of that agent in, as a quote with its line. `@` followed by a letter that fits no agent stays what it is.
- An agent in a terminal has no "last answer" for certain, so `@` offers only those whose answer Vein knows (chats, and agents with hooks); for the others the marked text is the way.

## Files and pictures (78)

- **Dropped files:** the paths are written at the cursor of the pane or field under the pointer, each in quotes that fit its program (PowerShell, cmd, a POSIX shell, agents), with a space behind, never with Enter. Names with line breaks or control characters are refused. Several files at once, at most 50. Nothing is copied.
- **A picture on the clipboard:** Ctrl+V, or Ctrl+Shift+V, in a pane of an agent or a field, when there is a picture and no text. It is saved as PNG in Vein's data folder under the thread, and its path is written like that of a dropped file. In a chat it stands as an attachment above the field and goes along with the message, where the
  protocol of the agent takes pictures; else its path does. In plain programs Ctrl+V stays theirs.
- At most 20 MB for each and 200 MB for each thread. They go with the thread, and after 30 days.
- A picture is first read after the press.

## Steps

One pull request, in this order, each useful alone: messages that wait, drafts, to another agent, files and pictures. If Windows does not hand dropped files to the window without changing Blood's own code, dropping is left out and said so; pictures do not depend on it.

## Tests

- Waiting: each action against a turn that ends at the same moment; two windows; a window that goes while it changes one; stop, error, end and restart of the program; switching the agent of a conversation; `vein ask` in the list. At random: every message goes out at most once, in the order shown, or is still there.
- Drafts: same server, another server with the same thread number, a thread removed meanwhile, several losses in a row, a crash while writing, a broken or newer file, limits.
- To another agent: fences, control characters, a huge selection, the agent ends or asks between choice and press, `@` in e-mail addresses and code.
- Files: quotes for each shell with spaces, quotes, `$`, `` ` ``, `%`, `&`, `'`; a picture with text beside it; limits; clearing up; no clipboard is touched by tests: a stand-in gives its content.
- The real window for each, with pictures.

## Left to the builder

Names in the code, exact wording, and where the box for kept drafts stands.
