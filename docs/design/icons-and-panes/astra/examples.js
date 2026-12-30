'use strict';

// Sample data only. All threads, paths and terminal transcripts are fictional.
const threads = [
  { id: 'night', name: 'Overnight routes', kind: 'terminal', state: 'working', place: 'vein/midnight', agent: 'Claude Code' },
  { id: 'stops', name: 'Update the stops', kind: 'chat', state: 'needs-you', place: 'vein/stops', agent: 'Claude Code' },
  { id: 'fares', name: 'Fare rounding', kind: 'terminal', state: 'idle', place: 'vein/fares', agent: 'Codex', news: true },
  { id: 'notes', name: 'Station names', kind: 'chat', state: 'idle', place: 'timetable', agent: 'OpenCode' },
  { id: 'export', name: 'Export timetable', kind: 'terminal', state: 'ended', place: 'vein/export', agent: 'Claude Code' },
  { id: 'check', name: 'Check the links', kind: 'terminal', state: 'ended', place: 'guide', agent: 'Other command' }
];
const agents = {
  'Claude Code': 'agent-claude-code', 'Codex': 'agent-codex', 'Antigravity': 'agent-antigravity',
  'Grok Build': 'agent-grok-build', 'Cursor': 'agent-cursor', 'OpenCode': 'agent-opencode',
  'Other command': 'agent-command'
};
const stateWord = {
  'working': 'Working', 'needs-you': 'Needs you', 'idle': 'Idle', 'ended': 'Ended', 'unknown': 'Unknown'
};
const kindWord = {terminal: 'Terminal', chat: 'Chat', subagent: 'Subagent', empty: 'Empty pane'};
const thread = id => threads.find(t => t.id === id);
const escapeText = value => String(value).replace(/[&<>"']/g, c => (
  {'&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;'}[c]));
const byId = id => document.getElementById(id);
const icon = (name, size = 16) =>
  name.startsWith('agent-') && name!=='agent-command' && name!=='agent-tree'
    ? `<img class="icon" alt="" src="icons/${name}.svg" width="${size}" height="${size}">`
    : `<svg class="icon" width="${size}" height="${size}" aria-hidden="true"><use href="#i-${name}"/></svg>`;

function button(action, label, {sign, title, className = '', attr = '', size = 16} = {}) {
  const desc = title ?? label;
  return `<button type="button" class="ctl ${className}" data-action="${action}"
    aria-label="${escapeText(desc)}"${title ? ` data-tip="${escapeText(title)}"` : ''} ${attr}>${
      sign ? icon(sign, size) : ''}${escapeText(label)}</button>`;
}
const ib = (action, title, sign = action, cls = '', attr = '') =>
  button(action, '', {sign, title, className: 'ib ' + cls, attr});
const logo = '<span class="brand" role="img" aria-label="Vein"><span aria-hidden="true">^</span>Vein</span>';

function listHeader() {
  return `<div class="list-header"><div class="drag-space">${logo}</div>
    ${ib('agent-tree', 'Agent tree · Ctrl+Shift+G')}
    ${ib('settings', 'Settings · Ctrl+,')}
    ${ib('new-thread', 'New thread · Ctrl+Shift+N')}</div>`;
}

function caption(maximized = false) {
  // The Windows caption targets are drawn here solely to show their placement.
  const win = (sign, label) =>
    `<span data-tip="${label}" role="img" aria-label="${label}">${icon(sign)}</span>`;
  return `<div class="caption">
    ${win('minimize','Minimize')}
    ${maximized ? win('restore','Restore window') : win('maximize','Maximize')}
    ${win('close-window','Close window · threads keep running')}</div>`;
}

function kindMark(kind) {
  return `<span class="bookmark" role="img" aria-label="${kindWord[kind]}">
    <svg aria-hidden="true" class="ribbon" viewBox="0 0 24 32" width="24" height="32">
      <path d="M1 0H23V30.5Q18.75 26 14.5 26L12 28L9.5 26Q5.25 26 1 30.5Z"/>
    </svg>${icon(kind)}</span>`;
}

function status(t) {
  if (!t.state) return '';
  const word = t.state === 'ended' && t.code ? `Ended (${t.code})` : stateWord[t.state];
  return `<span class="status ${t.state}" data-tip="${word}" aria-label="${word}">
    ${icon(t.state)}<span>${word}</span></span>`;
}

function listRow(t, {active = false, open = false, hover = false, beside = true} = {}) {
  const desc = [t.name, kindWord[t.kind], t.agent, stateWord[t.state], t.place, t.news ? 'something new' : '',
    active ? 'focused pane' : open ? 'open' : ''].filter(Boolean).join(', ');
  const canAdd = !active && !open && beside;
  return `<div class="thread-row ${t.state} ${active ? 'selected' : open ? 'is-open' : ''} ${hover ? 'hovered' : ''}" data-id="${t.id}">
    <button type="button" class="thread-link" data-action="thread" aria-label="${escapeText(desc)}"
      ${active ? 'aria-current="true"' : ''}>
      ${kindMark(t.kind)}
      <span class="thread-text">
        <span class="thread-name"><span class="thread-title cut">${escapeText(t.name)}</span>
          ${t.news ? `<span class="news" aria-hidden="true">${icon('new-activity',14)}</span>` : ''}
        </span>
        <span class="detail">${status(t)}<span class="dot" aria-hidden="true">·</span><span class="cut place">${escapeText(t.place)}</span></span>
      </span>
      ${t.agent ? `<span class="row-agent" data-tip="${t.agent}" role="img" aria-label="${t.agent}">${icon(agents[t.agent],16)}</span>` : ''}
    </button>
    ${canAdd ? ib('open-beside', 'Open beside · '+t.name, 'open-beside','beside') : ''}
  </div>`;
}

function paneHeader(t, {win = false, restored = false, keyFocus = '', menuOpen = false, zoomed = false} = {}) {
  const identity = [t.name, kindWord[t.kind], stateWord[t.state], t.agent].filter(Boolean).join(' · ');
  const title = `<div class="identity drag-space" data-tip="${escapeText(identity)}">
      ${kindMark(t.kind)}<span class="pane-title cut">${escapeText(t.name)}</span>${status(t)}</div>`;
  const actions = [
    t.kind !== 'empty' && t.kind !== 'subagent' ?
      button('review', 'Review', {sign:'review', title:'Review changes · Ctrl+Shift+R', className:'review-button'}) : '',
    !zoomed ? ib('split-right','Split right · Ctrl+Shift+D','split-right','split') : '',
    !zoomed ? ib('split-down','Split down · Ctrl+Shift+S','split-down','split') : '',
    zoomed ? ib('show-panes','Show all panes','show-panes','restore-panes') : '',
    ib('more','More','more',menuOpen ? 'latched' : '',`aria-haspopup="menu" aria-expanded="${menuOpen}"`)
  ].join('');
  return `<div class="pane-header">
    <div class="usable"><div class="bar">
      ${title}
      <div class="commands"${keyFocus ? ` data-highlight="${keyFocus}"` : ''}>${actions}</div>
    </div></div>${win ? caption(restored) : ''}
  </div>`;
}

// Tool rows and the message field use the same geometry in all the specimens.
function tool(sign, label, output = '', open = false, extra = '') {
  return `<details class="tool"${open ? ' open' : ''}>
    <summary aria-label="${escapeText(label)}">
      ${icon('expand',14)}${icon('collapse',14)}${icon(sign)}
      <span class="cut">${escapeText(label)}</span>${extra ? `<span class="tool-state">${extra}</span>` : ''}
    </summary>
    <pre>${escapeText(output)}</pre></details>`;
}

function composer(t, draft = '', count = 0) {
  const busy = t.state === 'working';
  const who = t.agent;
  const agent = `<button type="button" class="ctl agent-button" data-action="switch-agent"
      aria-label="${busy ? escapeText(who) + ', working' : 'Switch agent, currently '+escapeText(who)}"
      ${busy ? 'disabled' : `data-tip="Switch agent · ${escapeText(who)}"`}>
      ${icon(agents[who])}<span>${escapeText(who)}</span>${busy ? '' : icon('chevron',14)}</button>`;
  const send = button('send',busy ? 'Queue' : 'Send',{sign:'send',className:'primary send',
    attr:draft.trim() ? '' : 'disabled'});
  const stop = busy ? button('interrupt','Interrupt…',{sign:'interrupt',className:'plain interrupt-btn'}) : '';
  const placeholder = busy ? 'Message when finished' : `Write to ${who}`;
  return `<div class="composer">
    ${count ? `<div class="queued">${count} ${count===1 ? 'message waits' : 'messages wait'} until the turn ends.</div>` : ''}
    <textarea rows="1" aria-label="Message" placeholder="${escapeText(placeholder)}">${escapeText(draft)}</textarea>
    <div class="compose-actions">${agent}<span class="space"></span>${stop}${send}</div>
  </div>`;
}

const commandText = 'timetable rebuild --only stops';
const whyText = 'Replace the local stop index with all 42 stops.';
const draftText = 'Check the first departure from North Pier.';
function approval(t, ready = true, confirm = false) {
  const lock = ready ? '' : 'disabled';
  return `<div class="ask" role="group" aria-label="Approval request">
      <div class="request-body" tabindex="0">
        <h4>${icon('question')}${confirm ? 'Allow this command once?' : `${escapeText(t.agent)} wants to run a command`}</h4>
        <pre>${commandText}</pre>
        <p>${whyText}</p>
      </div>
      <div class="answer-buttons">
        ${confirm ?
          button('confirm-allow','Confirm once',{className:'primary',attr:lock}) +
          '<span class="space"></span>' + button('cancel-allow','Go back',{className:'plain'}) :
          `<button class="ctl ask-stop" type="button" data-action="interrupt" aria-label="Interrupt turn…" data-tip="Interrupt turn…" ${lock}>${icon('interrupt')}<span>Interrupt…</span></button>` +
          '<span class="space"></span>' +
          button('decline','Decline',{className:'plain',attr:lock}) +
          button('allow','Allow once…',{className:'primary',attr:lock})}
      </div></div>`;
}

const person = text => `<div class="person">${escapeText(text)}</div>`;
const reply = text => `<div class="reply"><p>${escapeText(text)}</p>${ib('copy','Copy this message')}</div>`;

function conversation(t, model, compact = false) {
  const waiting = t.state === 'needs-you';
  const busy = t.state === 'working';
  const original = t.id === 'stops';
  const decided = model.answer;
  const dialogue = original ?
    person('Bring the stop list up to date. Keep the old station codes.') +
    (!compact ? reply('I’ll compare the two lists by station code before I rebuild the index.') : '') +
    tool('command', 'Compare stops', '40 unchanged\n2 new\n0 removed') +
    (!compact ? tool('file-edit', 'Update routes/stops.csv', '+ NP4,North Pier\n+ ML8,Mill Lane') : '') +
    reply('North Pier and Mill Lane are new. All 40 existing codes still match.') :
    person('Which stops use both names?') + reply('Only East Market. The old guide calls it Market Street.');
  const log = (model.log || []).map(msg => msg.person ? person(msg.text) : `<p class="decision">${escapeText(msg.text)}</p>`).join('');
  const bottom = t.state === 'ended' ? '<div class="read-only">This conversation has ended.</div>' :
    waiting ? approval(t, model.ready, model.confirm) : composer(t, model.draft || '', model.queued);
  return `<div class="conversation" data-chat="${t.id}">
    <div class="messages" tabindex="0" aria-label="Messages">
      ${dialogue}
      ${decided ? `<p class="decision">${escapeText(decided)}</p>` : ''}${log}
      ${busy ? `<div class="busy-line">${icon('working')}Working</div>` : ''}
    </div>
    ${bottom}
  </div>`;
}

function offer(available, first = false) {
  const pending = available.filter(t=>t.state==='needs-you');
  const ordered = [...pending, ...available.filter(t=>t.state!=='needs-you')];
  const start = first && pending.length ?
    `<div class="next">${icon('needs-you')}${pending.length} ${pending.length===1?'thread needs':'threads need'} you</div>
      ${button('next','Open next',{className:'primary',title:'Open next · Ctrl+Shift+J'})}` :
    button('new-thread','New thread here',{sign:'new-thread',className:'plain'});
  return `<div class="empty-pane">
    ${start}
    ${available.length ? `<div class="closed-threads">${ordered.map(t=>
    `<button class="open-here" type="button" data-action="open-here" data-id="${t.id}">
      ${icon(t.kind)}<span class="cut">${escapeText(t.name)}</span>${status(t)}</button>`).join('')}</div>` : ''}
  </div>`;
}

const menuLabels = {
  'review': ['Review changes','Ctrl+Shift+R'],
  'split-right': ['Split right','Ctrl+Shift+D'],
  'split-down': ['Split down','Ctrl+Shift+S'],
  'zoom-pane': ['Zoom pane',''],
  'show-panes': ['Show all panes',''],
  'copy': ['Copy last answer',''],
  'close-pane': ['Close pane','Ctrl+Shift+W'],
  'stop-thread': ['Stop thread…',''],
  'remove-thread': ['Remove thread…','']
};

function menuRow(action, enabled = true, focus = false) {
  const [name, keys] = menuLabels[action];
  const danger = action === 'stop-thread' || action === 'remove-thread';
  const label = `${name}${!enabled ? ', not enough room' : action === 'close-pane' ? ', the thread stays in the list' : ''}`;
  return `<button type="button" role="menuitem" data-action="${action}"
      class="menu-item ${focus ? 'ring' : ''} ${danger ? 'danger' : ''}"
      aria-label="${label}" ${!enabled ? 'disabled data-tip="Not enough room to split"' : ''}>
      ${icon(action)}<span>${name}</span>${keys?`<kbd>${keys}</kbd>`:''}</button>`;
}

function menu(t, {multiple = true, zoomed = false, right = true, down = true, ring = ''} = {}) {
  const empty = t.kind === 'empty';
  const row = (action, enabled) => menuRow(action,enabled,action===ring);
  return `<div class="menu" role="menu" aria-label="More for ${escapeText(t.name)}">
    <div class="menu-identity">
      <b>${escapeText(t.name)}</b>
      <div>${icon(agents[t.agent] || t.kind,16)}${escapeText(t.agent || kindWord[t.kind])}${status(t)}</div>
    </div>
    ${!empty ? row('review') : ''}
    ${t.kind==='chat' ? row('copy') : ''}
    ${!zoomed ? row('split-right',right)+row('split-down',down) : ''}
    ${multiple ? row(zoomed?'show-panes':'zoom-pane') : ''}
    <hr>${row('close-pane')}
    ${!empty ? row(t.state==='ended'?'remove-thread':'stop-thread') : ''}
  </div>`;
}

function questionPanel(t, action, queued = 0) {
  const name = escapeText(t.name);
  const choices = {
    'interrupt': ['Interrupt this turn?', `The thread stays open. ${queued ? `${queued} queued ${queued===1 ? 'message will be lost.' : 'messages will be lost.'}` : 'The agent will stop its current work.'}`, 'Interrupt', 'Keep working'],
    'stop-thread': [`Stop ${name}?`, 'The program will end. Any work it hasn’t saved will be lost.', 'Stop thread','Keep running'],
    'remove-thread': [`Remove ${name}?`, 'Removing this thread also deletes its worktree, including ignored files. Its branch will stay.', 'Remove thread','Cancel']
  };
  const [title,detail,confirm,cancel] = choices[action];
  return `<div class="question-panel" role="dialog" aria-modal="true" aria-label="${title}">
    <h4>${title}</h4><p>${detail}</p>
    <div class="panel-buttons">
      ${button('cancel',cancel,{className:'plain'})}
      ${button('confirm-'+action,confirm,{className:'destructive'})}
    </div>
  </div>`;
}

// Plain text from an imagined program. Each line is one or more terminal rows.
// Letters between braces are sample foreground colours, never Vein controls.
const transcripts = {
  night: String.raw`{b}> Find out why the last train disappears after midnight.{/}
  Keep the printed times in local time.

  The last stop sorts before the first. I’ll check the
  service date before changing the display.

{g}D:\code\timetable>{/} timetable trace N4

  {b}N4   West Pier to Central{/}
  {m}Stop                   Arrival      Service day{/}
  {m}───────────────────────────────────────────────{/}
   1   West Pier          23:42        Fri
   2   Market Street      23:51        Fri
   3   East Bank          23:58        Fri
   4   North Pier         {e}00:06        Fri{/}
   5   Central            {e}00:14        Fri{/}

  {e}2 stops arrive before departure{/}

{g}D:\code\timetable>{/} timetable diff

  {b}src/routes/arrival.ts{/}
  {m}  48{/}    const day = trip.serviceDate
  {e}− 49    return at(day, time){/}
  {g}+ 49    const nextDay = time < trip.departure{/}
  {g}+ 50    return at(nextDay ? day.add(1) : day, time){/}

  The date now rolls forward when a stop falls on the
  following day. The clock still reads 00:06.

{g}D:\code\timetable>{/} timetable test routes

  {g}pass{/}   First train of the day
  {g}pass{/}   Arrival at midnight
  {g}pass{/}   Transfer across midnight
  {m}run {/}   Weekend service  {cursor}`,
  stops: '',
  fares: String.raw`{g}D:\code\timetable>{/} timetable test fares

  {g}pass{/}   One stop
  {g}pass{/}   Round trip
  {g}pass{/}   Two transfers

  {b}3 passed{/}   {m}0.18s{/}

{g}D:\code\timetable>{/} {cursor}`,
  export: String.raw`{g}D:\code\timetable>{/} timetable export

  {b}Weekday service{/}
  {m}─────────────────────────────{/}
  Routes                     12
  Stops                      40
  Departures                286

  Wrote out/weekday.csv
  {g}All 286 departures verified.{/}

  {m}Finished in 0.42s{/}`,
  check: String.raw`{g}D:\code\guide>{/} guide links

  Checked 69 pages.
  {g}No broken links.{/}`,
  short: String.raw`{g}D:\code\timetable>{/} timetable test

  {g}pass{/}   Last train
  {g}pass{/}   Midnight transfer
  {m}run {/}   Weekend service  {cursor}`,
  unknown: 'Waiting for the server…'
};

function terminal(t, small = false) {
  const raw = (small && t.id==='night' ? transcripts.short : transcripts[t.id]) ?? transcripts.unknown;
  const content = escapeText(t.id.startsWith('sample')?'D:\\code\\timetable> {cursor}':raw)
    .replace(/\{([bmeg])\}/g, '<span class="ansi-$1">')
    .replaceAll('{/}', '</span>')
    .replace('{cursor}', t.state === 'ended' ? '' : '<span class="cursor"></span>');
  return `<pre class="terminal" tabindex="0" aria-label="${escapeText(t.name)}, terminal output">${content}</pre>`;
}

function reviewStrip() {
  return `<div class="review-strip">
    <div class="path">${icon('branch')}vein/midnight <span>into main</span></div>
    ${button('refresh','Refresh',{sign:'refresh'})}
    <div class="commit-msg cut">Handle arrivals after midnight</div>
    ${button('commit','Commit 2 files',{sign:'commit',className:'primary'})}
    ${button('push','Push',{sign:'push',className:'plain'})}
    ${button('pull-request','Open pull request…',{sign:'pull-request',className:'plain'})}
  </div>`;
}

function agentRows(selected) {
  return Object.entries(agents).map(([agent,sign])=>`<div class="agent-option ${selected===agent?'chosen':''}">
    ${icon(sign)}<span>${agent}</span>${selected===agent?icon('check'):''}</div>`).join('');
}
function examples() {
  const night = thread('night'), request = thread('stops'), ended = thread('export');
  const assistant = {id:'helper', name:'Check dates', kind:'subagent', state:'working', place:'Overnight routes'};
  const lost = {id:'lost', name:'Late service', kind:'terminal', state:'unknown', place:'vein/late'};
  const quiet = { ...request, state:'idle' };
  const progress = { ...request, state:'working' };
  const empty = {id:'empty', name:'Empty pane', kind:'empty'};
  byId('in-place').innerHTML = `
    <div class="sample-head">${listHeader()}
      <div class="pane selected">${paneHeader(night, {win:true})}</div>
    </div>
    <div class="sample-body">
      <div class="sampler-list">
        ${listRow(night,{active:true})}
        ${listRow(request,{open:true})}
        ${listRow(thread('fares'),{hover:true})}
        ${listRow(ended)}
        ${listRow(lost)}
        <div class="sampler-end">${button('remove-thread','Remove thread…',{sign:'remove-thread',className:'danger'})}</div>
      </div>
      <div class="sampler-agents">
        <h4>New thread</h4>${agentRows(night.agent)}
        <div class="folder-choice">${icon('folder')}timetable${icon('chevron',14)}</div>
      </div>
      <div class="sampler-chat">
        ${reply('I found two new stops.')}
        ${tool('tool-call','Read stops.csv')}
        ${tool('web','Check published routes')}
        ${tool('file-edit','Edit stops.csv')}
        ${tool('command','Count stops','42 stops',true)}
        <div class="mini-request">${icon('question')}Run the update?
          ${ib('interrupt','Interrupt turn','interrupt')}</div>
        <div class="sample-actions">
          ${button('switch-agent','Switch agent',{sign:'switch-agent'})}
          ${button('send','Send',{sign:'send',className:'primary'})}
        </div>
      </div>
      <div class="sampler-more">
        <div class="pane selected">${paneHeader(assistant,{win:true, restored:true})}</div>
        <div class="sampler-rows">
          ${menuRow('review')}${menuRow('zoom-pane')}${menuRow('close-pane')}${menuRow('stop-thread')}
        </div>
        <div class="sampler-rows">
          ${menuRow('show-panes')}
          <div class="menu-item">${icon('empty')}Empty pane</div>
          <div class="menu-item">${icon('reset')}Restore defaults</div>
        </div>
      </div>
    </div>
    ${reviewStrip()}`;
  byId('in-place').querySelector('.reply').classList.add('hovered');

  byId('hover-example').innerHTML = `<div class="list-crop">
    ${listRow(thread('notes'),{hover:true})}<span class="tip-sample">Open beside · Station names</span>
    </div>`;
  byId('focus-example').innerHTML = `<div class="pane selected">
    ${paneHeader(night,{keyFocus:'split-down'})}${terminal(night,true)}</div>`;
  byId('drag-example').innerHTML = `<div class="drag-crop">
    <div class="pane selected">${paneHeader(night)}${terminal(night,true)}</div>
    <div class="separator horizontal dragging"><span></span></div>
    <div class="pane">${paneHeader(ended)}<pre class="terminal">  Wrote out/weekday.csv
  <span class="ansi-g">All 286 departures verified.</span>

  <span class="ansi-m">Finished in 0.42s</span></pre></div>
  </div>`;
  byId('menu-example').innerHTML = `<div class="pane selected">
    ${paneHeader(night,{menuOpen:true})}${terminal(night,true)}</div>
    ${menu(night,{right:false,ring:'zoom-pane'})}`;
  byId('empty-example').innerHTML = `<div class="pane selected">${paneHeader(empty)}
    ${offer([request,thread('fares'),thread('notes')])}</div>`;
  byId('stop-example').innerHTML = `<div class="pane">
    ${paneHeader(night)}${terminal(night,true)}</div>
    <div class="shade">${questionPanel(night,'stop-thread')}</div>`;
  byId('stop-example').querySelector('.plain').classList.add('ring');
  byId('ready-example').innerHTML = composer(quiet, draftText);
  byId('busy-example').innerHTML = composer(progress, 'Verify the last train too.', 1);
  for (const el of document.querySelectorAll('.samples, .example, .strip')) {
    // Frozen illustrations. Expose the text and the icon names, with no dead tab stops.
    el.querySelectorAll('button, summary, textarea, [tabindex]').forEach(item=>{
      item.tabIndex = -1;
      item.setAttribute('aria-disabled','true');
      if (item.matches('textarea')) item.readOnly = true;
    });
  }
}
