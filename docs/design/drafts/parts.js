// What the windows in all three drafts say, so that only their design differs. All of it is made up.
const P = {
  busy: `<span class="b">&gt; Find out why the checkout tests fail one time in ten</span>

<span class="g">*</span> Read tests/checkout.spec.ts (214 lines)
<span class="g">*</span> Bash npx playwright test --repeat-each=20
    18 passed, <span class="r">2 failed</span> (41.3s)

  Both failures wait for the price to update after the
  coupon is removed. The test reads it before the second
  request is back.

<span class="g">*</span> Task Look for other tests that read a price too early
    running, 14 tool calls

<span class="y">+ Working...</span> <span class="d">(1m 12s, esc to interrupt)</span>
<i class="cur"></i>`,
  chat: `<div class="you">Orders with many lines are a cent off. Find out why and fix it.</div>
<p class="say">I'll look at how the totals are rounded before I change anything.</p>
<div class="steps">
<button class="step"><i class="ic">&#xE76C;</i><span class="cut">Read src/checkout/totals.ts</span></button>
<button class="step"><i class="ic">&#xE76C;</i><span class="cut">Search src for toFixed</span></button>
<button class="step"><i class="ic">&#xE76C;</i><span class="cut">Run npm test -- totals</span><b class="fail">Failed</b></button>
</div>
<p class="head">What is wrong</p>
<p class="say">Each line is rounded on its own and the sum is rounded again, so an order with many lines can be off by a cent.</p>
<div class="code">const cents = lines.reduce(
  (sum, l) =&gt; sum + l.cents * l.count, 0)</div>
<p class="say">I'd like to clear the old snapshots, because they hold the wrong totals.</p>
<div class="if-after"><p class="done"><i class="ic">&#xE73E;</i> You allowed this once, at 14:02</p>
<div class="steps"><button class="step"><i class="ic">&#xE76C;</i><span class="cut">Run rm -r tests/__snapshots__ &amp;&amp; npm test -- totals -u</span><b class="run if-answered">Running</b></button></div>
<p class="say if-calm">All four tests pass now, and the order with 400 lines adds up.</p></div>`,
  diff: [
    ['h', '', '@@ -1,14 +1,11 @@'],
    ['d', 1, '// Adds up an order.'],
    ['a', 1, '// Adds up an order. Whole cents until the end.'],
    ['', 2, 'export type Line = { cents: number, count: number }'],
    ['', 3, ''],
    ['', 4, 'export function total(lines: Line[]) {'],
    ['d', 5, '  let sum = 0'],
    ['d', 6, '  for (const l of lines) {'],
    ['d', 7, '    sum += Number((l.cents * l.count / 100).toFixed(2))'],
    ['d', 8, '  }'],
    ['d', 9, '  return sum.toFixed(2)'],
    ['a', 5, '  const cents = lines.reduce((sum, l) => sum + l.cents * l.count, 0)'],
    ['a', 6, '  return (cents / 100).toFixed(2)'],
    ['', 7, '}'],
    ['', 8, ''],
    ['', 9, 'export function tax(cents: number, rate: number) {'],
    ['', 10, '  return Math.round(cents * rate)'],
    ['', 11, '}'],
  ].map(([k, n, t]) => `<div class="l ${{ a: 'add', d: 'del', h: 'hunk' }[k] || ''}"><span class="n">${n}</span><span class="s">${{ a: '+', d: '−' }[k] || ''}</span><span>${t.replace(/</g, '&lt;')}</span></div>`).join(''),
}

for (const e of document.querySelectorAll('[data-part]')) e.innerHTML = P[e.dataset.part]

const win = document.querySelector('.win'), stage = document.querySelector('.stage'), frame = document.querySelector('.frame')

function fit() {
  const by = Math.min(1, stage.clientWidth / 1280)
  frame.style.transform = by < 1 ? `scale(${by})` : ''
  stage.style.height = `${832 * by}px`
}
addEventListener('resize', fit)
fit()

function show(scene, now) {
  win.dataset.scene = scene
  win.dataset.now = now
  for (const b of document.querySelectorAll('nav.scenes button')) b.setAttribute('aria-pressed', b.dataset.go === `${scene} ${now}`)
}
for (const b of document.querySelectorAll('nav.scenes button')) b.onclick = () => { const [s, n] = b.dataset.go.split(' '); show(s, n); history.replaceState(null, '', `#${s}-${n}`) }
const [scene, now] = location.hash.slice(1).split('-')
show(scene || 'window', now || 'waits')

win.addEventListener('click', e => {
  const go = e.target.closest('[data-to]')
  if (go) return show(...go.dataset.to.split(' '))
  const pane = e.target.closest('.pane')
  if (!pane) return
  for (const p of pane.closest('.scene').querySelectorAll('.pane, [data-row]')) p.classList.toggle('focus', p === pane || (p.dataset.row && p.dataset.row === pane.dataset.pane))
})
