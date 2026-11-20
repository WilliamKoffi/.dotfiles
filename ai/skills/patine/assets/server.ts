// Serves this playground folder.  bun trash/playground/<ctx>/server.ts
//   PORT=3333                                 port (default 3333)
//   API_PROXY=http://localhost:8000/v1        /api/* → that base (the API usually allows only the app's origin)
//   PUBLIC_DIR=web/public                     fallback for images and fonts, relative to the repo root
// Live: every HTML page reloads when a playground file changes. Open any page with
// ?pilot and every other viewer follows the pages and variants you open (?solo opts out).
// Votes: the floating panel lets every viewer pick variants; picks are shared live, kept in votes.json.
import { readdirSync, statSync, watch } from 'node:fs'

const root = `${import.meta.dir}/../../..`
const proxy = process.env.API_PROXY?.replace(/\/$/, '')
const publicDir = process.env.PUBLIC_DIR ? `${root}/${process.env.PUBLIC_DIR}` : null

// ---- live: one SSE stream per open page ----
const clients = new Set<ReadableStreamDefaultController>()
let pilotUrl: string | null = null // last page the pilot opened; late joiners go there
// Every event also goes to a short log, read by polling where a proxy buffers the stream
// (Cloudflare quick tunnels hold text/event-stream back).
let seq = 0
const recent: { seq: number; msg: object }[] = []
const send = (msg: { type: string }) => {
  if (msg.type !== 'ping') { recent.push({ seq: ++seq, msg }); if (recent.length > 200) recent.shift() }
  const line = new TextEncoder().encode(`data: ${JSON.stringify(msg)}\n\n`)
  for (const c of clients) try { c.enqueue(line) } catch { clients.delete(c) }
}
// Votes: per page, per viewer id → { name, picks }; kept in votes.json so a restart loses nothing.
const VOTES_FILE = `${import.meta.dir}/votes.json`
let votes: Record<string, Record<string, { name: string; picks: string[]; note?: string }>> = {}
try { votes = JSON.parse(await Bun.file(VOTES_FILE).text()) } catch {}

let timer: Timer | undefined
watch(import.meta.dir, { recursive: true }, (_, file) => {
  if (!file || /^(screenshots|server\.|votes\.json)/.test(file)) return
  clearTimeout(timer)
  timer = setTimeout(() => send({ type: 'reload' }), 100)
})
setInterval(() => send({ type: 'ping' }), 15000)

const LIVE = `<script>(() => {
  if (window !== top) return // device preview frame: its parent page reloads and follows the pilot for it
  const p = new URLSearchParams(location.search)
  try { if (p.has('pilot')) sessionStorage.pilot = '1' } catch {}
  const pilot = (() => { try { return sessionStorage.pilot === '1' } catch { return false } })()
  const solo = p.has('solo') // ?solo: look around without following the pilot
  p.delete('pilot')
  const here = location.pathname + (p.toString() ? '?' + p.toString().replace(/=(&|$)/g, '$1') : '')
  if (pilot) fetch('/__nav', { method: 'POST', body: here })
  const es = new EventSource('/__live')
  let lost = false // server restarted: reload once it is back
  es.onerror = () => { lost = true }
  es.onopen = () => { if (lost) location.reload() }
  const handle = (m) => {
    if (m.type === 'reload') location.reload()
    if (m.type === 'nav' && !pilot && !solo && m.url !== here) location.href = m.url
    dispatchEvent(new CustomEvent('playground', { detail: m }))
  }
  let viaStream = false // the server greets each stream at once; a buffering proxy holds that back
  es.onmessage = (e) => { viaStream = true; handle(JSON.parse(e.data)) }
  // Fallback: poll the event log while the stream stays silent.
  let since = null
  const poll = async () => {
    if (!viaStream) try {
      const r = await (await fetch('/__events?since=' + (since ?? -1), { cache: 'no-store' })).json()
      if (since !== null && r.seq < since) return location.reload() // server restarted
      if (since === null) { if (r.pilotUrl) handle({ type: 'nav', url: r.pilotUrl }) } else r.events.forEach(handle)
      since = r.seq
    } catch {}
    setTimeout(poll, 2500)
  }
  setTimeout(poll, 3000)
  if (pilot) document.title = '● ' + document.title
})()</script>`

// Variant pages: the switcher bar (the element holding [data-variants]) floats, is dragged by
// its grip, folds with its button, and keeps position + fold state per browser.
// Its device buttons (mobile 390 px, tablet 820 px, desktop) show the same page in a frame of that width.
const SWITCHER = `<script>(() => {
  // Unit under review: <body data-unit="<selector>"> → every load lands on it, under the fixed header.
  const unit = document.body.dataset.unit
  if (unit && !location.hash) {
    const go = () => { const el = document.querySelector(unit); if (el) scrollTo({ top: el.getBoundingClientRect().top + scrollY - 90, behavior: 'instant' }) }
    document.fonts.ready.then(() => requestAnimationFrame(() => setTimeout(go, 120)))
  }
  const bar = document.querySelector('[data-variants]')?.closest('body > *')
  if (!bar) return
  if (window !== top) { // inside the device frame: the parent holds the panel
    bar.style.display = 'none'
    document.documentElement.style.scrollbarWidth = 'none' // phones and tablets overlay theirs: lay out at the full width
    return
  }
  const KEY = 'playground-switcher'
  let st = {}; try { st = JSON.parse(localStorage[KEY] || '{}') } catch {}
  const save = () => { try { localStorage[KEY] = JSON.stringify(st) } catch {} }
  Object.assign(bar.style, { position: 'fixed', zIndex: 2147483000, width: 'max-content', maxWidth: 'min(760px, calc(100vw - 16px))',
    borderRadius: '14px', boxShadow: '0 12px 32px rgb(0 0 0 / .35)', touchAction: 'none' })
  const head = bar.firstElementChild
  const btn = (txt, label) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = txt; b.title = label; b.setAttribute('aria-label', label)
    Object.assign(b.style, { padding: '2px 8px', borderRadius: '8px', border: '1px solid rgb(255 255 255 / .2)', color: '#fff', font: 'inherit' }); return b }
  const grip = btn('⠿', 'Déplacer la barre'); grip.style.cursor = 'grab'
  const fold = btn('–', 'Replier la barre')
  const home = document.createElement('a'); home.href = '/'; home.textContent = '⌂'; home.title = 'Accueil du playground'
  home.setAttribute('aria-label', 'Accueil du playground')
  Object.assign(home.style, { padding: '2px 8px', borderRadius: '8px', border: '1px solid rgb(255 255 255 / .2)', color: '#fff' })
  // Device preview: the page again, in an iframe at that width, over the page; the choice is kept per browser.
  const DEVICES = {
    mobile: [390, 'Mobile', '<rect x="7" y="2" width="10" height="20" rx="2"/><path d="M11 18h2"/>'],
    tablet: [820, 'Tablette', '<rect x="4" y="2" width="16" height="20" rx="2"/><path d="M11 18h2"/>'],
    desktop: [0, 'Ordinateur', '<rect x="2" y="3" width="20" height="14" rx="2"/><path d="M8 21h8M12 17v4"/>'],
  }
  const devices = document.createElement('span'); Object.assign(devices.style, { display: 'inline-flex', gap: '4px' })
  let stage = null
  const setDevice = (d) => {
    st.device = d
    stage?.remove(); stage = null
    document.documentElement.style.overflow = ''
    const w = DEVICES[d][0]
    if (w) {
      stage = document.createElement('div')
      Object.assign(stage.style, { position: 'fixed', inset: '0', zIndex: 2147482000, background: '#d6d3d1', padding: '16px', overflow: 'auto' })
      const f = document.createElement('iframe'); f.src = location.href; f.title = 'Aperçu ' + DEVICES[d][1] + ', ' + w + ' px'
      Object.assign(f.style, { display: 'block', width: w + 'px', height: '100%', margin: '0 auto', border: '0', borderRadius: '18px', background: '#fff', boxShadow: '0 12px 40px rgb(0 0 0 / .25)' })
      stage.append(f); document.body.append(stage)
      document.documentElement.style.overflow = 'hidden' // the page behind must not scroll under the frame
    }
    for (const b of devices.children) {
      const on = b.dataset.device === d
      b.setAttribute('aria-pressed', String(on))
      Object.assign(b.style, on ? { background: '#fff', color: '#0F0E0D' } : { background: 'transparent', color: '#fff' })
    }
  }
  for (const [d, [w, label, path]] of Object.entries(DEVICES)) {
    const b = btn('', label + (w ? ' (' + w + ' px)' : ''))
    b.dataset.device = d
    b.innerHTML = '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true" style="display:block">' + path + '</svg>'
    b.onclick = () => { setDevice(d); save() }
    devices.append(b)
  }
  head.prepend(grip, home); head.append(devices, fold)
  setDevice(DEVICES[st.device] ? st.device : 'desktop')
  const clamp = () => {
    const r = bar.getBoundingClientRect()
    st.x = Math.min(Math.max(8, st.x ?? innerWidth - r.width - 8), innerWidth - r.width - 8)
    st.y = Math.min(Math.max(8, st.y ?? innerHeight - r.height - 8), innerHeight - r.height - 8)
    bar.style.left = st.x + 'px'; bar.style.top = st.y + 'px'
  }
  const setFold = (on) => {
    st.folded = on; fold.textContent = on ? '+' : '–'; fold.setAttribute('aria-label', on ? 'Déplier la barre' : 'Replier la barre')
    ;[...bar.children].slice(1).forEach((c) => (c.style.display = on ? 'none' : ''))
    head.querySelector('[data-pitch]').style.display = on ? 'none' : ''
    requestAnimationFrame(clamp)
  }
  fold.onclick = () => { setFold(!st.folded); save() }
  grip.onpointerdown = (e) => {
    const r = bar.getBoundingClientRect(), dx = e.clientX - r.left, dy = e.clientY - r.top
    grip.setPointerCapture(e.pointerId); grip.style.cursor = 'grabbing'
    grip.onpointermove = (m) => { st.x = m.clientX - dx; st.y = m.clientY - dy; clamp() }
    grip.onpointerup = () => { grip.onpointermove = null; grip.style.cursor = 'grab'; save() }
  }
  grip.onkeydown = (e) => { // keyboard: arrows move by 24px
    const d = { ArrowLeft: [-24, 0], ArrowRight: [24, 0], ArrowUp: [0, -24], ArrowDown: [0, 24] }[e.key]
    if (d) { e.preventDefault(); st.x += d[0]; st.y += d[1]; clamp(); save() }
  }
  // Votes: each viewer names themself and picks one or more variants; everyone sees every pick, live.
  const keys = typeof VARIANTS === 'object' ? Object.keys(VARIANTS) : []
  if (keys.length) {
    const page = location.pathname
    let me = {}; try { me = JSON.parse(localStorage['playground-voter'] || '{}') } catch {}
    if (!me.id) me.id = Math.random().toString(36).slice(2)
    const keep = () => { try { localStorage['playground-voter'] = JSON.stringify(me) } catch {} }
    keep()
    let all = {}
    const box = document.createElement('div')
    Object.assign(box.style, { display: 'flex', flexWrap: 'wrap', gap: '6px', alignItems: 'center', marginTop: '8px', paddingTop: '8px', borderTop: '1px solid rgb(255 255 255 / .12)' })
    const name = document.createElement('input')
    name.placeholder = 'Votre nom'; name.value = me.name || ''; name.setAttribute('aria-label', 'Votre nom pour le vote')
    Object.assign(name.style, { width: '110px', padding: '2px 8px', borderRadius: '8px', background: 'rgb(255 255 255 / .08)', border: '1px solid rgb(255 255 255 / .2)', color: '#fff', font: 'inherit' })
    const label = document.createElement('span'); label.textContent = 'Mon choix :'
    const chips = document.createElement('span'); chips.style.display = 'contents'
    const why = document.createElement('input') // the reason, shared with the picks
    why.placeholder = 'Pourquoi ? (facultatif)'; why.maxLength = 280; why.setAttribute('aria-label', 'Pourquoi ce choix')
    Object.assign(why.style, { flex: '1 1 220px', padding: '2px 8px', borderRadius: '8px', background: 'rgb(255 255 255 / .08)', border: '1px solid rgb(255 255 255 / .2)', color: '#fff', font: 'inherit' })
    const who = document.createElement('div'); Object.assign(who.style, { width: '100%', color: '#a8a29e', display: 'grid', gap: '2px', maxHeight: '30vh', overflowY: 'auto' })
    box.append(name, label, chips, why, who); bar.append(box)
    const mine = () => (all[me.id] && all[me.id].picks) || []
    const draw = () => {
      chips.replaceChildren(...keys.map((k) => {
        const n = Object.values(all).filter((v) => v.picks.includes(k)).length
        const on = mine().includes(k)
        const b = btn(k.toUpperCase() + (n ? ' · ' + n : ''), 'Choisir ' + VARIANTS[k].name)
        b.setAttribute('aria-pressed', String(on))
        if (on) Object.assign(b.style, { background: '#fff', color: '#0F0E0D', borderColor: '#fff' })
        b.onclick = () => vote(on ? mine().filter((x) => x !== k) : mine().concat(k))
        return b
      }))
      const lines = Object.values(all).filter((v) => v.picks.length).map((v) => {
        const d = document.createElement('div')
        d.textContent = (v.name || 'Anonyme') + ' : ' + v.picks.map((k) => k.toUpperCase()).join(', ') + (v.note ? ' — « ' + v.note + ' »' : '')
        return d
      })
      who.replaceChildren(...(lines.length ? lines : [document.createTextNode('Aucun choix pour l’instant.')]))
      if (document.activeElement !== why && all[me.id]) why.value = all[me.id].note || ''
      requestAnimationFrame(clamp)
    }
    const vote = (picks) => {
      me.name = name.value.trim(); keep()
      const note = why.value.trim()
      all[me.id] = { name: me.name, picks, note }; draw()
      fetch('/__vote', { method: 'POST', body: JSON.stringify({ page, id: me.id, name: me.name, picks, note }) })
    }
    name.onchange = () => { if (mine().length) vote(mine()); else { me.name = name.value.trim(); keep() } }
    why.onchange = () => { if (mine().length) vote(mine()) }
    addEventListener('playground', (e) => { if (e.detail.type === 'votes' && e.detail.page === page) { all = e.detail.votes; draw() } })
    fetch('/__votes?page=' + encodeURIComponent(page)).then((r) => r.json()).then((v) => { all = v; draw() })
  }

  addEventListener('resize', clamp)
  setFold(!!st.folded)
})()</script>`

const withLive = (html: string) => {
  const inject = LIVE + SWITCHER
  return html.includes('</body>') ? html.replace('</body>', `${inject}</body>`) : html + inject
}
const htmlResponse = (html: string) =>
  new Response(withLive(html), { headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' } })

const server = Bun.serve({
  port: Number(process.env.PORT ?? 3333),
  idleTimeout: 0, // keep SSE streams open
  async fetch(req) {
    const url = new URL(req.url)
    if (url.pathname === '/__live') {
      let ctrl: ReadableStreamDefaultController
      return new Response(new ReadableStream({
        start(c) {
          ctrl = c; clients.add(c)
          c.enqueue(new TextEncoder().encode(`data: ${JSON.stringify({ type: 'hello' })}\n\n`))
          if (pilotUrl) c.enqueue(new TextEncoder().encode(`data: ${JSON.stringify({ type: 'nav', url: pilotUrl })}\n\n`))
        },
        cancel() { clients.delete(ctrl) },
      }), { headers: { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' } })
    }
    if (url.pathname === '/__nav' && req.method === 'POST') {
      pilotUrl = await req.text()
      send({ type: 'nav', url: pilotUrl })
      return new Response(null, { status: 204 })
    }
    if (url.pathname === '/__events') {
      const since = Number(url.searchParams.get('since') ?? -1)
      return Response.json({ seq, pilotUrl, events: since < 0 ? [] : recent.filter((e) => e.seq > since).map((e) => e.msg) })
    }
    if (url.pathname === '/__votes') return Response.json(votes[url.searchParams.get('page') ?? ''] ?? {})
    if (url.pathname === '/__vote' && req.method === 'POST') {
      const { page, id, name, picks, note } = await req.json().catch(() => ({}))
      if (typeof page !== 'string' || typeof id !== 'string' || !Array.isArray(picks)) return new Response(null, { status: 400 })
      const pageVotes = (votes[page] ??= {})
      pageVotes[id] = { name: String(name ?? '').slice(0, 40), picks: picks.map(String).slice(0, 20), note: String(note ?? '').slice(0, 280) }
      if (!pageVotes[id].picks.length) delete pageVotes[id]
      await Bun.write(VOTES_FILE, JSON.stringify(votes, null, 2))
      send({ type: 'votes', page, votes: pageVotes })
      return new Response(null, { status: 204 })
    }
    if (proxy && url.pathname.startsWith('/api/')) {
      return fetch(`${proxy}/${url.pathname.slice(5)}${url.search}`, {
        method: req.method,
        headers: { Accept: 'application/json', 'Content-Type': req.headers.get('Content-Type') ?? 'application/json' },
        body: ['GET', 'HEAD'].includes(req.method) ? undefined : await req.text(),
      })
    }
    if (url.pathname === '/') return index()
    const path = decodeURIComponent(url.pathname)
    for (const base of [import.meta.dir, publicDir]) {
      if (!base) continue
      const file = Bun.file(`${base}${path}`)
      if (!(await file.exists())) continue
      if (path.endsWith('.html')) return htmlResponse(await file.text())
      return new Response(file, { headers: { 'Cache-Control': 'no-store' } })
    }
    return new Response('Not Found', { status: 404 })
  },
})

// Index: one link per NN_*.html page, the last edited one marked as current, then the README.
async function index() {
  const pages = readdirSync(import.meta.dir).filter((f) => /^\d\d_.+\.html$/.test(f)).sort()
  const current = pages.reduce((a, b) => (statSync(`${import.meta.dir}/${b}`).mtimeMs > statSync(`${import.meta.dir}/${a}`).mtimeMs ? b : a), pages[0])
  const readme = await Bun.file(`${import.meta.dir}/README.md`).text()
  // `.building` (one line: what is being built) exists while the agent works; the watcher reloads viewers on create/delete.
  const marker = Bun.file(`${import.meta.dir}/.building`)
  const building = (await marker.exists()) ? (await marker.text()).trim() : null
  const banner = building ? `<div role="status" class="mt-6 flex items-center gap-4 rounded-2xl border border-t-line bg-t-surface p-5">
<span class="size-5 shrink-0 animate-spin rounded-full border-2 border-t-line border-t-t-woodDark motion-reduce:animate-none"></span>
<span><strong class="block text-sm">${building.replace(/</g, '&lt;')}</strong><span class="text-xs text-t-muted">En construction — la page s'actualise d'elle-même dès que c'est prêt.</span></span></div>` : ''
  const links = pages.map((f) => f === current
    ? `<a href="/${f}" aria-current="page" class="rounded-full bg-t-ink px-4 py-2 text-t-accentInk font-bold">${f.replace('.html', '')} · en cours</a>`
    : `<a href="/${f}" class="rounded-full border border-t-line px-4 py-2 hover:bg-t-surface">${f.replace('.html', '')}</a>`).join('')
  return htmlResponse(`<!DOCTYPE html><html lang="fr"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Playground thème</title><script src="https://cdn.tailwindcss.com?plugins=typography"></script><script src="theme.js"></script>
<script src="https://cdn.jsdelivr.net/npm/marked@12.0.2/marked.min.js"></script></head>
<body class="min-h-screen"><main class="mx-auto max-w-3xl px-4 py-10">
<nav class="flex flex-wrap gap-2 text-sm" aria-label="Pages">${links}</nav>${banner}
<article data-readme class="prose prose-stone mt-10 max-w-none prose-code:before:content-none prose-code:after:content-none prose-blockquote:not-italic [&_blockquote_p]:before:content-none [&_blockquote_p]:after:content-none"></article></main>
<script>document.querySelector('[data-readme]').innerHTML = marked.parse(${JSON.stringify(readme)})</script></body></html>`)
}

console.log(`Theme playground at http://localhost:${server.port}/  (pilot: add ?pilot to any page)`)
