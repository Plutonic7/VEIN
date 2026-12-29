# Vein Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `vein-app.exe`, a desktop window that lists every thread with its status, shows live terminals you can type in, and alerts you when an agent needs you.

**Architecture:** The server gains push messages: thread changes, terminal output and full-screen redraws. The window is an ordinary client that holds no thread state: one loop polls the server socket and the window, a pure `App` turns events into state and effects, and the loop carries out the effects. Sidebar and dialog events go to Blood's UI controls; all others go to Blood's terminal widget.

**Tech Stack:** Blood 0.0.26 with its packages `ui`, `ui.terminal`, `ui.desktop`, `vt`, `pty` and `jsonrpc`.

**Spec:** `docs/superpowers/specs/2026-12-29-vein-design.md`

## Global Constraints

- Blood is pinned: `toolchain: "0.0.26"`. Blood's own packages use `source: .Blood`.
- Target: Windows 11 x86-64 only.
- The server listens on `127.0.0.1` only. Neither program contacts any other host.
- The window never auto-answers an approval, and closing it never stops an agent.
- The server's emulator answers terminal queries. The window drops every action that `PaneState.feed` produces, or programs get two answers.
- The product must not use the T3 Code or herdr names or logos.
- `VEIN_HOME` works for the window as it does for `vein`. Tests always use a temporary directory.
- Every protocol line stays under `MAX_LINE` (1,048,576 bytes). Terminal bytes travel as standard base64.
- Every task ends with `blood check`, `blood lint` and `blood test` clean, apart from `unwired_export` until Task 6.

## Review Focus

1. **The window stops reading for a while**: Windows blocks its loop while a folder picker is open or the title bar is dragged, and an agent keeps printing. The connection must survive and the screen must be right afterwards. (Task 3)
2. **A window opens onto a full-screen program.** Mouse, paste and arrow-key modes must work, and when the program ends the shell's earlier text must come back. (Task 3)
3. **An older server is still running after an update**, because servers outlive windows. The window must say so instead of showing an empty list. (Task 6)
4. **A mouse drag starts in a terminal and ends over the sidebar.** It must finish as a selection, and must not click a thread. (Task 5)
5. **A very large paste.** Other threads and the window must stay responsive. (Task 3)

## What the spike showed (2026-12-29)

A throwaway window on a real server, on this PC:

| Question | Result |
|---|---|
| Key press to echoed output | about 10 ms, polling the window for 5 ms at a time |
| Idle cost | about 1% of one core, 165 MB |
| 60,000 lines printed while watching | window kept its normal pace; a typical frame takes about 0.6 ms |
| Claude Code 2.1.358 in the pane | drew correctly and took typing |
| `vt.format_terminal_vt` as a snapshot | restores text, but **not** mouse modes or the main screen behind a full-screen program |
| Blood's `ui.desktop.notify` on Windows | not supported; `Shell_NotifyIconW` and `FlashWindowEx` work when called directly |
| Typing in a dialog field, Escape to close | works |

## Blood notes for the implementer

Plan 1's notes still apply. New ones:

- `grants` are only allowed in the root `workspace.blood`, and `via` starts at the package that has the dependency: `["ui.terminal", "http"]`. After changing dependencies run `blood pkg lock` (about 25 s).
- Do not use `ui.app.Runner`: it hides raw key events. Use `ui.Window.open`, `ui.Scene.open<Msg>`, `sh.poll`, `sh.event_input`, `scene.input_with`, `scene.step_host_with` and `sh.present`. `apps/bterm/main.blood` in Blood's source (`dm_run_single`) is the reference.
- `HostEvent` coordinates `a` and `b` are sixteenths of a point. Subtract the pane's corner before calling `ui.terminal.translate_host_event`.
- `ui.kit.dialog` must be a child of a `v.stack` that fills the window, or it is drawn in the corner.
- `on` for `input_with` has the type `|mut A, move Msg, move ui.Cmds<Msg>| -> ui.Cmds<Msg>`.
- `std.sys.Process.run` shows no console window as long as neither output stream is `.Inherit`.

## Files

| File | Responsibility |
|---|---|
| `proto/types.blood` | new parameter and result types |
| `proto/start.blood` | `ensure_server`, `launch_script`, `find_program`, `absolute` (moved from `vein`) |
| `proto/session.blood` | non-blocking connection that also receives pushed messages |
| `hub/watch.blood` | who watches what, and the messages pushed to them |
| `hub/picture.blood` | a thread's screen as output that redraws it |
| `app/model.blood` | `App`, `Msg`, `Effect`, and how events change them; no I/O |
| `app/layout.blood` | where the sidebar and panes are, and what is under the pointer |
| `app/alerts.blood` | which status changes deserve an alert |
| `app/shortcuts.blood` | which keys belong to the window rather than the program |
| `app/draw.blood` | sidebar, headers, dialogs |
| `app/native.blood` | taskbar flash and Windows notification |
| `app/main.blood` | the loop |

---

### Task 1: A connection that receives pushed messages

**Files:**
- Create: `proto/session.blood`, `proto/start.blood`
- Modify: `proto/client.blood`, `vein/main.blood`, `vein/args.blood`; delete `vein/start.blood`
- Test: `proto/session_tests.blood`; move `vein/start_tests.blood` to `proto/start_tests.blood`

**Interfaces:**
- Produces, in `namespace proto`:
  - `fn ensure_server(home: str, exe: str) -> Client`, failing as before; `exe` is the full path of `vein.exe`, and a missing file fails with `.Failed { detail: "there is no $exe" }`
  - `fn find_program(program: str, cwd: str) -> str` (today's `found`) and `fn absolute(path: str, cwd: str) -> str`
  - `linear struct Session`; `Session.start(move c: Client) -> Session fails { ClientError }`; `Session.close(move s: Session)`
  - `Session.post<P: std.Json>(mut s: Session, method: str, params: P) -> i64 fails { ClientError }`: queues a request and returns its id
  - `Session.poll(mut s: Session) -> Vec<Event> fails { ClientError }`: sends what is queued, returns what has arrived, never blocks
  - `enum Event { Answer { id: i64, result: jsonrpc.Response }, Note(jsonrpc.Notification) }`

- [ ] **Step 1: Write the failing tests**, using `fake_server` from `client_tests.blood`:
  - `"a session returns answers and notes in the order they came"`: the server answers hello, then sends the note `thread.removed {"id":"t9"}` and the answer to request 2 in one write. Assert two events: a `Note` with method `thread.removed`, then an `Answer` whose id equals what `post` returned.
  - `"poll returns at once when nothing has arrived"`: assert an empty list in under 50 ms.
  - `"a closed connection fails instead of looking quiet"`: the server closes after hello. Assert `poll` fails with `ClientError.Broken` within 2 s.
  - `"a missing vein.exe is named"`: `ensure_server(tmp, "C:\\nowhere\\vein.exe")` fails with a `detail` containing `C:\nowhere\vein.exe`.
- [ ] **Step 2: Run** `blood test proto`. Expected: refused, `Session` is not bound.
- [ ] **Step 3: Implement.** The socket stays non-blocking. `post` appends to an outgoing buffer; `poll` flushes it with `send_from`, treating `WouldBlock` as "later". One `poll` reads at most 256 KiB so that drawing gets a turn. `vein` passes `std.sys.Process.self_path()?` as `exe`.
- [ ] **Step 4: Run** `blood test`. Expected: all pass, including the moved tests.
- [ ] **Step 5: Commit** `feat: client session that receives pushed messages`

### Task 2: Tell watchers when threads change

**Files:**
- Create: `hub/watch.blood`
- Modify: `hub/hub.blood`, `hub/handle.blood`, `hub/serve.blood`
- Test: `hub/watch_tests.blood`

**Interfaces:**
- Produces:
  - Method `thread.watch`, params `{}`, answers `Vec<ThreadInfo>`. From then on the connection gets notes `thread.changed` (a `ThreadInfo`, also for new threads) and `thread.removed` (an `IdParams`).
  - `struct Notice { conn: u64, thread: str, output: bool, line: str }` and `Hub.notices(mut h: Hub) -> Vec<Notice>`, which takes what is waiting
  - `Hub.forget` also drops the connection's watching.

- [ ] **Step 1: Write the failing tests** with `ask`, `start` and `step_until` from `hub_tests.blood`:
  - `"a watcher hears about a new thread, its exit and its removal"`: watch; run `cmd /d /c echo hi`; collect notices until one contains `"exited"`; `thread.remove`. Assert, in order, a `thread.changed` with `"id":"t1"`, a `thread.changed` with `"exited"`, and a `thread.removed` with `"t1"`, all with `conn == 7`.
  - `"nothing is sent while nothing changes"`: after the exit notice, 20 more steps give no notices.
  - `"a connection that has gone hears nothing"`: watch, `h.forget(7)`, start a thread, step for 300 ms, assert no notices.
- [ ] **Step 2: Run** `blood test hub`. Expected: FAIL.
- [ ] **Step 3: Implement.** After each status refresh compare every `ThreadInfo` with the last one sent. `serve` queues each notice on its connection after `hub.due`.
- [ ] **Step 4: Run** `blood test`. Expected: all pass.
- [ ] **Step 5: Commit** `feat: push thread changes to watchers`

### Task 3: Live screens, raw input and resizing

**Files:**
- Create: `hub/picture.blood`
- Modify: `proto/types.blood`, `hub/thread.blood`, `hub/input.blood`, `hub/watch.blood`, `hub/handle.blood`, `hub/serve.blood`
- Test: `hub/picture_tests.blood`, `hub/hub_tests.blood`, `hub/serve_tests.blood`

**Interfaces:**
- Consumes: `Notice`, `Hub.notices`.
- Produces, in `proto`: `SizeParams { id: str, rows: u16, cols: u16 }`, `BytesParams { id: str, data: str }`, `ScreenResult { id: str, rows: u16, cols: u16, data: str }`.
- Produces, as methods:
  - `thread.attach` (`SizeParams`) resizes the thread, answers a `ScreenResult`, and from then on sends the notes `thread.output` (`BytesParams`) and `thread.screen` (`ScreenResult`, which replaces everything shown)
  - `thread.detach` (`IdParams`), `thread.resize` (`SizeParams`), `thread.input` (`BytesParams`), each answering null
- Produces, in `hub`: `Thread.picture(t: Thread) -> std.bytes.Bytes`, `Thread.pass(mut t: Thread, move bytes: std.bytes.Bytes, now_ns: u64)`, `Hub.screen_line(h: Hub, id: str) -> Option<str>`, and constants `LAG_AT: u64 = 1048576`, `CAUGHT_UP: u64 = 65536`, `WRITE_STEP: u64 = 16384`

- [ ] **Step 1: Write the failing picture tests.** Each feeds one `vt.Terminal`, replays its picture into a second, and compares them.

```blood
test "a picture restores the modes a full-screen program set" {
    let a = vt.Terminal.new(5, 20)
    a.feed_str("shell\r\n\x1b[?1049h\x1b[?2004h\x1b[?1h\x1b[?1002h\x1b[?1006h\x1b[?1004h\x1b[2;3Hfull")
    let b = replay(a)
    assert b.is_alt_screen() && b.row_text(1).contains("full")
    assert b.modes().mouse_tracking == .Button && b.modes().mouse_encoding == .Sgr
    assert b.modes().bracketed_paste && b.modes().app_cursor && b.modes().focus_events
}
```

  Also `"a picture always fits on one line"`: 1000 columns by 3000 coloured rows; assert the whole `ScreenResult` note is shorter than `proto.MAX_LINE` and still ends with the newest row.

- [ ] **Step 2: Write the failing hub tests**
  - `"attach answers the screen, then output follows"`: `cmd /q /k echo ready`; attach at 30x100; assert the answer decodes to text containing `ready` and has `"rows":30`. Send `thread.input` with base64 of `echo live\r`; assert a `thread.output` notice whose data decodes to text containing `live`.
  - `"leaving a full-screen program resends the whole screen"`: a thread whose program prints `before`, enters `?1049h`, waits for a key, then prints `?1049l`. Attach while it is full screen, press a key, and assert a `thread.screen` notice containing `before`.
  - `"typing does not mark an agent as working"`: a stand-in `claude` that is `Idle`; `thread.input` with `x`; assert the status is never `Working` in the next 300 ms.
  - `"typing during a send waits for its Enter"`: `thread.send` with `one`, then at once `thread.input` with `two`; assert the program reads `one`, Enter, `two`.
  - `"another window's resize resends the screen"`: connections 7 and 8 attach to one thread and 8 resizes; assert 7 gets a `thread.screen` with the new size and 8 gets none.
  - `"a large input is written in pieces"`: after `pass` with 40,000 bytes the queue still holds some after one more `advance`, and is empty after two.
  - `"output is not shown twice to a window that attaches in the middle of it"`: `thread.send` pumps output, then `thread.attach` follows before the next step. Text already in the answer must not come again as `thread.output`.
- [ ] **Step 3: Write the failing serve test** `"a window that stops reading catches up"`: a client attaches to a thread that prints 60,000 numbered lines, does not read for 3 s, then reads until it is quiet. Assert the connection is still open, the total received is under 8 MiB, and the last `thread.screen` or the output after it contains `60000`.
- [ ] **Step 4: Run** `blood test hub`. Expected: the new tests FAIL.
- [ ] **Step 5: Implement**
  - `picture` is `ESC c`, then `ESC[?1049h` if the alternate screen is active, then `vt.format_terminal_vt(term, history)`, then a sequence for every mode that differs from the default: mouse tracking (`?9`, `?1000`, `?1002`, `?1003`), mouse encoding (`?1005`, `?1006`, `?1015`, `?1016`), `?2004`, `?1`, `?1004`, `?1007`, application keypad, and the title. `history` starts at 2,000 rows and halves until the base64 is under 900,000 bytes.
  - Output is collected in `pump` and sent as notes of at most 64 KiB each. Attaching first turns collected output into notices for the windows already attached, because the new picture contains it. When `is_alt_screen()` turns false, send `thread.screen` in place of that step's output.
  - `pass` queues input without touching the status. `advance` writes at most `WRITE_STEP` bytes a call and keeps the rest at the front of the queue.
  - In `serve`, while a connection has more than `LAG_AT` unsent bytes, drop its output notices and remember the thread ids. Once it is below `CAUGHT_UP`, queue `screen_line` for each.
  - Sizes outside 1 to 1000 are refused as in `thread.run`. Resizing or attaching to an exited thread works and only changes its screen.
- [ ] **Step 6: Run** `blood test` three times. Expected: all pass each time.
- [ ] **Step 7: Commit** `feat: live screens, raw input and resizing`

### Task 4: The window's state, layout and drawing

**Files:**
- Create: `app/package.blood`, `app/layout.blood`, `app/model.blood`, `app/draw.blood`
- Modify: `workspace.blood` (member `app`, grants for `ui.terminal`'s `http`, `http.schedule`, `http.tls` and `http.tls.io`), `package.lock`
- Test: `app/layout_tests.blood`, `app/model_tests.blood`, `app/draw_tests.blood`

**Interfaces:**
- Consumes: `proto.Event`, `proto.ThreadInfo`, `proto.ScreenResult`, `proto.BytesParams`.
- Produces, in `namespace app`:
  - `const SIDE_W: f32 = 240.0`, `HEAD_H: f32 = 36.0`, `MIN_PANE_W: f32 = 320.0`, `MAX_PANES: u64 = 4`
  - `fn pane_rects(w: f32, h: f32, count: u64) -> Vec<ui.Rect>`: equal columns right of the sidebar, below each one's header
  - `enum Under { Controls, Pane { at: u64 } }`, `fn under(x: f32, y: f32, rects: [ui.Rect]) -> Under`
  - `struct Pane { id: str, term: ui.terminal.PaneState }`
  - `struct App { threads: Vec<proto.ThreadInfo>, panes: Vec<Pane>, focus: u64, link: Link, dialog: Dialog, unseen: Vec<str>, effects: Vec<Effect>, w: f32, h: f32 }`
  - `enum Link { Starting, Live, Lost { why: str } }`
  - `enum Dialog { None, New { program: str, folder: str, name: str, problem: str }, Stop { id: str } }`
  - `enum Msg { Open { id: str }, OpenBeside { id: str }, ClosePane { at: u64 }, Focus { at: u64 }, NewThread, Program(str), Folder(str), Name(str), Browse, Create, AskStop { id: str }, Stop, Remove { id: str }, CloseDialog, StartServer }`
  - `enum Effect { Attach { id: str, rows: u16, cols: u16 }, Detach { id: str }, Input { id: str, bytes: std.bytes.Bytes }, Resize { id: str, rows: u16, cols: u16 }, Run(proto.RunParams), Kill { id: str }, Remove { id: str }, PickFolder, StartServer }`
  - `App.update(mut a: App, move m: Msg)`, `App.receive(mut a: App, method: str, params: str, now_ns: u64)`, `App.set_threads(mut a: App, threads: Vec<proto.ThreadInfo>)`, `App.show_screen(mut a: App, s: proto.ScreenResult, now_ns: u64)`
  - `struct Row { id: str, title: str, detail: str, status: proto.Status, depth: u64, open: bool, unseen: bool }`, `App.rows(a: App) -> Vec<Row>`
  - `fn draw(a: App, mut v: ui.View<Msg>)`

- [ ] **Step 1: Write the failing layout test**

```blood
test "panes share the width right of the sidebar" {
    let r = pane_rects(1240.0, 700.0, 2)
    assert r.len() == 2 && r[0].x == 240.0 && r[0].w == 500.0 && r[1].x == 740.0
    assert r[0].y == 36.0 && r[0].h == 664.0
    assert under(100.0, 300.0, r) == .Controls && under(800.0, 10.0, r) == .Controls
    assert under(800.0, 300.0, r) == .Pane { at: 1 }
}
```

- [ ] **Step 2: Write the failing model tests**
  - `"opening a thread attaches it once"`: `Open t1` gives one `Attach`; `Open t2` gives `Detach t1` and `Attach t2`; `Open t2` again gives nothing.
  - `"beside adds a column, and an open thread is only focused"`: `Open t1`, `OpenBeside t2` leaves two panes with focus on 1; `OpenBeside t1` leaves two panes with focus on 0. In a 900-point window a third thread replaces the focused pane, because three would be narrower than `MIN_PANE_W`.
  - `"output reaches only its own pane and is never answered"`: show t1 and t2; receive `thread.output` for t2 with base64 of `hi\x1b[c`; assert t2 shows `hi`, t1 does not, and there is no `Input` effect.
  - `"a child is listed under its parent"`: threads t1, t2, t3 with t3's parent t1 give rows t1 (depth 0), t3 (depth 1), t2 (depth 0). A parent that has been removed gives depth 0.
  - `"stopping asks first"`: `AskStop t1` gives no effect; `Stop` gives `Kill t1`.
  - `"a removed thread closes its pane"`.
  - `"the first screen shows who needs you"`: `set_threads` with nothing open opens the first `Blocked` thread, or else the newest running one, or else none.
- [ ] **Step 3: Write the failing drawing test** with `ui.Window.headless(.Dark)`: rows for each status show `Working`, `Needs you`, `Idle`, `Ended`, and `Ended (1)` for exit code 1. No threads shows `No agents yet`. Pressing the first row sends `Open`.
- [ ] **Step 4: Run** `blood pkg lock`, then `blood test app`. Expected: refused, names are not bound.
- [ ] **Step 5: Implement.** Dark theme only. Status colours: working blue, needs you amber, idle grey, ended dim. A row shows the name, then the folder's last part and the agent. Each pane header has the name, status, `Stop` or `Remove`, and `Close` when there is more than one pane. `Effect` values are the only way `App` asks for I/O.
- [ ] **Step 6: Run** `blood test`. Expected: all pass.
- [ ] **Step 7: Commit** `feat: window state, layout and drawing`

### Task 5: The running window

**Files:**
- Create: `app/main.blood`, `app/shortcuts.blood`
- Modify: `app/package.blood` (`entry: "app.main"`, `ld_flags: ["-Wl,/SUBSYSTEM:WINDOWS"]`), `app/model.blood`, `.gitignore` if needed
- Test: `app/shortcuts_tests.blood`, `app/model_tests.blood`

**Interfaces:**
- Consumes: `Session`, `ensure_server`, `App`, `Effect`, `pane_rects`, `under`.
- Produces:
  - `enum Shortcut { NewThread, NextThread, PrevThread, NextBlocked, ClosePane, Copy, Paste }`, `fn shortcut(ev: ui.engine.HostEvent, has_selection: bool, clipboard_has_text: bool) -> Option<Shortcut>`
  - `App.pointer(mut a: App, kind: u32, x: f32, y: f32) -> Under`, which remembers where a press began
  - `App.key(mut a: App, s: Shortcut)`
  - `vein-app.exe`, built with `blood build app.main -o vein-app.exe`

| Keys | Action |
|---|---|
| Ctrl+Shift+N | new thread |
| Ctrl+Tab, Ctrl+Shift+Tab | next, previous thread in the list |
| Ctrl+Shift+J | next thread that needs you |
| Ctrl+Shift+W | close this pane; the agent keeps running |
| Ctrl+C with a selection, Ctrl+Shift+C | copy |
| Ctrl+V with text on the clipboard, Ctrl+Shift+V | paste |

- [ ] **Step 1: Write the failing tests**
  - `"plain control keys still reach the program"`: Ctrl+C without a selection, Ctrl+V without clipboard text, Ctrl+N, Ctrl+W and Tab give `.None`; every row of the table gives its shortcut.
  - `"a drag stays with the pane it began in"`: press in pane 0, move and release at x = 100; both give `.Pane { at: 0 }`. A press in the sidebar and release over a pane both give `.Controls`.
  - `"next blocked goes round the list"`, starting after the focused thread.
  - `"keys go to the dialog while one is open"`: with `Dialog.New` open, no `Input` effect appears.
- [ ] **Step 2: Run** `blood test app`. Expected: FAIL.
- [ ] **Step 3: Implement the loop.** Each turn: poll the session, apply events, poll the window (5 ms, or 0 when there is something to draw), route events, tick the visible panes, carry out effects, draw if anything changed. Then:
  - Measure the cell from the monospace face at 13 points, and again when the window's scale changes.
  - Open the window first and draw `Starting…` once, because starting a server blocks for a second or two. `exe` is `vein.exe` in the folder of `std.sys.Process.self_path()`.
  - `SendBytes` from `handle_input` and `tick` becomes `Input`, cut into pieces of 4,096 bytes; `ResizePty` becomes `Resize`. A clicked `http` or `https` link opens with `ui.desktop.open_url`; other links do nothing.
  - Only the pane with focus in a focused window gets `Focus(true)`.
- [ ] **Step 4: Run** `blood test`, then build both programs. Expected: all pass, and both build.
- [ ] **Step 5: Try it** with a temporary `VEIN_HOME`: start `powershell` with `vein run`, open the window, type `echo hello`, resize it, scroll, select and copy, paste two lines, then close and reopen it. Expected: everything appears once, wraps to the new width, and is still there after reopening.
- [ ] **Step 6: Commit** `feat: desktop window with live terminals`

### Task 6: Start, stop and remove threads; lost servers

**Files:**
- Modify: `app/model.blood`, `app/draw.blood`, `app/main.blood`, `app/package.blood` (`ui.desktop`)
- Test: `app/model_tests.blood`, `app/draw_tests.blood`

**Interfaces:**
- Consumes: `Dialog`, `Effect.Run`, `Effect.PickFolder`, `proto.find_program`.
- Produces: `App.ran(mut a: App, r: Result<proto.ThreadInfo, str>)`, `App.picked(mut a: App, folder: Option<str>)`, `App.lost(mut a: App, why: str)`

- [ ] **Step 1: Write the failing tests**
  - `"a new thread starts in the folder of the open one"`, or in `%USERPROFILE%` when none is open. The program starts as `claude`.
  - `"create sends the size of the pane it will open in"`: the `Run` effect has the folder as `cwd` and the pane's rows and columns.
  - `"a failed start keeps the form and says why"`: `ran(.Err("there is no folder X"))` leaves `Dialog.New` with that `problem`; `ran(.Ok(t))` closes it and opens the thread.
  - `"a cancelled folder picker changes nothing"`.
  - `"an old server is named, not shown as empty"`: an answer to `thread.watch` with code -32601 gives `Lost` with the text `Vein's server is from an older version. Run "vein server stop --force" to end it and its agents, then start it again.`
  - `"a lost server offers to start again"`: `lost` clears the panes and shows a `Start again` button that sends `StartServer`.
- [ ] **Step 2: Run** `blood test app`. Expected: FAIL.
- [ ] **Step 3: Implement.** The form offers `Claude Code`, `Codex`, `PowerShell` and `Other…` (a command line split at spaces, with double quotes keeping words together), a folder field with `Browse…`, and an optional name. Enter creates, Escape closes. The window never restarts a lost server by itself, because its agents are gone and the person should know.
- [ ] **Step 4: Run** `blood test`. Expected: all pass.
- [ ] **Step 5: Try it**: create each kind of thread, a folder that does not exist, and `vein server stop --force` while the window is open. Expected: the message, then `Start again` works.
- [ ] **Step 6: Commit** `feat: start and stop agents from the window`

### Task 7: Alerts

**Files:**
- Create: `app/alerts.blood`, `app/native.blood`
- Modify: `app/main.blood`, `app/model.blood`, `app/package.blood` (symbols `blood_win_hwnd_for_host`, `FlashWindowEx`, `Shell_NotifyIconW`, `LoadIconW`; libs `user32`, `shell32`)
- Test: `app/alerts_tests.blood`

**Interfaces:**
- Produces:
  - `struct Alert { id: str, title: str, body: str }`
  - `Alerts.new() -> Alerts`, `Alerts.step(mut a: Alerts, threads: [proto.ThreadInfo], in_view: [str], now_ns: u64) -> Vec<Alert>`; `in_view` is the ids of visible panes, or empty when the window is not focused
  - `extern service Native`, `fn show_alert(host: u64, a: Alert)`, `fn clear_alerts(host: u64)`

- [ ] **Step 1: Write the failing tests**
  - `"blocked alerts at once, one time"`: Working to Blocked out of view gives one alert, title `fix login needs you`, body the folder. The next step gives none.
  - `"nothing alerts for a thread in view"`.
  - `"finished alerts only after two quiet seconds"`: Working to Idle gives nothing at 1.9 s and one alert, `fix login is done`, at 2 s. Going back to Working in between cancels it.
  - `"what was already true when the window opened does not alert"`.
  - `"a shell going quiet is not news"`: agent `powershell`, Working to Idle, gives nothing. Any agent's exit gives `… ended`, or `… ended with code 1`.
- [ ] **Step 2: Run** `blood test app`. Expected: FAIL.
- [ ] **Step 3: Implement.** Only agents in `known` (`claude`, `codex`) get "is done". `show_alert` flashes the taskbar button until the window comes forward and shows a Windows notification. `FLASHWINFO` is 32 bytes and `NOTIFYICONDATAW` 976 bytes on x64, built as little-endian byte buffers; text is cut to 63 and 255 UTF-16 units. The first alert uses `NIM_ADD`, later ones `NIM_MODIFY`, and closing the window `NIM_DELETE`. An alerted thread stays in `unseen`, marked in the sidebar, until it is opened, and the title becomes `(2) Vein`.
- [ ] **Step 4: Run** `blood test`. Expected: all pass.
- [ ] **Step 5: Try it** with a real Claude Code approval while another window is in front. Expected: the taskbar flashes, one notification appears, and nothing has been answered.
- [ ] **Step 6: Commit** `feat: alerts when an agent needs you or finishes`

### Task 8: Smoke test, documentation and real agents

**Files:**
- Create: `scripts/window-smoke.ps1`
- Modify: `README.md`, `docs/superpowers/specs/2026-12-29-vein-design.md`

- [ ] **Step 1: Write `scripts/window-smoke.ps1`.** With a temporary `VEIN_HOME` it runs `powershell -NoProfile` through `vein.exe`, opens `vein-app.exe`, and posts key messages to that window only (`PostMessage` with `WM_CHAR` and `WM_KEYDOWN`), so it needs no focus. It asserts that:
  1. `vein read` shows the typed `echo` output exactly once as a line of its own;
  2. after the window is resized, `[Console]::WindowWidth` in the thread has changed;
  3. after `WM_CLOSE` the window exits with 0 within 5 s and `vein ls` still lists the thread;
  4. a reopened window attaches again, shown by new typed text arriving.

  It saves a screenshot with `PrintWindow`, takes under a minute, and stops only what it started, in a `finally` block.
- [ ] **Step 2: Build and run it.** `blood build vein.main -o vein.exe`, `blood build app.main -o vein-app.exe`, `powershell -ExecutionPolicy Bypass -File scripts\window-smoke.ps1`. Expected: `ok: the window typed, resized, closed and came back`, exit 0. Run `scripts\survives-pane.ps1` as well; it must still pass.
- [ ] **Step 3: Use both agents for real**: in a throwaway folder, one short turn and one approval each in Claude Code and Codex, side by side, answered with the keyboard in the window. Check colours, scrolling with the wheel, Shift+Tab and Escape. Record versions and results in the spec's table.
- [ ] **Step 4: Document.** README: building the window, the shortcut table, what alerts, and these limits: clicking a notification does not bring the window forward; programs cannot write to the clipboard through the terminal; one thread shown in two windows takes the size of the last one resized.
- [ ] **Step 5: Run everything**: `blood check`, `blood lint`, `blood test`, both scripts. Expected: clean.
- [ ] **Step 6: Commit** `docs: the window` and push.

## Not in this plan

Worktrees and diffs (plan 3), drawn chat threads (plan 4), light theme, settings, tray icon while closed, and remembering pane layout between runs.
