# A window for one agent: design

Status: written on 2027-01-02. Pick 87, as a simple first version. **(owner)** marks what the owner of Vein chose.

## Goals

1. "Open in its own window", in the menu of an agent and of its pane and in the command list, opens a second window with just that agent: its name and state at the top, below it the terminal or the conversation. (owner)
2. An agent is shown in one window at a time. In the main one its pane says so then, with "Bring it back".
3. However the second window ends, the agent is in the main window again by itself.

## What must not happen

- An agent is stopped or started by any of this. The second window lets through only the requests that showing, typing and answering need; to stop, run, remove or rename is not among them, whatever asks for it.
- Two windows fight over the size of a terminal.
- The second window writes over the spaces, tabs, settings, notes or ticks of the main one.
- A text that was written in the second window is lost by closing it.
- One thing is told twice.

## How it works

**Starting.** The main window starts `vein-app.exe --only t3`, with its own variables and so the same `VEIN_HOME`. Nothing turns away a second start: two windows could be open before. The second one only connects. It never starts a server.

**Who has the agent.** The server knows, because only that survives the end of either window. The second window sends `window.own` with the agent and its process id, and the server tells that to all in `ThreadInfo.window`. It holds as long as that connection: a window that closes, crashes or is ended by force gives the agent back with it. While it holds, only that connection sets the size of the terminal, also against a main window of an older version. A second claim is refused. The main window leaves the agent when it hears of it and takes it again when that is over. "Bring it back" is `window.give_back`: the agent is free at once, also if the second window hangs, and that one closes when it hears it.

**Older servers.** `hello` says `windows: true`. Without it the entry is not there.

**Files.** The second window reads the settings and writes none of these: `window.json`, settings, presets, notes, ticks. Ctrl with plus or minus counts for that window until it closes. Its size is not kept. The only file that it writes is `drafts.json`, which all windows share under a lock: on closing, as the main one does, the message, answer or change that was not sent goes there. The main window looks there when the agent comes back, and for ten seconds after that, and puts the text into its field. If the file cannot be written, the second window stays open and says so. A picture that is pasted is kept as in the main window, because the agent reads it.

**Alerts** come from the main window only. Not about an agent whose own window is the one in front.

**Ends.** The main window closes: the second stays, and a new main window learns from the server who is out. The server stops: the second says so, has kept its text, and can only be closed. The agent ends: its last screen stays. It is removed: the second window closes.

## Left out

Several agents or tabs in a second window, its place for the next time, review, tree and sync in it, alerts while there is no main window, taking along what was begun in the main window (that waits there), and text in a window that is ended by force.
