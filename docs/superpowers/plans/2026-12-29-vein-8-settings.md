# Settings: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A settings box in the window for its size, the terminals' text and font, brighter grey text, and how new threads start, all of it kept for the next time.

**Architecture:** `App` holds a plain `Settings` value and never touches Windows or files. After each turn `Win` compares it with what it last applied, and then changes the scale, the fonts and the file. The box is a dialog with a layout of its own, because it keeps its size on the screen while the window's scale changes.

**Tech Stack:** Blood 0.0.26, package `app`, Windows calls through `Win32`, Python with fonttools and skia-pathops for the icon.

**Spec:** `docs/superpowers/specs/2026-12-29-settings-design.md`. How it looks: `docs/design/settings/settings.html`.

## Global constraints

- Window size 70 to 140, standard 100; the library's scale in thousandths is `size * 11`. Terminal text 80 to 150, standard 100, which is 13 points.
- Brighter grey: `ddd2d0` for `b5a8a8` (`GREY`), `cdc1c0` for `9a8b8c` (`DIM`). Only text and the signs beside it, not borders and rings.
- Vein's window never changes its size or place on the screen because of a setting.
- Amber only for "Needs you". No shadows: they show as dotted outlines.
- `app/settings.blood` and `app/model.blood` do no I/O of their own except `Settings.load` and `Settings.save`, as in `app/saved.blood`.
- Nothing in `proto` or the server changes.
- Tests run off screen or in a window of their own with a temporary `VEIN_HOME`. The Vein that is in use is left alone.

## Units

`k = 1 / (size * 0.011)` turns a unit of the box, which is a pixel at 96 dpi, into a point of the window. Every place and length in the box is `n * k`. Its text is `n * k * max(1, size / 100)`.

## Review focus

- The window is already near its smallest size when its contents get larger: it must not grow. (Task 1)
- A number is typed and the box is closed with the cross, or by a click beside it: the number counts. With Escape it does not. (Task 4)
- Digits without end, `120 %`, `-5`, `1.5` and nothing at all in a size. (Task 1)
- The size changes while the message field of a conversation, the review or the tree has the keyboard, or a border is being dragged. (Task 1)
- The chosen font has been uninstalled, or `settings.json` cannot be written. (Tasks 2 and 4)

## Files

| File | What for |
| --- | --- |
| `app/settings.blood` (new) | the values, their limits, the file, what the box remembers, and its messages |
| `app/draw_settings.blood` (new) | where everything in the box is, and drawing it |
| `app/windows.blood` | the window's rectangle on the screen |
| `app/main.blood` | applying and saving |
| `app/shortcuts.blood` | the keys |
| `app/look.blood` | the faces of the terminals, the sign of the settings |
| `app/model.blood`, `app/draw*.blood`, `app/form.blood` | using the values |
| `docs/design/logos/chosen/make.py`, `fonts/Vein.ttf` | the icon |
| `scripts/settings-smoke.ps1` (new) | the real window |

### Task 1: The size of the window, its keys and its file

**Files:** create `app/settings.blood`, `app/settings_tests.blood`, `scripts/settings-smoke.ps1`; modify `app/main.blood`, `app/windows.blood`, `app/package.blood`, `app/shortcuts.blood`, `app/shortcuts_tests.blood`, `app/model.blood`, `scripts/window-smoke.ps1`

**Produces:**

```
@derive(Eq, Show) struct Settings { size: u64 = 100, text: u64 = 100, font: str = PLEX, bright: bool = false, program: str = "claude", chat: bool = false }
@derive(Copy, Eq, Show) enum Measure { Window, Terminal }
fn Measure.limits(m: Measure) -> (u64, u64)            // (70, 140), (80, 150)
fn stepped(now: u64, up: bool, m: Measure) -> u64      // the next full ten, within the limits
fn typed_size(text: str, m: Measure) -> Option<u64>    // .None if it is not a whole number
fn Settings.parse(text: str) -> Settings
fn Settings.text(s: Settings) -> str
fn Settings.load(home: str) -> Settings needs { std.sys.Fs }
fn Settings.save(s: Settings, home: str) -> bool needs { std.sys.Fs }
App.settings: Settings; Shortcut.Larger, .Smaller, .Standard
fn window_rect(host: u64) -> [i32; 4] needs { Win32 }; fn put_back(host: u64, r: [i32; 4]) needs { Win32 }
priv fn Win.apply(mut w: Win) needs { std.sys.Fs, std.sys.Process, ui.WindowHost, Win32 }
```

- [ ] Tests in `settings_tests.blood`: `stepped(113, true, .Window) == 120`, `stepped(113, false, .Window) == 110`, `stepped(140, true, .Window) == 140`, `stepped(70, false, .Window) == 70`, `stepped(80, false, .Terminal) == 80`; `typed_size` gives 113 for `"113"`, `"113%"` and `" 113 % "`, 140 for `"900"` and for forty nines, 70 for `"5"`, and `.None` for `""`, `"%"`, `"abc"`, `"-5"`, `"1.5"`.
- [ ] Tests of the file: `Settings.parse(s.text()) == s` for a value with nothing standard in it; `""`, `"{"` and `"[]"` give the standard; `{"size":120,"font":7,"new":1}` gives size 120 and the rest standard; `{"size":900,"text":1}` gives 140 and 80; an unknown program gives `claude`; `powershell` with chat gives no chat. Each field is read alone with `std.json.Cursor`, so that one bad value does not cost the others.
- [ ] Tests of the keys: Ctrl with `=`, `+` (also with Shift) is `.Larger`, Ctrl with `-` is `.Smaller`, Ctrl with `0` is `.Standard`. Ctrl+Shift with `-`, and all of them with Alt or without Ctrl, are `.None`. `App.shortcut` changes `settings.size` with a dialog, the review or the tree open, and in every pane's stead: no `Effect.Input` is made.
- [ ] They fail; implement; they pass.
- [ ] `Win.apply`: does nothing when `w.app.settings == w.applied`. If the size differs: read the window's rectangle, `set_min_size` to the smaller of today's smallest size and the window's present one, both in points of the new scale, `set_ui_scale(size * 11)`, put the rectangle back, move `w.x` and `w.y` to the new points, and measure the characters again. It runs once before the first frame and after each `Win.turn`. A border that is being dragged is let go (`App.pressed = .None`).
- [ ] The settings are loaded in `run()` before the first frame, from `proto.home_dir`, so that the window does not change under the eyes. They are saved when they differ from what was last read or written. The first start writes no file.
- [ ] `settings-smoke.ps1`, built like `window-smoke.ps1`: with a `settings.json` of 100 and then of 140 the window has the same rectangle, and the terminal fewer columns at 140. Then Ctrl and + in the running window (the keyboard state of its thread is set with `AttachThreadInput` and `SetKeyboardState`; nothing is typed into other windows): the same rectangle, fewer columns, and the size in the file. The same again when it is maximized, and at its smallest size.
- [ ] Look at the change in the running window. If one frame shows the window larger, stop it from drawing between the two calls with `WM_SETREDRAW`.
- [ ] `window-smoke.ps1`: the border is at `240 * 1.1` now. Both scripts pass. Commit.

### Task 2: The terminals' text and font, and the brighter grey

**Files:** modify `app/look.blood`, `app/main.blood`, `app/model.blood`, `app/review.blood`, `app/draw.blood`, `app/draw_review.blood`, `app/draw_talk.blood`, `app/draw_tree.blood`, and their tests

**Consumes:** `App.settings`, `Win.apply`

**Produces:**

```
const TERM: u8 = 23; const TERM_BOLD: u8 = 24     // terminals only; MONO stays IBM Plex Mono for code and diffs
const SAMPLE: u8 = 25                             // the font that is being tried in the preview
priv const LOOKING: u8 = 26                       // to find out whether a font is there: a missing one empties its slot
const FONTS: [str; 13]  // PLEX "IBM Plex Mono", then Cascadia Code, Cascadia Mono, Consolas, Courier New, DejaVu Sans Mono, Fira Code, Hack, JetBrains Mono, Lucida Console, Roboto Mono, Source Code Pro, Ubuntu Mono
priv fn load_terminal_font(mut sh: ui.Window, name: str) -> bool     // Plex stands in for one that is not there
priv fn installed(mut sh: ui.Window) -> Vec<str>                     // PLEX first
fn App.term_pt(a: App) -> f32                     // 13 * text / 100
fn App.measure(mut a: App, term: CellMetrics, code: CellMetrics, now_ns: u64)   // App.code: for diffs, as today
fn App.grey(a: App) -> u32; fn App.dim(a: App) -> u32
App.fonts: Vec<str>
```

- [ ] Tests: `text: 150` gives `term_pt() == 19.5` and the open panes' terminals get that size and ask the server for fewer columns; `App.code` and the lines of a review stay as they are; `grey()` and `dim()` are today's colours, and with `bright` the two others; status words and the mark of a waiting thread keep `AMBER` with `bright`.
- [ ] They fail; implement. Functions that draw text in `GREY` or `DIM` without an `App` get the colour from their caller. Rings, borders and buttons that cannot be pressed stay as they are.
- [ ] `installed` runs once, when the box opens for the first time, because each look empties the library's store of drawn letters. A font that is set but gone stays in `settings.font`.
- [ ] `settings-smoke.ps1`: text 150 gives fewer columns than 100; `"font": "No Such Font"` opens, and is still in the file after a change of size.
- [ ] All pass. Commit.

### Task 3: The icon

**Files:** modify `docs/design/logos/chosen/make.py`, `fonts/Vein.ttf`, `app/look.blood`, `app/draw.blood`, `app/draw_tests.blood`; copy `docs/design/settings/vein-settings.svg` to be read by the script from where it is

**Produces:** glyph `gear` at U+2699, for which Windows has a gear of its own when `Vein.ttf` is missing; `const GEAR: str = "⚙"`; `icon_button` draws it with `LOGO` when its symbol is `GEAR`; `Msg.Settings(SettingsMsg)` with `.Toggle`; shortcut `.Settings` for Ctrl+comma.

- [ ] `make.py` widens the line of 1.3 into a shape with `pathops.Path.stroke` (round joins) and adds the solid star, 16 units of the drawing for 1000 of the font. The other glyphs and `vein.ico` stay the same, byte for byte for the icon.
- [ ] Test: the header of the list has `tree`, `settings`, `new` from left to right, each 28 points wide, and "Vein" is not cut. The gear also shows when there is no server. Its tip says `Settings · Ctrl+,`.
- [ ] Implement, look at it at 100% and 150% dpi beside the other two. Commit.

### Task 4: The box

**Files:** create `app/draw_settings.blood`, `app/draw_settings_tests.blood`; modify `app/settings.blood`, `app/settings_tests.blood`, `app/model.blood`, `app/draw.blood`, `app/main.blood`

**Produces:**

```
@derive(Eq, Show) enum List { Fonts, Agents }
@derive(Eq, Show) struct SettingsBox { list: Option<(List, u64)> = .None, typed: Option<(Measure, str)> = .None, before: Option<Settings> = .None, unsaved: bool = false }
Dialog.Settings(SettingsBox)
@derive(Clone, Eq, Show) enum SettingsMsg { Toggle, Step { of: Measure, up: bool }, Type { of: Measure, text: str }, Take, Bright, Program(str), Chat { on: bool }, Font(str), Open(List), Point { at: u64 }, Move { down: bool }, Choose, Restore, Escape }
struct Places { panel: ui.Rect, preview, size, size_down, size_up, text, text_down, text_up, font, bright, program, terminal, chat, restore: ui.Rect, inside_h: f32 }   // points of the window
fn places(w: f32, h: f32, size: u64) -> Places
fn App.settings_msg(mut a: App, m: SettingsMsg)
fn App.watch_sizes(mut a: App, focused: ui.Id) -> bool    // true when the text of a size should be selected
```

Measures in units of the box, from the mockup: wide 584, or the window less 32; padding 22; right column 256, or 200 when the box is narrower than 560; header 54, preview 112 of which 32 is its head, rows 42 (sizes) and 34, 10 between them, 16 around the groups, footer 52. In a window less than 684 high: header 48, preview 108, rows of sizes 50, 6 between, 10 around, footer 46. Title 20 Serif, labels 16, values 15, hints 13. The preview's own text is in points of the window: 14 and 12, and `term_pt()`.

Words, exactly: `Settings`; `Preview`; `Fix rounding`, `Working, vein/rounding`; `> 12 passed (0.81s)`; `Window size`, `Ctrl + or − · Ctrl 0 for 100%`; `Terminal text`, `100% matches the window`; `Terminal font`; `Brighter grey text`; `New threads start with`; `Terminal`, `Chat`; `Restore defaults`, `Undo restore`; `Changes apply immediately`, or `Could not be saved. They hold until Vein closes.`

- [ ] Tests of the state: + and − step; a typed number changes nothing until `.Take`; `.Take` with nonsense keeps the size; `.Escape` closes a list, else takes back what was typed, else closes the box; `CloseDialog` takes what was typed; `.Restore` sets all five and a second one brings them back, but not after another change or when the box was closed; it does nothing when all is standard; `.Point` and `.Move` change no setting and stop at the ends; `.Choose` takes; PowerShell sets `chat` to false and `Chat { on: true }` is then ignored; `.Toggle` does not close another dialog, and a list that is open closes with it.
- [ ] Tests of the places, for 70, 100, 113 and 140 in windows of 1240 × 760 and 860 × 560 pixels at 96 dpi: every control is inside the panel, none overlap, and `size_up` times the scale is the same place to within one pixel for all sizes. With 860 × 560, `inside_h` fits in the window. In 560 × 300 the box is in the window and scrolls.
- [ ] Tests with a scene: a press on the gear opens the box, on + changes the size, beside the box closes it and opens nothing; Tab goes through the controls from top to bottom; Enter in a size takes it; Up and Down in it step; a press on a font in the list takes it.
- [ ] They fail; implement. No shade behind this dialog. `Win.turn` calls `watch_sizes` as it does for the form's folder: a size that gets the keyboard shows its number without `%`, all of it selected once the mouse button is up, and one that loses it is taken.
- [ ] While a font is pointed at in the list, `SAMPLE` has it, and the preview uses `SAMPLE`; else it uses `TERM`.
- [ ] `settings-smoke.ps1`: open the box with a click, press + four times at the same point: the window has the same rectangle, the file says 140, and the terminal has fewer columns. Also with `settings.json` made read-only: the window goes on, and the footer says so.
- [ ] Pictures of the real window at 70, 100 and 140, at 860 × 560, with both lists open, compared with the mockup. Commit.

### Task 5: New threads, the words in the README, and the whole

**Files:** modify `app/model.blood`, `app/model_tests.blood`, `README.md`, `docs/superpowers/specs/2026-12-29-settings-design.md`

- [ ] Test: with `program: "codex", chat: true` the form opens with both, and what a person changes in the form does not change the settings.
- [ ] README: Ctrl with +, − and 0, Ctrl+comma, one paragraph on the settings and `settings.json`. In the spec, "584 points" becomes "584 pixels at 96 dpi".
- [ ] `blood check`, `blood lint`, `blood test app`, `blood test chat proto vein work`, `blood test hub`, and `window-smoke`, `settings-smoke`, `chat-smoke`.
- [ ] Read the whole change once more against the spec and the review focus, line by line. Commit.
