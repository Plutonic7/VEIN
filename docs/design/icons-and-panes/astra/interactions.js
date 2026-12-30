// A tiny split tree is enough to exercise the pane layout without running Vein.
const models = new Map();
const emptyThread = id => ({id,name:'Empty pane',kind:'empty'});
const leaf = id => ({id});
const split = (a,b,share,down = false) => ({a,b,share,down});
const minSize = (node,down) => node.id ? (down ? 160 : 320) :
  (node.down === down ? minSize(node.a,down)+minSize(node.b,down)+6 :
    Math.max(minSize(node.a,down),minSize(node.b,down)));
const limits = (node,n) => [minSize(node.a,node.down), n - 6 - minSize(node.b,node.down)];
const sizeOf = (node,el) => node.down ? el.clientHeight : el.clientWidth;
const bound = (n,min,max) => Math.min(max,Math.max(min,n));
const panes = tree => tree.id ? [tree.id] : [...panes(tree.a),...panes(tree.b)];
const selection = (m,id) => m.data.find(t=>t.id===id) ?? emptyThread(id);
const shown = m => m.zoom ? leaf(m.focus) : m.tree;
const closed = m => m.data.filter(t=>!panes(m.tree).includes(t.id));

function restart(root) {
  const three = root.id === 'three-panes';
  const chat = root.id === 'chat-example';
  const small = root.id === 'small-pane';
  const tree = three ? split(leaf('night'),split(leaf('stops'),leaf('export'),432,true),528)
    : leaf(chat?'stops':'night');
  const m = {
    root, tree, data: threads.map(t=>({...t})), focus: panes(tree)[0],
    list: !small && !chat, small, zoom:false, serial:0, more:null,
    chats:{stops:{ready:true,draft:draftText}, notes:{ready:true,draft:''}}
  };
  models.set(root,m);
  root.classList.toggle('with-list',m.list);
  if(chat) selection(m,'stops').name='Stop list';
  if(small) selection(m,'night').name='Last train';
  if(panes(m.tree).includes('stops')) pauseQuestion(m,'stops');
  else draw(m);
  return m;
}

function tile(m,node,w,h,corner,path) {
  if (node.id) {
    const t = selection(m,node.id);
    const multi = panes(m.tree).length > 1;
    const cls = ['pane',t.state||'',m.focus===node.id?'selected':''].join(' ');
    const view = t.kind==='empty' ? offer(closed(m),!multi) :
      t.kind==='chat' ? conversation(t,m.chats[t.id],h<490 || w<480) : terminal(t,m.small);
    return `<div class="${cls}" data-id="${node.id}" data-path="${path}"
      role="group" aria-label="${escapeText(t.name)}, ${kindWord[t.kind]}">
      ${paneHeader(t,{win:corner,zoomed:m.zoom})}${view}</div>`;
  }
  const down = node.down;
  const n = down?h:w;
  const [lo,hi]=limits(node,n);
  const a = bound(node.share,lo,hi);
  const b = n - a - 6;
  const orientation = down ? 'horizontal' : 'vertical';
  return `<div class="tiles ${down?'down':''}" style="--share:${a}px" data-path="${path}">
    ${tile(m,node.a,down?w:a,down?a:h,corner&&down,path+'a')}
    <div class="separator ${orientation}" role="separator" tabindex="0"
      aria-label="Resize panes" aria-orientation="${orientation}"
      aria-valuenow="${a}" aria-valuemin="${lo}" aria-valuemax="${hi}"><span></span></div>
    ${tile(m,node.b,down?w:b,down?b:h,corner&&!down,path+'b')}</div>`;
}

function rows(m) {
  return m.data.map(t=>listRow(t,{
    active:m.focus===t.id, open:panes(m.tree).includes(t.id), beside:!m.zoom
  })).join('');
}

function draw(m) {
  const w = m.root.clientWidth - (m.list?240:0);
  const h = m.root.clientHeight;
  m.root.innerHTML = (m.list?
    `<div class="sidebar">${listHeader()}<div class="thread-list">${rows(m)}</div></div>`:'')+
    `<div class="stage">${tile(m,shown(m),w,h,true,'')}</div>`;
  layoutControls(m);
  for (const pane of m.root.querySelectorAll('.pane')) {
    const log = pane.querySelector('.messages');
    if (log) log.scrollTop=log.scrollHeight;
    const term = pane.querySelector('.terminal');
    if (term) term.scrollTop=term.scrollHeight;
  }
}

function fitStage(m) {
  if(m.list) return;
  const cramped=m.root.clientWidth<minSize(m.tree,false);
  if(cramped && !m.zoom) {m.zoom=true; m.temporary=true;}
  if(!cramped && m.temporary) {m.zoom=false; m.temporary=false;}
  if(cramped || !m.tree.id || m.root.querySelector('.tiles')) draw(m);
  layoutControls(m);
}
function fitWindows() {
  document.querySelectorAll('.viewport').forEach(viewport=>{
    const paper = viewport.querySelector('.paper');
    const fit = viewport.parentElement.querySelector('.fit');
    const ratio = Math.min(1, viewport.clientWidth / 1240);
    const scale = viewport.dataset.actual ? 1 : ratio;
    fit.hidden = ratio===1;
    fit.textContent = viewport.dataset.actual ? 'Fit window' : 'Actual size';
    paper.firstElementChild.style.transform = scale===1?'':`scale(${scale})`;
    paper.style.width=1240*scale+'px';
    paper.style.height=760*scale+'px';
  });
  const range = byId('pane-width');
  range.max=Math.min(720, Math.max(320,range.parentElement.clientWidth));
  measureWidth();
}
function measureWidth(){
  const size=Number(byId('pane-width').value);
  byId('measure').style.width=size+'px';
  byId('width-label').textContent=size+' pt';
  byId('left-measure').textContent=(size-138)+' pt';
}

function init() {
  examples();
  fitWindows();
  document.querySelectorAll('.demo').forEach(restart);
  window.addEventListener('resize',fitWindows);
  byId('pane-width').addEventListener('input',measureWidth);
}

const paneFor = (m,id=m.focus) => m.root.querySelector(`.pane[data-id="${id}"]`);
const atPath = (m,path) => [...path].reduce((tree,key)=>tree[key],m.tree);
function put(m,path,node) {
  if (!path) m.tree=node;
  else atPath(m,path.slice(0,-1))[path.at(-1)]=node;
}
function setFocus(m,id) {
  const t=selection(m,id);
  if (m.focus===id && !t.news) return;
  m.focus=id;
  t.news=false;
  if (m.zoom) {
    draw(m);
    return;
  }
  for (const el of m.root.querySelectorAll('.pane')) el.classList.toggle('selected',el.dataset.id===id);
  const list=m.root.querySelector('.thread-list');
  if (list) list.innerHTML=rows(m);
}
function focusBody(m) {
  const pane=paneFor(m);
  const el=pane.querySelector('textarea,.empty-pane button') || pane.querySelector('.terminal,.messages') ||
    pane.querySelector('[data-action="more"]');
  el?.focus({preventScroll:true});
}
function availableSpace(m,pane=paneFor(m)) {
  return {right:!m.zoom&&pane.clientWidth>=646,down:!m.zoom&&pane.clientHeight>=326};
}
function layoutControls(m) {
  for(const pane of m.root.querySelectorAll('.pane')) {
    const space=availableSpace(m,pane);
    for(const side of ['right','down']) {
      const ctl=pane.querySelector(`[data-action="split-${side}"]`);
      if (!ctl) continue;
      const text=ctl.getAttribute('aria-label');
      ctl.disabled=!space[side];
      ctl.dataset.tip=space[side]?text:`${text.split(' · ')[0]} · Not enough room`;
    }
  }
}
function insertPane(m,down,id) {
  const pane=paneFor(m);
  if(!availableSpace(m,pane)[down?'down':'right']) return false;
  const size=down?pane.clientHeight:pane.clientWidth;
  const next=id || 'empty'+(++m.serial);
  put(m,pane.dataset.path,split(leaf(m.focus),leaf(next),Math.round((size-6)/2),down));
  m.focus=next;
  draw(m);
  focusBody(m);
  return true;
}
function openThread(m,id,beside=false) {
  const t=selection(m,id);
  t.news=false;
  if(panes(m.tree).includes(id)){
    setFocus(m,id);
    focusBody(m);
    return;
  }
  if (beside && selection(m,m.focus).kind!=='empty') {
    if(insertPane(m,false,id) || insertPane(m,true,id)) return;
  }
  const path=m.zoom ? findPath(m.tree,m.focus) : paneFor(m).dataset.path;
  put(m,path,leaf(id));
  m.focus=id;
  draw(m);
  focusBody(m);
}
function findPath(tree,id) {
  if(tree.id) return '';
  return panes(tree.a).includes(id)?'a'+findPath(tree.a,id):'b'+findPath(tree.b,id);
}
function closePane(m) {
  m.zoom=false;
  m.temporary=false;
  const path=findPath(m.tree,m.focus);
  if(!path) {
    m.focus='empty'+(++m.serial);
    m.tree=leaf(m.focus);
  } else {
    const parent=path.slice(0,-1);
    const rest=atPath(m,parent)[path.endsWith('a')?'b':'a'];
    put(m,parent,rest);
    m.focus=panes(rest)[0];
  }
  fitStage(m);
  draw(m);
  focusBody(m);
}

// Rects in the presentation page can be scaled. All layout math stays in Vein points.
function relativeTo(m,el) {
  const origin=m.root.getBoundingClientRect(), pos=el.getBoundingClientRect();
  const scale=origin.width/m.root.clientWidth;
  return {x:(pos.x-origin.x)/scale, y:(pos.y-origin.y)/scale, w:pos.width/scale,h:pos.height/scale,scale};
}
function slide(m,el,n) {
  const node=atPath(m,el.parentElement.dataset.path);
  const [lo,hi]=limits(node,sizeOf(node,el.parentElement));
  node.share=bound(Math.round(n),lo,hi);
  el.setAttribute('aria-valuenow',node.share);
  el.parentElement.style.setProperty('--share',node.share+'px');
  for (const child of el.parentElement.querySelectorAll('.tiles')) {
    const inner=atPath(m,child.dataset.path);
    const [start,end]=limits(inner,sizeOf(inner,child));
    const bar=child.querySelector(':scope > .separator');
    inner.share=bound(inner.share,start,end);
    child.style.setProperty('--share',inner.share+'px');
    bar.setAttribute('aria-valuenow',inner.share);
    bar.setAttribute('aria-valuemin',start);
    bar.setAttribute('aria-valuemax',end);
  }
  layoutControls(m);
}
function drag(m,event,el) {
  if(event.button!==0) return;
  event.preventDefault();
  el.setPointerCapture(event.pointerId);
  const current=Number(el.getAttribute('aria-valuenow'));
  const down=el.classList.contains('horizontal');
  const coord=down?'clientY':'clientX';
  const start=event[coord];
  const scale=relativeTo(m,el).scale;
  hideTip();
  el.classList.add('dragging');
  document.body.classList.add('resizing');
  document.body.classList.toggle('down',down);
  function move(e) {
    if(e.pointerId===event.pointerId) slide(m,el,current+(e[coord]-start)/scale);
  }
  function finish(e) {
    if(e.pointerId!==event.pointerId) return;
    el.classList.remove('dragging');
    document.body.classList.remove('resizing','down');
    el.removeEventListener('pointermove',move);
    el.removeEventListener('lostpointercapture',finish);
  }
  el.addEventListener('pointermove',move);
  el.addEventListener('lostpointercapture',finish);
}

const popups = new Set();
function dismiss(m,restore=true) {
  if(!m.more) return;
  const {layer,opener}=m.more;
  m.more=null;
  popups.delete(m);
  layer.remove();
  for(const sibling of m.root.children) sibling.inert=false;
  if(opener?.matches('[aria-haspopup]')) opener.setAttribute('aria-expanded','false');
  opener?.classList.remove('latched');
  if(restore&&opener?.isConnected) opener.focus({preventScroll:true});
}
function showLayer(m,content,opener,kind='dialog') {
  hideTip();
  dismiss(m,false);
  const dropdown=kind==='menu';
  const layer=document.createElement('div');
  layer.className='layer'+(dropdown?'':' shade');
  layer.innerHTML=content;
  for(const sibling of m.root.children) sibling.inert=true;
  m.root.append(layer);
  m.more={layer,opener};
  popups.add(m);
  if (dropdown) {
    const box=layer.firstElementChild;
    const pos=relativeTo(m,opener);
    opener.setAttribute('aria-expanded','true');
    opener.classList.add('latched');
    box.style.left=bound(Math.round(pos.x+pos.w-box.offsetWidth),6,m.root.clientWidth-box.offsetWidth-6)+'px';
    const start=Math.round(pos.y+pos.h+8);
    const top=m.small ? start : Math.max(6,Math.min(start,m.root.clientHeight-box.offsetHeight-6));
    box.style.top=top+'px';
  }
  const first=layer.querySelector('[data-action="cancel"],[autofocus]') || layer.querySelector('button:not(:disabled)');
  first?.focus({preventScroll:true});
}
function showMenu(m,opener) {
  const t=selection(m,m.focus);
  showLayer(m,menu(t,{multiple:panes(m.tree).length>1,zoomed:m.zoom,...availableSpace(m)}),opener,'menu');
}
function dialog(title,body,buttons = button('cancel','Close',{className:'plain'})) {
  return `<div class="question-panel" role="dialog" aria-modal="true" aria-label="${escapeText(title)}">
    <h4>${escapeText(title)}</h4>${body}<div class="panel-buttons">${buttons}</div></div>`;
}
function confirmAction(m,action,opener) {
  const t=selection(m,m.focus);
  const q=m.chats[t.id];
  showLayer(m,questionPanel(t,action,q?.queued || 0),opener);
  const confirm=m.more.layer.querySelector('.destructive');
  confirm.disabled=true;
  setTimeout(()=>{confirm.disabled=false;},500);
}

function showPreview(m,action,control) {
  const t=selection(m,m.focus);
  if(action==='settings') {
    const bright=m.root.classList.contains('bright');
    const change=button('contrast',bright?'Use normal gray':'Use brighter gray',{className:'plain'});
    showLayer(m,dialog('Settings','<p>Try the brighter gray text setting in this example.</p>',change+
      button('cancel','Close',{className:'plain'})),control);
  }
  if(action==='agent-tree') {
    const children=m.data.map(row=>`<button type="button" class="open-here" data-action="open-here" data-id="${row.id}">
      ${icon(row.kind)}<span class="cut">${escapeText(row.name)}</span>${status(row)}</button>`).join('');
    showLayer(m,dialog('All agents',`<p>Each thread in this example runs on its own.</p><div class="preview-rows">${children}</div>`),control);
  }
  if(action==='review') {
    const file=t.id==='night'?'src/routes/arrival.ts':t.id==='stops'?'routes/stops.csv':'';
    const branch=t.place.startsWith('vein/')?`${icon('branch')}${escapeText(t.place)} into main`:escapeText(t.place);
    const diff=t.id==='night'?'− return at(day, time)\n+ const nextDay = time < trip.departure\n+ return at(nextDay ? day.add(1) : day, time)':
      '+ NP4,North Pier\n+ ML8,Mill Lane';
    const body=`<div class="preview-branch">${branch}</div>${file?
      `<p>${file}</p><pre class="preview-code">${escapeText(diff)}</pre>`:'<p>No changes to review.</p>'}`;
    showLayer(m,dialog('Review changes',body),control);
  }
  if(action==='new-thread' || action==='switch-agent') {
    const switching=action==='switch-agent';
    const available=Object.keys(agents).filter(a=>!switching||
      (a!==t.agent && a!=='Other command' && a!=='Cursor'));
    const options=available.map(agent=>`<option>${escapeText(agent)}</option>`).join('');
    const prompt=switching?
      `<p>${escapeText(t.agent)} and its background work will end. The new provider gets this conversation with your next message. Approvals don’t carry over.</p>`:
      '<p>This adds a sample terminal to the example.</p>';
    const field=`<label class="preview-input">Agent<select>${options}</select></label>`;
    const actions=button('cancel','Cancel',{className:'plain'})+
      button(switching?'switch':'create',switching?'Switch agent':'New thread',{className:'primary'});
    showLayer(m,dialog(switching?'Switch agent':'New thread',prompt+field,actions),control);
    if(switching) {
      const btn=m.more.layer.querySelector('[data-action="switch"]');
      btn.disabled=true;
      setTimeout(()=>{btn.disabled=false;},500);
    }
  }
}

function drawAnswer(m,action) {
  const id=m.focus, t=selection(m,id), q=m.chats[id];
  if(t.state!=='needs-you' || (!q?.ready && action!=='cancel-allow')) return;
  if(action==='allow' || action==='cancel-allow'){
    q.confirm=action==='allow';
    pauseQuestion(m,id);
    const current=paneFor(m).querySelector('.request-body');
    current.focus({preventScroll:true});
    return;
  }
  if((action==='confirm-allow')!==!!q.confirm) return;
  q.confirm=false;
  q.answer=action==='confirm-allow'?'You allowed this command once.':'You declined this request.';
  t.state='idle';
  draw(m);
  announce(q.answer+' Your draft is back.');
  focusBody(m);
}
function pauseQuestion(m,id) {
  const q=m.chats[id];
  q.ready=false;
  draw(m);
  clearTimeout(q.timer);
  q.timer=setTimeout(()=>{
    if (models.get(m.root)!==m || selection(m,id).state!=='needs-you') return;
    q.ready=true;
    paneFor(m,id)?.querySelectorAll('.answer-buttons button').forEach(el=>{el.disabled=false;});
  },500);
}

function post(m) {
  const t=selection(m,m.focus), q=m.chats[t.id];
  if (!q?.draft?.trim() || !['idle','working'].includes(t.state)) return;
  q.log ??= [];
  if(t.state==='working') {
    q.queued=(q.queued||0)+1;
    announce('Message queued for this example.');
  } else {
    q.log.push({person:true,text:q.draft});
    t.state='working';
    announce('The agent is working in this example.');
  }
  q.draft='';
  draw(m);
  focusBody(m);
}
function endAction(m,action) {
  const t=selection(m,m.focus);
  const q=m.chats[t.id];
  if(action==='confirm-remove-thread'){
    if(t.state!=='ended') return;
    m.data=m.data.filter(a=>a!==t);
    closePane(m);
    announce('Thread removed from the example.');
    return;
  }
  if(action==='confirm-stop-thread') {
    t.state='ended';
    announce('Thread ended in the example.');
  }
  if(action==='confirm-interrupt') {
    t.state='idle';
    q.log ??= [];
    q.log.push({text:'You interrupted the turn.'+(q.queued?' Queued messages were dropped.':'')});
    q.queued=0;
    q.confirm=false;
    announce('Turn interrupted in the example.');
  }
  draw(m);
  focusBody(m);
}
function announce(text) {
  byId('announcer').textContent=text;
}
async function copyMessage(m,control) {
  const text=(control.closest('.reply') || [...paneFor(m).querySelectorAll('.reply')].at(-1))?.querySelector('p')?.textContent;
  if(!text) return;
  try {
    await navigator.clipboard.writeText(text);
    notice(m,'Message copied.');
  } catch {
    notice(m,'Copy is unavailable. Select the message to copy it.');
  }
}
function notice(m,text) {
  announce(text);
  m.root.querySelector('.notice')?.remove();
  const tip=document.createElement('div');
  tip.className='notice';
  tip.textContent=text;
  m.root.append(tip);
  setTimeout(()=>tip.remove(),2200);
}

function perform(m,control) {
  hideTip();
  const a=control.dataset.action;
  const id=m.focus, t=selection(m,id);
  const row=control.closest('[data-id]')?.dataset.id;
  const from=m.more?.opener || control;
  const agent=m.more?.layer.querySelector('select')?.value;
  if(a==='cancel') return dismiss(m);
  if(m.more) dismiss(m,false);
  switch(a) {
    case 'thread': case 'open-here': case 'open-beside':
      return openThread(m,row,a==='open-beside');
    case 'next': return openThread(m,m.data.find(item=>item.state==='needs-you').id);
    case 'split-right': case 'split-down':
      return insertPane(m,a==='split-down');
    case 'zoom-pane': case 'show-panes':
      if(m.temporary) return notice(m,'Widen this example to show all panes.');
      m.zoom=a==='zoom-pane';
      draw(m);
      return focusBody(m);
    case 'close-pane': return closePane(m);
    case 'more': return showMenu(m,control);
    case 'stop-thread': case 'remove-thread': case 'interrupt':
      return confirmAction(m,a,from);
    case 'confirm-stop-thread': case 'confirm-interrupt': case 'confirm-remove-thread':
      return endAction(m,a);
    case 'allow': case 'decline': case 'confirm-allow': case 'cancel-allow':
      return drawAnswer(m,a);
    case 'send': return post(m);
    case 'copy': return copyMessage(m,control);
    case 'contrast':
      m.root.classList.toggle('bright');
      return from.focus({preventScroll:true});
    case 'create': {
      const id='sample'+(++m.serial);
      m.data.unshift({id,name:'New timetable '+m.serial,state:'idle',kind:'terminal',agent,place:'timetable'});
      return openThread(m,id);
    }
    case 'switch':
      if(t.state!=='idle'||!agents[agent]) return;
      t.agent=agent;
      m.chats[id].log??=[];
      m.chats[id].log.push({text:`You switched to ${agent}.`});
      draw(m);
      return focusBody(m);
    default: return showPreview(m,a,from);
  }
}

let tipTimer;
function hideTip() {
  clearTimeout(tipTimer);
  byId('tip').hidden=true;
}
function scheduleTip(owner,keyboard=false) {
  hideTip();
  if(!owner) return;
  tipTimer=setTimeout(()=>{
    if(!owner.isConnected || owner.closest('[inert]')) return;
    const tip=byId('tip');
    tip.textContent=owner.dataset.tip;
    tip.hidden=false;
    const r=owner.getBoundingClientRect();
    tip.style.left=bound(Math.round(r.left+(r.width-tip.offsetWidth)/2),6,window.innerWidth-tip.offsetWidth-6)+'px';
    tip.style.top=(r.bottom+tip.offsetHeight+12<innerHeight?r.bottom+6:Math.max(6,r.top-tip.offsetHeight-6))+'px';
  },keyboard?250:500);
}

function onKeys(m,e) {
  const el=e.target;
  if(m.more){
    const layer=m.more.layer;
    if(e.key==='Escape') {
      e.preventDefault();
      dismiss(m);
      return;
    }
    const list=[...layer.querySelectorAll('button:not(:disabled),select')];
    const menu=layer.querySelector('.menu');
    if(e.key==='Tab'||menu&&['ArrowDown','ArrowUp','Home','End'].includes(e.key)){
      e.preventDefault();
      const i=list.indexOf(el);
      const step=e.shiftKey || e.key==='ArrowUp' ? -1 : 1;
      const next=(i+step+list.length)%list.length;
      list[e.key==='Home'?0:e.key==='End'?list.length-1:next].focus();
    }
    return;
  }
  if(el.matches('.separator')){
    const down=el.classList.contains('horizontal');
    const keys=down?['ArrowUp','ArrowDown']:['ArrowLeft','ArrowRight'];
    if(keys.includes(e.key)||e.key==='Home'||e.key==='End') {
      e.preventDefault();
      const value=Number(el.getAttribute('aria-valuenow'));
      const delta=(e.shiftKey?1:10)*(keys[0]===e.key?-1:1);
      slide(m,el,e.key==='Home'?0:e.key==='End'?1e5:value+delta);
    }
  }
  if(el.matches('textarea') && e.key==='Enter' && !e.shiftKey && !e.isComposing){
    e.preventDefault();
    if(!e.repeat) post(m);
  }
  if(e.repeat && (e.key==='Enter'||e.key===' ')) {
    if(!el.matches('textarea')) e.preventDefault();
    return;
  }
  if(e.key==='Escape') {
    hideTip();
    const interrupt=paneFor(m).querySelector('.composer [data-action="interrupt"]');
    if(interrupt) confirmAction(m,'interrupt',interrupt);
  }
  if(e.ctrlKey && e.shiftKey && !e.altKey){
    const key=e.key.toLowerCase();
    const action={r:'review',d:'split-right',s:'split-down',n:'new-thread',g:'agent-tree'}[key];
    if(key==='w'){
      e.preventDefault();
      if(!e.repeat) closePane(m);
      return;
    }
    if(key==='j' && m.list){
      e.preventDefault();
      const next=m.data.find(t=>t.state==='needs-you');
      if(next) openThread(m,next.id);
      return;
    }
    if(action) {
      const btn=(key==='g'||key==='n'?m.root:paneFor(m)).querySelector(`[data-action="${action}"]`);
      if(!btn) return;
      e.preventDefault();
      if(!btn.disabled) perform(m,btn);
      else notice(m,'Not enough room to split this pane.');
    }
  }
}

function wire(root) {
  root.addEventListener('pointerdown',e=>{
    hideTip();
    const m=models.get(root);
    if(e.target.matches('.separator')) return drag(m,e,e.target);
    if(e.target.matches('.layer')){
      e.preventDefault();
      dismiss(m);
      return;
    }
    const pane=e.target.closest('.pane');
    if(!pane) return;
    const inactive=m.focus!==pane.dataset.id;
    if(inactive){
      setFocus(m,pane.dataset.id);
      if(e.target.closest('.answer-buttons')) {
        pauseQuestion(m,pane.dataset.id);
        e.preventDefault();
      }
    }
  });
  root.addEventListener('mousedown',e=>{
    // The second half of a double click must not hand focus to a new choice.
    if(e.detail>1 && e.target.closest('.answer-buttons,.question-panel')) e.preventDefault();
  });
  root.addEventListener('focusin',e=>{
    const m=models.get(root);
    const pane=e.target.closest('.pane');
    if(pane && e.target.matches(':focus-visible')) setFocus(m,pane.dataset.id);
    if(e.target.matches(':focus-visible')) scheduleTip(e.target.closest('[data-tip]'),true);
  });
  root.addEventListener('focusout',hideTip);
  root.addEventListener('click',e=>{
    const m=models.get(root);
    const ctl=e.target.closest('button[data-action]');
    if(!ctl || ctl.disabled || ctl.closest('[inert]')) return;
    if(e.detail>1 && ctl.closest('.answer-buttons,.question-panel,.menu')) return;
    perform(m,ctl);
  });
  root.addEventListener('keydown',e=>onKeys(models.get(root),e));
  root.addEventListener('input',e=>{
    if(!e.target.matches('textarea')) return;
    const m=models.get(root);
    const q=m.chats[e.target.closest('.pane').dataset.id];
    q.draft=e.target.value;
    e.target.closest('.composer').querySelector('.send').disabled=!q.draft.trim();
    e.target.rows=bound(q.draft.split('\n').length,1,e.target.closest('.pane').clientHeight>300?5:1);
  });
  root.addEventListener('pointerover',e=>{
    const owner=e.target.closest('[data-tip]');
    if(owner && !owner.contains(e.relatedTarget)) scheduleTip(owner);
  });
  root.addEventListener('pointerout',e=>{
    const owner=e.target.closest('[data-tip]');
    if(owner && !owner.contains(e.relatedTarget)) hideTip();
  });
}

function setup() {
  init();
  for(const root of models.keys()) wire(root);
  document.addEventListener('pointerdown',e=>{
    for(const m of popups) if(!m.root.contains(e.target)) dismiss(m,false);
  },true);
  window.addEventListener('scroll',hideTip,true);
  window.addEventListener('blur',hideTip);
  window.addEventListener('resize',()=>{
    for(const m of popups) dismiss(m);
    for(const m of models.values()) fitStage(m);
  });
  byId('pane-width').addEventListener('input',()=>{
    const m=models.get(byId('small-pane'));
    dismiss(m,false);
    fitStage(m);
  });
  for (const button of document.querySelectorAll('.restart')){
    button.addEventListener('click',()=>{
      const root=button.closest('section').querySelector('.demo');
      const m=models.get(root);
      dismiss(m,false);
      if(m.small) {
        byId('pane-width').value=320;
        measureWidth();
      }
      root.classList.remove('bright');
      restart(root);
      announce('Example reset.');
    });
  }
  for (const button of document.querySelectorAll('.fit')){
    button.addEventListener('click',()=>{
      const viewport=button.closest('section').querySelector('.viewport');
      viewport.dataset.actual=viewport.dataset.actual?'':'true';
      fitWindows();
    });
  }
}
setup();
