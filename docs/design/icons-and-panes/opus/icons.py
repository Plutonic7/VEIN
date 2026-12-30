"""The icons of Vein, on a grid of 16. A line is 1.5 wide with sharp corners; its outer edge lies on the grid.
In each one, `S(...)` is the solid part: the thing that the button makes, moves or is about."""

STAR = 'M8 .5Q10.5 5.5 15.5 8Q10.5 10.5 8 15.5Q5.5 10.5 .5 8Q5.5 5.5 8 .5Z'  # the star of the logo
DROP = 'M8 .6C9.4 3.6 13.4 6.6 13.4 10.1A5.4 5.4 0 0 1 2.6 10.1C2.6 6.6 6.6 3.6 8 .6Z'
SHIELD = 'M2 1.5H14V7.2C14 10.9 11.4 13.4 8 15.4C4.6 13.4 2 10.9 2 7.2Z'          # the outer edge, solid
ARMS = 'M2.75 2.25H13.25V7.2C13.25 10.4 11.1 12.7 8 14.55C4.9 12.7 2.75 10.4 2.75 7.2Z'  # its line


def L(d, w=1.5, extra=''): return f'<path d="{d}" stroke-width="{w}"{extra}/>' if w != 1.5 else f'<path d="{d}"{extra}/>'
def S(d): return f'<path d="{d}" fill="currentColor" stroke="none" fill-rule="evenodd"/>'
def box(x, y, w, h): return f'M{x + .75:g} {y + .75:g}H{x + w - .75:g}V{y + h - .75:g}H{x + .75:g}Z'
def full(x, y, w, h): return f'M{x:g} {y:g}H{x + w:g}V{y + h:g}H{x:g}Z'


PANE = L(box(1, 2, 14, 12))
GEAR = 'M6.9 1.1H9.1L9.7 3Q10.9 4.1 13.2 3.45L14.35 5.4Q12.88 6.65 12.88 8T14.35 10.6L13.2 12.55Q10.9 11.9 9.7 13L9.1 14.9H6.9L6.3 13Q5.1 11.9 2.8 12.55L1.65 10.6Q3.12 9.35 3.12 8T1.65 5.4L2.8 3.45Q5.1 4.1 6.3 3Z'

GROUPS = [
 ('Window', [
  ('minimize', 'Minimize', L('M3 8.25H13')),
  ('maximize', 'Maximize', L(box(3, 3, 10, 10))),
  ('restore', 'Restore', L(box(3, 5, 8, 8)) + L('M5.25 3.75H12.25V10.75')),
  ('close', 'Close', L('M3.2 3.2L12.8 12.8M12.8 3.2L3.2 12.8')),
 ]),
 ('List header', [
  ('tree', 'Agent tree', S(full(1, 1, 6, 4)) + L('M3.75 5V12.75H9M3.75 6.75H9') + L(box(9, 4, 6, 5)) + L(box(9, 10, 6, 5))),
  ('settings', 'Settings', L(GEAR, 1.4) + S('M8 4.7Q8.65 7.35 11.3 8Q8.65 8.65 8 11.3Q7.35 8.65 4.7 8Q7.35 7.35 8 4.7Z')),
  ('new-thread', 'New thread', L('M7.75 1.75V13.75M1.75 7.75H13.75')),
 ]),
 ('Pane', [
  ('review', 'Review', L(box(2, 1, 12, 14)) + S('M7.25 3.5H8.75V5.25H10.5V6.75H8.75V8.5H7.25V6.75H5.5V5.25H7.25Z') + S(full(5.5, 10.5, 5, 1.5))),
  ('split-right', 'Split right', PANE + S(full(8, 2, 7, 12))),
  ('split-down', 'Split down', PANE + S(full(1, 8, 14, 6))),
  ('more', 'More', S(full(2, 7, 2, 2) + full(7, 7, 2, 2) + full(12, 7, 2, 2))),
  ('close-pane', 'Close pane', PANE + L('M5.4 5.4L10.6 10.6M10.6 5.4L5.4 10.6')),
  ('open-beside', 'Open beside', L('M7 2.75H1.75V13.25H7') + S(full(9, 2, 6, 12))),
  ('zoom', 'Zoom one pane', L('M1.75 5.5V2.75H5.5M10.5 2.75H14.25V5.5M14.25 10.5V13.25H10.5M5.5 13.25H1.75V10.5') + S(full(5, 6, 6, 4))),
 ]),
 ('Thread states', [
  ('working', 'Working', L('M.5 8.75H3.9L6.1 3L9.4 13.2L11.6 8.75H15.5')),
  ('needs-you', 'Needs you', S(DROP + 'M7.1 5.6H8.9L8.6 10H7.4ZM7.1 11.2H8.9V13H7.1Z')),
  ('idle', 'Idle', L('M8 2.3C9.4 4.9 12.65 7.3 12.65 10.1A4.65 4.65 0 0 1 3.35 10.1C3.35 7.3 6.6 4.9 8 2.3Z')),
  ('ended', 'Ended', L('M1 8.75H12') + S(full(12, 4, 2.5, 9))),
  ('new', 'Something new', S(STAR)),
 ]),
 ('Kinds of thread', [
  ('terminal', 'Terminal', PANE + S('M4 5L8 8L4 11Z') + S(full(8.5, 10, 4, 1.5))),
  ('chat', 'Chat', L('M1.75 2.75H14.25V10.75H8L4.75 13.6V10.75H1.75Z') + S(full(4.5, 6, 7, 1.5))),
  ('subagent', 'Subagent', L('M2.75 1V10.25H8') + S(full(8, 7, 7, 6.5))),
 ]),
 ('Agents', [
  ('claude-code', 'Claude Code', L(ARMS) + S('M2 1.5H8V15.4C4.6 13.4 2 10.9 2 7.2Z')),
  ('codex', 'Codex', L(ARMS) + S(full(2, 1.5, 12, 5))),
  ('antigravity', 'Antigravity', L(ARMS) + S('M2 1.5L12.6 11.6C11.5 13.2 9.9 14.3 8 15.4C4.6 13.4 2 10.9 2 7.2Z')),
  ('grok-build', 'Grok Build', L(ARMS) + S('M2 1.5H8V7.5H2ZM8 7.5H14C13.9 11 11.3 13.45 8 15.4Z')),
  ('cursor', 'Cursor', L(ARMS) + S(full(2, 5.5, 12, 3.5))),
  ('opencode', 'OpenCode', L(ARMS) + S('M6 1.5H10V14.1C9.4 14.6 8.7 15 8 15.4C7.3 15 6.6 14.6 6 14.1Z')),
  ('other-command', 'Other command', L(ARMS) + S('M6 4.4L10.6 7.5L6 10.6Z')),
 ]),
 ('Chat', [
  ('send', 'Send', S('M1 2L15.3 8L1 14L3.6 8.9H9V7.1H3.6Z')),
  ('interrupt', 'Interrupt', f'<circle cx="8" cy="8" r="6.25"/>' + S(full(5.5, 5.5, 5, 5))),
  ('copy', 'Copy', L('M3.5 10.25H1.75V1.75H10.25V3.5') + S(full(5, 5, 10, 10))),
  ('closed', 'Closed', S('M5 3L11.5 8L5 13Z')),
  ('open', 'Open', S('M3 5L8 11.5L13 5Z')),
  ('tool-call', 'Tool call', L('M9.2 6.8L2.2 13.8', 2) + S('M6.2 3.9L9.3 .8L15.2 6.7L12.1 9.8Z')),
  ('file-edit', 'File edit', L('M2 14.25H14') + L('M4.2 9.2L10.6 2.8L13 5.2L6.6 11.6') + S('M3.7 8.7L7.1 12.1L2 13.6Z')),
  ('command', 'Command', L('M2.2 3L7.7 8L2.2 13') + S(full(8.5, 11.5, 6, 2))),
  ('web', 'Web', '<circle cx="8" cy="8" r="6.25"/>' + L('M8 2C4.6 5.2 4.6 10.8 8 14C11.4 10.8 11.4 5.2 8 2Z', 1.1) + L('M2 8H14', 1.1)),
  ('question', 'Question, approval', S(DROP + 'M5.9 6H10.1V9.7H8.75V10.9H7.25V8.3H8.6V7.5H5.9ZM7.25 11.8H8.75V13.3H7.25Z')),
  ('switch-agent', 'Switch agent', L('M1.5 5H10') + S('M9.5 1.5L15 5L9.5 8.5Z') + L('M14.5 11.5H6') + S('M6.5 8L1 11.5L6.5 15Z')),
 ]),
 ('Review and git', [
  ('branch', 'Branch, worktree', L('M3.75 5V15M3.75 10.25H9.5L11.75 8V6') + S(full(2, 1, 4, 4)) + S(full(10, 2, 4, 4))),
  ('commit', 'Commit', L('M7.75 1V15') + S('M7.75 3.5L12.25 8L7.75 12.5L3.25 8Z')),
  ('push', 'Push', L('M7.75 15V8M2 1.75H13.5') + S('M7.75 3.75L12.5 9.75H3Z')),
  ('pull-request', 'Pull request', L('M3.75 5V15M7 3.75H12.25V9') + S(full(2, 1, 4, 4)) + S('M8.8 9L12.25 14.5L15.7 9Z')),
  ('refresh', 'Refresh', L('M13.6 9.4A5.75 5.75 0 1 1 11.9 3.8') + S('M14.6 1V6.6H9Z')),
 ]),
 ('Dialogs', [
  ('check', 'Check', L('M2 8.4L6.2 12.6L14 3.6', 2)),
  ('folder', 'Folder', L('M1.75 13.25V2.75H6.4L8.2 4.75H14.25V13.25Z') + S(full(1, 7, 14, 1.5))),
  ('reset', 'Reset', L('M2.4 9.4A5.75 5.75 0 1 0 4.1 3.8') + S('M1.4 1V6.6H7Z')),
  ('chevron-down', 'Chevron down', L('M3 5.5L8 10.5L13 5.5')),
  ('chevron-right', 'Chevron right', L('M5.5 3L10.5 8L5.5 13')),
 ]),
]
ALL = {k: (name, body) for _, items in GROUPS for k, name, body in items}


def svg(key):
    name, body = ALL[key]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" '
            f'stroke-miterlimit="10"><title>{name}</title>{body}</svg>\n')
