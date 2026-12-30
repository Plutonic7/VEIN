"""The icons of Vein, on a grid of 16. They are shapes and not lines, so that they get thick and thin like the letters of
the logo: edges bend inwards and end in points, like the wings of its bat and the arms of its star."""
import math, pathlib

STAR = 'M8 .5Q10.5 5.5 15.5 8Q10.5 10.5 8 15.5Q5.5 10.5 .5 8Q5.5 5.5 8 .5Z'  # the star of the logo
DROP = 'M8 .3C9 3.6 13.6 6.4 13.6 10.2A5.6 5.5 0 0 1 2.4 10.2C2.4 6.4 7 3.6 8 .3Z'


def n(v): return f'{v:.2f}'.rstrip('0').rstrip('.').replace('-0.', '-.') or '0'
def S(d): return f'<path d="{d}"/>'


def vein(points, w0, w1, mid=None):
    """A curve (2, 3 or 4 points) as a shape that is `w0` wide at its start, `mid` in its middle and `w1` at its end."""
    mid = (w0 + w1) / 2 if mid is None else mid
    steps = 1 if len(points) == 2 and abs(mid - (w0 + w1) / 2) < .01 else 10
    left, right = [], []
    for s in range(steps + 1):
        t = s / steps
        p, q = list(points), []
        while len(p) > 1:
            q = p
            p = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(p, p[1:])]
        dx, dy = q[1][0] - q[0][0], q[1][1] - q[0][1]
        size = math.hypot(dx, dy) or 1
        w = (w0 * (1 - t) * (1 - 2 * t) + mid * 4 * t * (1 - t) + w1 * t * (2 * t - 1)) / 2
        x, y = p[0]
        left.append((x - dy / size * w, y + dx / size * w)); right.append((x + dy / size * w, y - dx / size * w))
    return 'M' + 'L'.join(f'{n(x)} {n(y)}' for x, y in left + right[::-1]) + 'Z'


def ring(cx, cy, r, a0, a1, w0, w1):
    """A part of a circle, from the angle a0 to a1, whose width goes from w0 to w1."""
    out, inn = [], []
    for s in range(25):
        a = math.radians(a0 + (a1 - a0) * s / 24); w = w0 + (w1 - w0) * s / 24
        out.append((cx + (r + w / 2) * math.cos(a), cy + (r + w / 2) * math.sin(a))); inn.append((cx + (r - w / 2) * math.cos(a), cy + (r - w / 2) * math.sin(a)))
    return 'M' + 'L'.join(f'{n(x)} {n(y)}' for x, y in out + inn[::-1]) + 'Z'


def hide(x0, y0, x1, y1, bend=1.0):
    """A sheet whose four edges bend inwards, so that its corners become points."""
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    b = bend * 2
    return f'M{n(x0)} {n(y0)}Q{n(mx)} {n(y0 + b)} {n(x1)} {n(y0)}Q{n(x1 - b)} {n(my)} {n(x1)} {n(y1)}Q{n(mx)} {n(y1 - b)} {n(x0)} {n(y1)}Q{n(x0 + b)} {n(my)} {n(x0)} {n(y0)}Z'


def hole(x0, y0, x1, y1): return f'M{n(x0)} {n(y0)}V{n(y1)}H{n(x1)}V{n(y0)}Z'


def frame(*holes): return S(hide(.6, 1.4, 15.4, 14.6, .7) + ''.join(hole(*h) for h in holes))


def star(x, y, r):
    k = r / 3
    return f'M{n(x)} {n(y - r)}Q{n(x + k)} {n(y - k)} {n(x + r)} {n(y)}Q{n(x + k)} {n(y + k)} {n(x)} {n(y + r)}Q{n(x - k)} {n(y + k)} {n(x - r)} {n(y)}Q{n(x - k)} {n(y - k)} {n(x)} {n(y - r)}Z'


def drop(x, y, s): return f'M{n(x)} {n(y - 1.45 * s)}C{n(x + .3 * s)} {n(y - .75 * s)} {n(x + s)} {n(y - .4 * s)} {n(x + s)} {n(y + .2 * s)}A{n(s)} {n(s)} 0 0 1 {n(x - s)} {n(y + .2 * s)}C{n(x - s)} {n(y - .4 * s)} {n(x - .3 * s)} {n(y - .75 * s)} {n(x)} {n(y - 1.45 * s)}Z'


# An arrow into the top right corner: a corner with bent edges, and a shaft that ends in a point
CORNER = 'M15.2 .8Q11.6 1.9 7.8 .9L10.9 3.7L8.3 6.4L9.6 7.7L12.3 5.1L15.1 8.2Q14.1 4.4 15.2 .8Z'


def turned(d, a): return f'<path transform="rotate({a} 8 8)" d="{d}"/>'


IN = (2.6, 3.5, 13.4, 12.5)      # the inside of a frame
MARK = 'M7 5.4Q8 6 9 5.4L8.5 9.9H7.5ZM8 10.9L9.1 12L8 13.1L6.9 12Z'


def fang(x, y, a, size=3.6):
    """The head of an arrow: a point with a back that bends inwards. `a` is where it points to, in degrees."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    def at(u, v): return f'{n(x + u * c - v * s)} {n(y + u * s + v * c)}'
    z = size
    return f'M{at(0, 0)}Q{at(-z * .7, z * .35)} {at(-z * 1.25, z)}Q{at(-z * .72, 0)} {at(-z * 1.25, -z)}Q{at(-z * .7, -z * .35)} {at(0, 0)}Z'


def logo(key, scale=.62):
    """The logo of an agent in its own colours."""
    text = (pathlib.Path(__file__).resolve().parent / 'agents' / f'{key}.svg').read_text(encoding='utf-8')
    m = 8 - 12 * scale
    return f'<g transform="translate({n(m)} {n(m)}) scale({scale})">{text[text.index(">") + 1:text.rindex("</svg>")]}</g>'


GEAR = ('M6.7 .5Q8 1.5 9.3 .5L10 2.7Q11.3 3.7 13.4 3L14.8 5.2Q13.3 6.6 13.3 8T14.8 10.8L13.4 13Q11.3 12.3 10 13.3L9.3 15.5Q8 14.5 6.7 15.5L6 13.3Q4.7 12.3 2.6 13L1.2 10.8Q2.7 9.4 2.7 8T1.2 5.2L2.6 3Q4.7 3.7 6 2.7Z'
        'M8 3.9A4.1 4.1 0 1 0 8 12.1A4.1 4.1 0 1 0 8 3.9Z') + star(8, 8, 3)
BAT = 'M8 5.6L9 4L9.5 6.1Q12 5.4 13.3 2.6Q15.6 6 15.5 10.6Q14.2 9.2 12.6 9.9Q11.6 9.1 10.4 10.5Q8.7 11 8 13.6Q7.3 11 5.6 10.5Q4.4 9.1 3.4 9.9Q1.8 9.2 .5 10.6Q.4 6 2.7 2.6Q4 5.4 6.5 6.1L7 4Z'

GROUPS = [
 ('Window', [
  ('minimize', 'Minimize', S(vein([(2, 8), (14, 8)], 1, 1, 2))),
  ('maximize', 'Maximize', S(hide(2.2, 2.2, 13.8, 13.8, .6) + hole(4, 4, 12, 12))),
  ('restore', 'Restore', S(hide(1.6, 4.6, 11.4, 14.4, .5) + hole(3.3, 6.3, 9.7, 12.7)) + S('M4.4 1.4Q9.7 2.5 14.6 1.4Q13.5 6.6 14.6 11.6L12.6 10.4V3.4H5.8Z')),
  ('close', 'Close', S(vein([(2.4, 2.4), (13.6, 13.6)], .5, .5, 2.4)) + S(vein([(13.6, 2.4), (2.4, 13.6)], .5, .5, 2.4))),
 ]),
 ('List header', [
  ('tree', 'Agent tree', S(vein([(8, 4), (8, 8.4), (3.4, 7), (3.3, 11)], 2, 1.4)) + S(vein([(8, 4), (8, 8.4), (12.6, 7), (12.7, 11)], 2, 1.4)) + S(vein([(8, 4), (8, 11)], 1.7, 1.4)) + S(drop(8, 3.3, 2.2)) + S(drop(3.1, 12.8, 1.9)) + S(drop(8, 12.8, 1.9)) + S(drop(12.9, 12.8, 1.9))),
  ('settings', 'Settings', S(GEAR)),
  ('new-thread', 'New thread', S(vein([(8, 1), (8, 15)], 1.3, 1.3, 2.3)) + S(vein([(1, 8), (15, 8)], 1.3, 1.3, 2.3))),
 ]),
 ('Pane', [
  ('review', 'Review', S('M.4 8Q4 2.9 8 2.9T15.6 8Q12 13.1 8 13.1T.4 8ZM2.9 8Q5.4 11.5 8 11.5T13.1 8Q10.6 4.5 8 4.5T2.9 8Z') + S('M8 3.6Q10 8 8 12.4Q6 8 8 3.6Z')),
  ('split-right', 'Split right', frame((2.6, 3.5, 7.6, 12.5))),
  ('split-down', 'Split down', frame((2.6, 3.5, 13.4, 7.6))),
  ('more', 'More', S(star(2.7, 8, 2.1) + star(8, 8, 2.1) + star(13.3, 8, 2.1))),
  ('close-pane', 'Close pane', frame(IN) + S(vein([(5, 5), (11, 11)], .6, .6, 2)) + S(vein([(11, 5), (5, 11)], .6, .6, 2))),
  ('open-beside', 'Open beside', S(hide(.4, 2.4, 8.6, 13.6, .5) + hole(2.2, 4.3, 6.8, 11.7)) + S(vein([(12.4, 4.6), (12.4, 11.4)], 1.2, 1.2, 2.1)) + S(vein([(9, 8), (15.8, 8)], 1.2, 1.2, 2.1))),
  ('zoom', 'Show only this pane', S(CORNER) + turned(CORNER, 180)),
  ('unzoom', 'Show all panes', f'<g transform="translate(-8 8)">{S(CORNER)}</g><g transform="translate(8 -8)">{turned(CORNER, 180)}</g>'),
 ]),
 ('Thread states', [
  ('working', 'Working', S('M.3 8.9Q2.5 9.1 3.6 7.9L5.9 1.2L9 11L10.7 7.3Q12.6 9.1 15.7 8.5Q13 10.4 11.2 9.7L9 15.4L5.9 6L4.8 9.1Q2.6 10.4 .3 8.9Z')),
  ('needs-you', 'Needs you', S(DROP + MARK)),
  ('idle', 'Idle', S(DROP + 'M8 4.3C7.1 6.3 4 8.1 4 10.3A4 3.9 0 0 0 12 10.3C12 8.1 8.9 6.3 8 4.3Z')),
  ('ended', 'Ended', S('M5.7 .4Q8 1 10.3 .4L13.7 4.6L10.7 15.6Q8 14.9 5.3 15.6L2.3 4.6ZM6.5 2.3L4.3 5L6.7 13.7Q8 13.4 9.3 13.7L11.7 5L9.5 2.3Q8 2.6 6.5 2.3Z')),
  ('new', 'Something new', S(STAR)),
 ]),
 ('Kinds of thread', [
  ('terminal', 'Terminal', frame(IN) + S('M4 5Q6 7.3 9 8Q6 8.7 4 11L5.3 8Z') + S(vein([(8.6, 10.9), (12.4, 10.9)], 1.2, .6, 1.5))),
  ('chat', 'Chat', S('M8.4 .8C12.8 .8 15.6 3.1 15.6 6.2S12.8 11.6 8.4 11.6Q8 11.6 7.6 11.6Q6.4 14.2 2.8 15.6Q4.2 13 3.9 10.5C2.1 9.5 1.2 8 1.2 6.2C1.2 3.1 4 .8 8.4 .8ZM8.4 2.6C5.1 2.6 3 4.1 3 6.2S5.1 9.8 8.4 9.8S13.8 8.3 13.8 6.2S11.7 2.6 8.4 2.6Z')),
  ('subagent', 'Subagent', S(BAT)),
 ]),
 ('Agents', [
  ('claude-code', 'Claude Code', logo('claude-code')), ('codex', 'Codex', logo('codex')), ('antigravity', 'Antigravity', logo('antigravity')),
  ('grok-build', 'Grok Build', logo('grok-build')), ('cursor', 'Cursor', logo('cursor')), ('opencode', 'OpenCode', logo('opencode')),
  ('other-command', 'Other command', S('M1.6 2.4Q5.2 6.6 9.6 8Q5.2 9.4 1.6 13.6L3.9 8Z') + S(vein([(8.6, 13), (15.2, 13)], 2, .5))),
 ]),
 ('Chat', [
  ('send', 'Send', S('M15.6 8L.7 1.4Q3 4 2.8 6.4Q5.6 6 8.4 8Q5.6 10 2.8 9.6Q3 12 .7 14.6Z')),
  ('interrupt', 'Interrupt', S(ring(8, 8, 6.3, 0, 360, 1.5, 1.5)) + S(hide(4.7, 4.7, 11.3, 11.3, .6))),
  ('copy', 'Copy', S('M.8 .8Q6 1.9 11.2 .8L10.6 3.4H2.6V11.4L.8 11.9Q1.9 6.4 .8 .8Z') + S(hide(4.6, 4.6, 15.4, 15.4, .6))),
  ('closed', 'Closed', S('M4.6 2.2Q7.4 6.4 12.4 8Q7.4 9.6 4.6 13.8Q6.3 8 4.6 2.2Z')),
  ('open', 'Open', S('M2.2 4.6Q6.4 7.4 8 12.4Q9.6 7.4 13.8 4.6Q8 6.3 2.2 4.6Z')),
  ('tool-call', 'Tool call', S('M5.2 1.2Q9.2 .3 11.6 2.7L14.9 6.1L12 9L8.9 5.9Q7.5 3.4 5.2 1.2Z') + S('M8.4 6.6L9.9 8.1L3.4 15.2L.9 12.7Z')),
  ('file-edit', 'File edit', S('M15.4 .6Q7.2 1.2 4.4 7.4L3.6 10.6L1 15.2L2.2 15.6L4.9 12Q11.5 12.2 13 6.6L10.4 6.9L14.2 4.2Q15.2 2.4 15.4 .6ZM11.6 3.6L5.3 10.4Q6.6 6 11.6 3.6Z')),
  ('command', 'Command', S('M1.6 2.4Q5.2 6.6 9.6 8Q5.2 9.4 1.6 13.6L3.9 8Z') + S(vein([(8.6, 13), (15.2, 13)], 2, .5))),
  ('web', 'Web', S('M8 .4Q9 1.5 9.7 1.6A6.5 6.5 0 0 1 9.7 14.4Q9 14.5 8 15.6Q7 14.5 6.3 14.4A6.5 6.5 0 0 1 6.3 1.6Q7 1.5 8 .4ZM8 2.8A5.2 5.2 0 1 0 8 13.2A5.2 5.2 0 1 0 8 2.8Z') + S(vein([(8, 1.8), (3.4, 8), (8, 14.2)], .7, .7, 1.3)) + S(vein([(8, 1.8), (12.6, 8), (8, 14.2)], .7, .7, 1.3)) + S(vein([(2, 8), (14, 8)], 1.2, 1.2))),
  ('question', 'Question, approval', S('M3.2 6.6Q2.4 .7 8.2 .6Q13.6 .8 13.4 5.2Q13.1 8.4 9.3 9.5L8.8 11.4H7.1L6.6 7.9Q10.6 7.3 10.5 5.1Q10.3 3.1 8.1 3Q5.6 3.1 5.6 5.4Z') + S(star(8, 13.6, 2.2))),
  ('switch-agent', 'Switch agent', S(vein([(1, 7), (3, 4), (11, 4.6)], .6, 1.8)) + S(fang(15.6, 4.8, 4, 3.6)) + S(vein([(15, 9), (13, 12), (5, 11.4)], .6, 1.8)) + S(fang(.4, 11.2, 184, 3.6))),
 ]),
 ('Review and git', [
  ('branch', 'Branch, worktree', S(vein([(4, 15.6), (4, 3)], .7, 1.9)) + S(vein([(4, 12.4), (4.4, 8.4), (11.6, 10.4), (12, 5)], 1.1, 1.9)) + S(drop(4, 3.3, 2.2)) + S(drop(12, 4.6, 2.2))),
  ('commit', 'Commit', S(vein([(.4, 8.6), (6, 8.6)], 1, 1.8)) + S(vein([(15.6, 8.6), (10, 8.6)], 1, 1.8)) + S(drop(8, 8.6, 3.3))),
  ('push', 'Push', S(vein([(8, 15.6), (8, 6)], .7, 2)) + S(fang(8, 3.4, -90, 4.8)) + S(vein([(1.6, 1.6), (14.4, 1.6)], .4, .4, 2))),
  ('pull-request', 'Pull request', S(vein([(2.9, 15.6), (2.9, 3)], .8, 1.9)) + S(drop(2.9, 3.7, 2.2)) + S(vein([(13.2, 15.4), (13.3, 7), (13.4, 4.2), (10, 4.2)], 1, 1.8, 1.8)) + S(fang(6.6, 4.2, 180, 3.4))),
  ('refresh', 'Refresh', S(ring(8, 8.3, 5.7, -30, -300, 2, .6)) + S(fang(15.2, 7.6, 62, 4))),
 ]),
 ('Dialogs', [
  ('check', 'Check', S('M1.2 8.2Q4.6 9.2 6.1 11.4Q9 5.4 15 2Q9.4 7.6 6.4 14.6Q4.4 10.8 1.2 8.2Z')),
  ('folder', 'Folder', S('M.6 1.8Q3.4 2.9 6.2 2.2L8 4.2Q11.8 4.6 15.4 3.6Q14.3 9 15.4 14.2Q8 12.9 .6 14.2Q1.8 8 .6 1.8ZM2.7 6.3V12H13.3V6.3Z')),
  ('reset', 'Reset', S(vein([(4, 4.6), (16.8, 3.4), (16.8, 13.2), (4.6, 13)], 1.7, 1, 1.9)) + S(fang(.5, 4.7, 180, 3.8))),
  ('chevron-down', 'Chevron down', S('M1.8 4.2Q5.6 6.4 8 9.6Q10.4 6.4 14.2 4.2Q10.4 8 8 13Q5.6 8 1.8 4.2Z')),
  ('chevron-right', 'Chevron right', S('M4.2 1.8Q6.4 5.6 9.6 8Q6.4 10.4 4.2 14.2Q8 10.4 13 8Q8 5.6 4.2 1.8Z')),
 ]),
]
ALL = {k: (name, body) for _, items in GROUPS for k, name, body in items}


def svg(key):
    name, body = ALL[key]
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" fill="currentColor" fill-rule="evenodd"><title>{name}</title>{body}</svg>\n'
