"""Makes icons/*.svg, index.html and, with `pictures`, the three pictures. Needs Python, and Microsoft Edge for the pictures:
    python make.py [pictures]
"""
import html, pathlib, subprocess, sys, tempfile
from icons import ALL, GROUPS, svg

HERE = pathlib.Path(__file__).resolve().parent
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
WORDS = {'working': 'Working', 'needs-you': 'Needs you', 'idle': 'Idle', 'ended': 'Ended'}


def i(key, cls=''):
    assert key in ALL, key
    return f'<svg class="i {cls}" aria-hidden="true"><use href="#{key}"/></svg>'


def tool(key, name, cls='', text=''):
    return f'<button class="tool {cls}{" text" if text else ""}" aria-label="{name}" title="{name}">{i(key)}{text}</button>'


# ---- The list

def row(state, title, where, who='claude-code', cls='', kind='', new=False, word=''):
    tag = f'{title}, {word or WORDS[state]}{", new" if new else ""}'
    return (f'<button class="row {cls}{" waits" if state == "needs-you" else ""}{" over" if state == "ended" else ""}" aria-label="{tag}">{i(state, "s-" + state)}'
            f'<span class="words"><span class="t"><span>{title}</span>{i("new") if new else ""}</span>'
            f'<span class="d"><b>{word or WORDS[state]}</b>{"<span>·</span>" + i(kind) if kind else "<span>·</span>"}<span>{where}</span></span></span>'
            f'{i(who, "who") if who else ""}<span class="beside">{i("open-beside")}</span></button>')


def side(rows):
    return (f'<div class="list"><div class="title"><span class="bat">^</span><span class="name">Vein</span>'
            f'{tool("tree", "Show all agents as a tree")}{tool("settings", "Settings")}{tool("new-thread", "New thread")}</div><div class="rows">{"".join(rows)}</div></div>')


# ---- The panes

CORNER = f'<div class="corner"><button aria-label="Minimize">{i("minimize")}</button><button aria-label="Maximize">{i("maximize")}</button><button aria-label="Close the window">{i("close")}</button></div>'


def head(state, name, corner=False, room='wide', close=True, late=False, word=None, tools=None, sign=None):
    """`room`: wide has everything, narrow has only signs, tiny only the menu."""
    word = WORDS[state] if word is None else word
    if tools is None:
        t = []
        if room == 'wide': t = [tool('review', 'Review', text='Review'), tool('split-right', 'Split to the right'), tool('split-down', 'Split downwards')]
        if room == 'narrow': t = [tool('review', 'Review')]
        t.append(tool('more', 'More'))
        if close and room != 'tiny': t.append(tool('close-pane', 'Close pane, thread keeps running'))
        tools = ''.join(t)
    tools = f'<div class="tools{" late" if late else ""}{" few" if room == "narrow" else ""}{" tiny" if room == "tiny" else ""}">{tools}</div>' if tools else ''
    return (f'<div class="head"><div class="plate">{sign or i(state, "s-" + state)}<span class="n">{name}</span>{f"<span class=w>{word}</span>" if word else ""}</div>'
            f'{tools}{CORNER if corner else ""}</div>')


def pane(where, cls, top, body): return f'<section class="pane {cls}" style="{where}">{top}{body}</section>'
def at(x, y, w, h): return f'left:{x}px;top:{y}px;width:{w}px;height:{h}px'
def term(text): return f'<div class="term">{text}</div>'
def win(inner, w=1240, h=760, cls='', extra=''): return f'<div class="win {cls}" {extra} style="width:{w}px;height:{h}px">{inner}</div>'
def btn(label, cls='', sign=''): return f'<button class="btn {cls}">{i(sign) if sign else ""}{label}</button>'


LOGIN = '''<b>&gt; Two login tests fail since the last change. Find out why.</b>

I will run them first.

  <i>npm test -- login</i>
  <u>pass</u>  signs in with a password              <i>41 ms</i>
  <s>fail</s>  signs in again after an hour          <i>38 ms</i>
  <s>fail</s>  signs out in every tab                <i>12 ms</i>
  <u>pass</u>  refuses a wrong password              <i>29 ms</i>

Both use a session that is an hour old. The clock of the
test starts at zero, and <b>session.ts</b> compares it with
the real time, so every session is already over.

  <i>src/session.ts</i>
  <i>41</i>  <s>- if (Date.now() &gt; session.until) return null</s>
  <i>41</i>  <u>+ if (clock.now() &gt; session.until) return null</u>

  <i>npm test -- login</i>
  <u>pass</u>  signs in with a password              <i>40 ms</i>
  <u>pass</u>  signs in again after an hour          <i>37 ms</i>

Now the last one. It opens two tabs, and only one of
them hears that the session is over.

<i>Working, 1 min 12 s</i>

&gt; <em> </em>'''
TOKEN = '''I would like to run this command:

  <b>npm install jose@6 --save-exact</b>

It adds one package, for signing the new tokens.

Go on?
<b>&gt; 1  Yes</b>
  2  Yes, and do not ask again for npm install
  3  No, and say what to do instead'''
DOCS = '''The guide had three links that go nowhere.
I have changed all three, and nothing else.

  <i>docs/start.md</i>      <u>+2</u> <s>-2</s>
  <i>docs/deploy.md</i>     <u>+1</u> <s>-1</s>

<i>Good bye.</i>'''

ROWS = [('working', 'Fix the login tests', 'web-shop'), ('needs-you', 'Token refresh', 'token-refresh'), ('idle', 'Review the docs', 'web-shop'), ('idle', 'Ask about the cache', 'web-shop')]


def one_window():
    rows = [row('working', 'Fix the login tests', 'web-shop', cls='here'), row('working', 'Find the flaky test', 'subagent', '', kind='subagent', cls='deep'),
            row('idle', 'Token refresh', 'token-refresh', new=True), row('idle', 'Ask about the cache', 'web-shop', 'codex', kind='chat'), row('ended', 'Review the docs', 'web-shop')]
    return win(side(rows) + '<div class="panes">' + pane('inset:0', 'focus', head('working', 'Fix the login tests', True, close=False), term(LOGIN)) + '</div>')


def ended_foot():
    return f'<div class="foot">{i("ended", "s-ended")}<p>The program has ended. Its text stays here until you remove the thread.</p>{btn("Remove from the list")}</div>'


def three_window():
    rows = [row('working', 'Fix the login tests', 'web-shop', cls='here'), row('needs-you', 'Token refresh', 'token-refresh'),
            row('ended', 'Review the docs', 'web-shop', cls='open'), row('idle', 'Ask about the cache', 'web-shop', 'codex', kind='chat')]
    return win(side(rows) + '<div class="panes" style="--x:560px">'
               + pane('left:0;top:0;bottom:0;width:var(--x)', 'focus framed', head('working', 'Fix the login tests'), term(LOGIN))
               + pane('left:calc(var(--x) + 6px);top:0;right:0;height:377px', 'wait', head('needs-you', 'Token refresh', True, 'narrow', late=True), term(TOKEN))
               + pane('left:calc(var(--x) + 6px);top:383px;right:0;bottom:0', '', head('ended', 'Review the docs', False, 'narrow', late=True), term(DOCS) + ended_foot())
               + '<div class="split v" style="left:var(--x);top:0;bottom:0"></div><div class="split h" style="left:calc(var(--x) + 6px);right:0;top:377px"></div>'
               + '<div class="size a"></div><div class="size b"></div></div>', extra='id="three"')


# ---- The chat

def call(sign, text, word='', open_=False, rgb='var(--text)'):
    return f'<div class="call">{i("open" if open_ else "closed", "tri")}{i(sign)}<span>{text}</span>{f"<b class=word style=color:{rgb};font-weight:400>{word}</b>" if word else ""}</div>'


def agent(who, name, short=False): return f'<button class="agent" aria-label="Go on with another agent">{i(who)}{"" if short else name}{i("chevron-down", "c")}</button>'


def composer(who, name, hint, typed='', busy=False, short=False, queued=''):
    field = f'<div class="f typed">{typed}<span class="caret"></span></div>' if typed else f'<div class="f">{hint}</div>'
    send = 'Queue' if busy else 'Send'
    b = f'<button class="btn {"main" if typed else "off"}" aria-label="{send}" {"style=padding:0_9px!important" if short else ""}>{i("send")}{"" if short else send}</button>'.replace('0_9px', '0&#32;9px')
    stop = f'<button class="tool" style="width:32px;height:32px" aria-label="Interrupt" title="Interrupt">{i("interrupt")}</button>' if busy else ''
    return f'<div class="compose">{queued}<div class="box{" on" if typed else ""}">{agent(who, name, short)}<span class="bar1"></span>{field}{stop}{b}</div></div>'


ASK = f'''<div class="card"><div class="ask">{i("question")}Run a command?</div>
<div class="what">{i("command")}<span>npm run migrate -- --only sessions</span></div>
<p class="why">Adds the column that the new sessions need. It changes the database of your own computer.</p>
<div class="do">{btn("Allow once", "main", "check")}{btn("Decline")}{btn("Interrupt", "quiet", "interrupt")}</div></div>'''


def chat_ask(w=606, h=640):
    said = f'''<div class="said"><div class="me">Sessions should survive a restart of the server. Keep the change small.</div>
<p>They are kept in memory now. I will give them a table and read it when the server starts.</p>
<div class="calls">{call("command", "npm test -- sessions", open_=True)}<div class="out">12 passed, 0 failed   1.8 s</div>{call("file-edit", "src/session-store.ts")}{call("file-edit", "migrations/014-sessions.sql")}{call("web", "sqlite.org: ALTER TABLE")}</div>
<p>The table is ready. Before the tests can use it, the migration has to run once.</p></div>'''
    return win(pane('inset:0', 'focus wait', head('needs-you', 'Keep the sessions', close=False), f'<div class="talk">{said}<div style="background:var(--main)">{ASK}</div></div>'), w, h, 'part')


def chat_busy(w=606, h=640):
    said = f'''<div class="said"><div class="me">Which parts of the shop read from the cache?</div>
<p>Three: the product list, the search and the price of a basket. Only the price can be out of date, because nothing clears it when a discount ends.</p>
<div class="calls">{call("tool-call", "Search for cache.get in src")}{call("subagent", "Look through the tests of the basket", "Running")}{call("command", "npm test -- basket", "Failed", rgb="var(--red)")}</div>
<p>One test already shows it. I will look at why nobody has seen it fail.</p></div>'''
    queued = f'<div class="queued">{i("ended")}<span>Waits until the agent is done: Leave the search as it is</span></div>'.replace(i('ended'), i('chat'))
    return win(pane('inset:0', 'focus', head('working', 'Ask about the cache', close=False), f'<div class="talk">{said}{composer("codex", "Codex", "", "Then fix only the price", True, queued=queued)}</div>'), w, h, 'part')


# ---- A narrow pane in the corner

SMALL = '''<b>&gt; 1  Yes</b>
  2  No, and say what to do'''


def corner(cls, state, name, body, room='tiny', over='', h=300):
    left = pane('left:0;top:0;bottom:0;width:54px', '', '<div class="head"></div>', '')
    return win('<div class="panes" style="left:0">' + left + pane('left:60px;top:0;width:320px;bottom:0', cls, head(state, name, True, room, word='', tools='' if room == 'none' else None), body) + over + '</div>', 380, h, 'part')


def entry(sign, label, keys='', cls=''): return f'<button class="{cls}">{i(sign)}{label}{f"<kbd>{keys}</kbd>" if keys else ""}</button>'


def menu(style, small=False, first=''):
    off = 'off' if small else ''
    return (f'<div class="menu" style="{style}">{entry("review", "Review", "Ctrl+Shift+R", first)}<hr>{entry("split-right", "Split to the right", "Ctrl+Shift+D", off)}{entry("split-down", "Split downwards", "Ctrl+Shift+S")}'
            f'{entry("zoom", "Show only this pane", "Ctrl+Shift+Z")}{entry("close-pane", "Close pane", "Ctrl+Shift+W")}<hr>{entry("ended", "Stop thread…", cls="red")}</div>')


# ---- States

def states():
    def col(name, *what): return f'<div><span>{name}</span>{"".join(what)}</div>'
    def bar(x): return f'<div class="win part" style="width:auto;height:36px;padding:5px 8px;display:inline-flex;gap:2px;border-radius:4px;color:var(--grey)">{x}</div>'
    keys = '<div class="keys">' + ''.join(col(n, bar(tool('review', 'Review', c, 'Review') + tool('split-right', 'Split to the right', c) + tool('more', 'More', c))) for n, c in
        [('At rest', ''), ('Pointer over it', 'is-hover'), ('Pressed', 'is-down'), ('Focus by keyboard', 'is-focus'), ('Not possible now', 'off')]) + '</div>'
    corners = ''
    for n, k in [('At rest', None), ('Pointer over minimize', 'Minimize'), ('Pointer over close', 'Close the window')]:
        c = CORNER.replace('"Maximize"', '"Restore"').replace('#maximize', '#restore') if k == 'Minimize' else CORNER
        if k: c = c.replace(f'<button aria-label="{k}">', f'<button class="is-hover" aria-label="{k}">')
        corners += col(n, f'<div class="win part" style="width:138px;height:36px">{c.replace("class=corner", "class=corner").replace(chr(34) + "corner" + chr(34), chr(34) + "corner" + chr(34) + " style=margin:0")}</div>')
    rows = [('At rest', row('idle', 'Review the docs', 'web-shop')), ('Pointer over it', row('idle', 'Review the docs', 'web-shop', cls='is-hover')), ('Focus by keyboard', row('idle', 'Review the docs', 'web-shop', cls='is-focus')),
            ('Open in a pane', row('idle', 'Review the docs', 'web-shop', cls='open')), ('Open, with the focus', row('idle', 'Review the docs', 'web-shop', cls='here')), ('Something new', row('idle', 'Review the docs', 'web-shop', new=True)),
            ('Needs you', row('needs-you', 'Token refresh', 'token-refresh')), ('Ended', row('ended', 'Review the docs', 'web-shop'))]
    lists = '<div class="keys" style="grid-template-columns:repeat(4,auto)">' + ''.join(col(n, f'<div class="win part" style="width:239px;height:60px;padding:8px;border-radius:4px">{r}</div>') for n, r in rows) + '</div>'

    def border(state, chips=''):
        x = 216 if state == 'is-drag' else 196
        return win(f'<div class="panes" style="left:0">{pane(at(0, 0, x, 170), "", head("idle", "Token refresh", word="", tools=""), term("<i>&gt;</i>"))}{pane(at(x + 6, 0, 394 - x, 170), "", head("ended", "Review the docs", word="", tools=""), term("<i>Good bye.</i>"))}'
                   f'<div class="split v {state}" style="left:{x}px;top:0;bottom:0"></div>{chips}</div>', 394, 170, 'part')
    chips = '<div class="size shown" style="right:190px;top:100px">46 columns</div><div class="size shown" style="left:234px;top:100px">38 columns</div>'
    borders = f'''<div class="side-by-side">{"".join(f'<div>{w}<p class="cap">{c}</p></div>' for w, c in [
        (border(""), "At rest the gap alone separates two panes."), (border("is-hover"), "Pointer over it: a line shows what will move."),
        (border("is-drag", chips), "While it is dragged, each side says how many columns its terminal gets.")])}</div>'''
    menu_open = win('<div class="panes" style="left:0">' + pane(at(0, 0, 606, 330), 'focus', head('working', 'Fix the login tests', tools=tool('review', 'Review', text='Review') + tool('split-right', 'Split to the right') + tool('split-down', 'Split downwards') + tool('more', 'More', 'is-down') + tool('close-pane', 'Close pane')), term('<i>npm test -- login</i>\n<u>pass</u>  signs in with a password\n<u>pass</u>  signs in again after an hour')) + menu('right:6px;top:40px', first='is-hover') + '</div>', 606, 330, 'part')
    pointed = win('<div class="panes" style="left:0">' + pane(at(0, 0, 606, 330), 'wait is-over', head('needs-you', 'Token refresh', tools=tool('review', 'Review', text='Review') + tool('split-right', 'Split to the right') + tool('split-down', 'Split downwards') + tool('more', 'More') + tool('close-pane', 'Close pane', 'is-hover')), term(TOKEN)) + '<div class="tip" style="right:6px;top:40px">Close pane · thread keeps running</div></div>', 606, 330, 'part')
    zoomed = win('<div class="panes" style="left:0">' + pane(at(0, 0, 606, 230), 'focus', head('working', 'Fix the login tests', tools=tool('zoom', 'Show all three panes', text='1 of 3 panes') + tool('review', 'Review') + tool('more', 'More')), term('<i>npm test -- login</i>\n<u>pass</u>  signs in with a password\n<u>pass</u>  signs in again after an hour')) + '</div>', 606, 230, 'part')
    empty_sign = i('split-right')
    line = lambda s, n, who: f'<button class="line">{i(s, "s-" + s)}<span>{n}</span><small>{WORDS[s]}</small>{i(who, "s-idle")}</button>'
    empty = win('<div class="panes" style="left:0">' + pane(at(0, 0, 606, 230), 'focus', head('idle', 'Empty pane', word='', sign=empty_sign, tools=tool('split-right', 'Split to the right') + tool('split-down', 'Split downwards') + tool('close-pane', 'Close pane')),
                f'<div class="offer">{btn("New thread here", "", "new-thread")}<div class="or">Or open</div><div class="lines">{line("idle", "Ask about the cache", "codex")}{line("ended", "Review the docs", "claude-code")}</div></div>') + '</div>', 606, 230, 'part')
    return f'''<h3>The buttons of a pane</h3>{keys}
<h3>The buttons of the window</h3><div class="keys">{corners}</div>
<h3>The row of a thread</h3>{lists}
<h3>The border between two panes</h3>{borders}
<h3>Menu open, and the pointer over a pane without the focus</h3>
<div class="side-by-side">
<div>{menu_open}<p class="cap">Every button of the pane is in the menu too, with its name and its keys. The entry that stops the program stands alone at the end, and still asks.</p></div>
<div>{pointed}<p class="cap">The buttons come when the pointer does. “Close pane” is a pane with a cross, so that it is not taken for the cross that closes the window.</p></div></div>
<h3>One pane shown alone, and an empty pane</h3>
<div class="side-by-side"><div>{zoomed}<p class="cap">A new idea: one pane fills the space for a while. The button that says “1 of 3 panes” brings the others back.</p></div>
<div>{empty}<p class="cap">An empty pane offers a new thread and the ones that are not open, with the same signs as in the list.</p></div></div>'''


def in_place():
    def line(what, show, say): return f'<tr><th>{what}</th><td><span class="win part" style="width:auto;height:auto;display:inline-flex;background:none;align-items:center;gap:18px;overflow:visible">{show}</span></td><td>{say}</td></tr>'
    bar = lambda *x: f'<span class="bar">{"".join(x)}</span>'
    named = lambda k, n, c='': f'<span style="display:flex;gap:8px;align-items:center" >{i(k, c)}{n}</span>'
    kinds = ''.join(named(k, ALL[k][0]) for k in ('terminal', 'chat', 'subagent'))
    who = lambda ks: ''.join(named(k, ALL[k][0]) for k in ks)
    agents = '<span style="display:grid;grid-template-columns:repeat(4,auto);gap:12px 22px">' + who(('claude-code', 'codex', 'antigravity', 'grok-build', 'cursor', 'opencode', 'other-command')) + '</span>'
    return '<table class="places">' + ''.join([
        line('Window', f'<span style="display:flex;width:138px">{CORNER.replace(chr(34) + "corner" + chr(34), chr(34) + "corner" + chr(34) + " style=margin:0")}</span>', 'At the top right, each 46 by 32.'),
        line('List header', bar(tool('tree', 'Agent tree'), tool('settings', 'Settings'), tool('new-thread', 'New thread')), 'The tree is a vein with drops. The gear keeps a tooth at the top and at the bottom, and the star of the logo.'),
        line('Pane', bar(tool('review', 'Review', text='Review'), tool('split-right', 'Split right'), tool('split-down', 'Split down'), tool('more', 'More'), tool('close-pane', 'Close pane')), 'An eye looks over the changes. The full half of a split is the pane that you get.'),
        line('Thread states', named('working', 'Working', 's-working') + named('needs-you', 'Needs you', 's-needs-you') + named('idle', 'Idle', 's-idle') + named('ended', 'Ended', 's-ended') + named('new', 'New', '').replace('class="i "', 'class="i" style="color:var(--accent)"'), 'A pulse, a full drop, an empty drop, a coffin, and the star of the logo. They differ without colour.'),
        line('Kinds of thread', kinds, 'A bubble with a fang for a chat, and a small bat for a subagent. In the list only for what is not a plain terminal.'),
        line('Agents', agents, 'Their own logos, in their own colours. A command of your own has a prompt.'),
        line('Chat', bar(tool('copy', 'Copy'), tool('interrupt', 'Interrupt')) + btn('Send', 'main', 'send') + named('switch-agent', 'Switch to Codex'), 'The signs of the tool calls are in section 5.'),
        line('Review and git', bar(tool('refresh', 'Refresh')) + named('branch', 'token-refresh') + btn('Commit 3 files', 'main', 'commit') + btn('Push', '', 'push') + btn('Open pull request…', '', 'pull-request'), 'In the bars above and below the changes.'),
        line('Dialogs', btn('Browse…', '', 'folder') + bar(tool('reset', 'Usual size')) + f'<span style="display:flex;gap:9px;align-items:center"><span style="display:grid;place-items:center;width:18px;height:18px;border-radius:3px;background:var(--button);color:#fff">{i("check").replace("class=", "style=width:12px;height:12px class=")}</span>In its own git worktree</span>' + f'<button class="btn">Codex{i("chevron-down").replace("class=", "style=width:12px;height:12px class=")}</button>', 'In the forms and the settings.'),
    ]) + '</table>'


CHANGES = [
 ('Every sign comes from one drawn family, not from the icons of Windows.', 'One font file made from the SVG files, by the script that already makes the logo’s font. <code>draw_sign</code> writes a letter instead of a system symbol. All but the logos of the agents are filled shapes of one colour, as a font needs them.'),
 ('The name of a pane stands on a plate with a slanted end. Only the plate is red, not the whole header.', 'A box and one <code>tri_solid</code> on a canvas. If the edge of that triangle is not smooth enough, the slant becomes a letter of the icon font.'),
 ('One line below each header says how it is: red has the focus, amber waits for you, grey is the rest.', 'The rule that is there today, 2 points high and in another colour. The frame around the focused pane stays, without its top edge.'),
 ('The state stands first in the header, with the same sign as in the list.', '<code>draw_mark</code> with a letter of the icon font, in both places.'),
 ('The working sign is a pulse and does not move.', 'Nothing. A turning sign would make the window draw all the time.'),
 ('The top right pane keeps its buttons away from those of the window: 20 points stay free, and the name and the free space drag the window.', 'The pane that touches the top right corner has 138 points less room. What is not a button is reported to Windows as a title bar.'),
 ('With little room, things leave the header in this order: the word for the state, the word “Review”, both splits, the review, close. “More” always stays and has all of them.', 'A few widths beside <code>shows_tools</code>, and more entries in <code>draw_menu</code>, with signs and keys.'),
 ('A border shows a line under the pointer, and while it is dragged the number of columns on each side.', 'The columns are known from the terminals. The pointer already changes over a border.'),
 ('An ended thread says so at its bottom, with “Remove from the list” beside it.', 'A row below the terminal, which gets that much lower.'),
 ('In the list, the amber bar at the side is gone. A row ends with the logo of its agent. A chat or a subagent has a small sign before its folder.', 'Two more signs in <code>draw_row</code>. The agent is known for every thread. A letter has only one colour, so the logos are pictures: <code>upload_image</code>, made in the size that the window needs.'),
 ('Agent, message and send share one box, with Interrupt as a sign inside it. “Send” is red once there is something to send.', 'A bordered row with a field that has no border of its own.'),
 ('Tool calls show what kind they are.', 'The server has to pass on the kind: a new last field in the protocol, with “other” as its default. Codex, Claude Code and the others name it in different ways.'),
 ('One pane can be shown alone for a while.', 'New: a value for which pane it is, and one shortcut. The other panes keep their places and sizes.'),
]

SCRIPT = '''
// The border in the window with three panes can be dragged.
const three = document.querySelector('#three .panes'), bar = three.querySelector('.split.v'), [a, b] = three.querySelectorAll('.size');
bar.onpointerdown = e => {
  bar.setPointerCapture(e.pointerId); bar.classList.add('is-drag');
  bar.onpointermove = m => {
    const x = Math.round(Math.min(674, Math.max(320, m.clientX - three.getBoundingClientRect().left)));
    three.style.setProperty('--x', x + 'px');
    a.textContent = Math.floor((x - 24) / 8.4) + ' columns'; b.textContent = Math.floor((994 - x - 24) / 8.4) + ' columns';
    a.style.cssText = `right:${1000 - x + 14}px;top:330px`; b.style.cssText = `left:${x + 20}px;top:330px`;
    a.classList.add('shown'); b.classList.add('shown');
  };
  bar.onpointerup = () => { bar.onpointermove = null; bar.classList.remove('is-drag'); a.classList.remove('shown'); b.classList.remove('shown'); };
};'''


def page():
    sprite = '<svg width="0" height="0" style="position:absolute" aria-hidden="true">' + ''.join(f'<symbol id="{k}" viewBox="0 0 16 16">{b}</symbol>' for k, (_, b) in ALL.items()) + '</svg>'
    sets = ''.join(f'<div class="set"><h3>{g}</h3><ul>' + ''.join(f'<li>{i(k)}{i(k, "big")}{n}</li>' for k, n, _ in items) + '</ul></div>' for g, items in GROUPS)
    narrow = f'''<div class="side-by-side" style="gap:50px">
<div>{corner("focus framed", "working", "Fix the login tests", term("<i>npm test -- login</i>&#10;<u>pass</u>  signs in with a password&#10;<u>pass</u>  signs in again&#10;<s>fail</s>  signs out in every tab"))}<p class="cap">With the focus. The name gets shorter, and only “More” stays. The name and the space beside it drag the window.</p></div>
<div>{corner("wait", "needs-you", "Token refresh", term("Run this command?&#10;  <b>npm install jose@6</b>&#10;&#10;" + SMALL), "none")}<p class="cap">It waits, and another pane has the focus. The full drop, the amber plate and the amber line say so without the words, which are in the list.</p></div>
<div>{corner("focus framed", "working", "Fix the login tests", term("<i>npm test -- login</i>&#10;<u>pass</u>  signs in with a password"), over=menu("left:112px;top:40px", True))}<p class="cap">Its menu has what the header has no room for. There is no room for a pane beside this one, so that entry is only shown.</p></div></div>'''
    changes = '<table class="changes"><thead><tr><th>What changes</th><th>What it takes in Blood</th></tr></thead>' + ''.join(f'<tr><td>{a}</td><td>{b}</td></tr>' for a, b in CHANGES) + '</table>'
    return f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=1288"><title>Vein: icons and panes, by Opus</title><link rel="stylesheet" href="page.css"></head>
<body>{sprite}<main>
<h1>Icons and panes for Vein, by Opus</h1>
<h2 style="margin-top:0">The idea</h2>
<p class="idea">The icons are cut like the logo: edges bend inwards and end in points, with a bat, a coffin, an eye and a quill among them, and each agent has its own logo. A thread shows how it is: a pulse works, a full drop needs you, an empty drop rests, and a coffin has ended. The name of each pane stands on a plate, and only the plate of the pane you type in is red, so the rest of the top row stays quiet beside the buttons of the window.</p>
<h2>The icons</h2>
<p>Each at 16 and at 32 points. They are shapes that get thick and thin like the letters of “Vein”, not lines of one width. The logos of the agents have their own colours. Those of Grok Build, Cursor and OpenCode are white on a dark background.</p>
<section id="icons">{sets}</section>
<h3 style="margin-top:44px">Each in its place</h3>{in_place()}
<h2>The window with one pane</h2>
<p>There is one line of controls at the top and nothing above it. The free space between “More” and the buttons of the window drags it, and so does the plate.</p>
<div id="one">{one_window()}</div>
<h2>Three panes</h2>
<p>The left one has the focus, the one at the top right waits, and the one below it has ended. Point at a pane to see its buttons, and drag the border in the middle.</p>
<div id="threes">{three_window()}</div>
<h2>A chat</h2>
<div class="side-by-side"><div>{chat_ask()}<p class="cap">A question stands where you write. “Allow once” is the only full button. Vein never presses it for you.</p></div>
<div>{chat_busy()}<p class="cap">While the agent works, a message waits its turn, and the button says “Queue”. The logo at the left shows who you write to and opens the menu with the other agents.</p></div></div>
<div class="side-by-side" style="margin-top:28px;align-items:center"><div class="win part" style="width:320px;height:61px;flex:none">{composer("claude-code", "Claude Code", "Write to Claude Code", short=True)}</div><p class="cap" style="margin:0">The same box in a pane 320 points wide. The agent and “Send” keep only their signs.</p></div>
<h2>A narrow pane beside the window buttons</h2>
<p>The pane is 320 points wide, and the window takes 138 of them.</p>{narrow}
<h2>States</h2>{states()}
<h2>What changes, and what it takes</h2>{changes}
<h3>Where tabs could go</h3>
<p>A tab would be one more plate behind the first one: same slant, no fill, grey name, with its state in front. They fill the free part of the header from the left, and those that do not fit go into “More”.</p>
<p>These are drawings in a browser. Letters and thin lines will look slightly different in the app, so the icons should be looked at once more in Vein itself at 100, 110 and 125 percent.</p>
</main><script>{SCRIPT}</script></body></html>
'''


def pictures():
    text = page()
    for name, part, w, h in [('window', one_window(), 1240, 760), ('three-panes', three_window(), 1240, 760), ('icons', None, 1320, 0)]:
        start = text[:text.index('<main>')]
        if part is None:
            section = text[text.index('<section id="icons">'):text.index('</section>', text.index('<section id="icons">')) + 10]
            part, h = f'<div style="padding:24px 40px;width:1320px">{section}</div>', ICONS_H
        tmp = HERE / f'.{name}.html'
        tmp.write_text(start + part + '</body></html>', encoding='utf-8')
        try:
            with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
                subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', f'--user-data-dir={d}', f'--window-size={w},{h}',
                                '--virtual-time-budget=3000', f'--screenshot={HERE / (name + ".png")}', tmp.as_uri()], check=True, stderr=subprocess.DEVNULL, timeout=50)
        finally: tmp.unlink()


ICONS_H = 800
if __name__ == '__main__':
    (HERE / 'icons').mkdir(exist_ok=True)
    for old in (HERE / 'icons').glob('*.svg'):
        if old.stem not in ALL: old.unlink()
    for k in ALL: (HERE / 'icons' / f'{k}.svg').write_text(svg(k), encoding='utf-8', newline='\n')
    (HERE / 'index.html').write_text(page(), encoding='utf-8', newline='\n')
    if 'pictures' in sys.argv: pictures()
    print(len(ALL), 'icons')
