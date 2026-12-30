// Chromium as the judge of what goes over the wire. One JSON job a line on stdin, one answer a line on stdout:
//   {"pages": {"http://a.test/": {"status": 200, "headers": [["Set-Cookie", "a=1"]], "body": "<p>"}}, "goto": ["http://a.test/"], "eval": "document.cookie",
//    "wait": 100, "options": {newContext's}, "cookies": [addCookies'], "each": true,
//    "reload": true, "then": "script that leaves the page"}
// `{n}` in a body is how often the page was asked for; an `ETag` that comes back in `If-None-Match` gives a 304; a page with
// status 401 and `login` gives 200 to that `Authorization`.
// Every host name leads to the server here, on ports 80 and 443 (any certificate goes). A page not listed is a 404; `*` as the
// path of a listed page stands for every path of its host. `eval` runs after the last page; with `each`, after every one.
// The answer: {"requests": [{url, method, headers: [[name, value]], body}], "cookies": [...], "evals": [...], "errors": [...], "downloads": [names]}
import { createInterface } from 'node:readline'
import { createRequire } from 'node:module'
import { execSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import http from 'node:http'
import https from 'node:https'
import { createHash } from 'node:crypto'
const { chromium } = createRequire('/pw/package.json')('playwright-core')

let pages = {}
let requests = []
function answer(scheme) {
  return (req, res) => {
    const chunks = []
    req.on('data', (c) => chunks.push(c))
    req.on('end', () => {
      const url = `${scheme}://${req.headers.host}${req.url}`
      const headers = []
      for (let i = 0; i < req.rawHeaders.length; i += 2) headers.push([req.rawHeaders[i], req.rawHeaders[i + 1]])
      requests.push({ url, method: req.method, headers, body: Buffer.concat(chunks).toString('latin1') })
      const page = pages[url] ?? pages[url.split('?')[0]] ?? pages[`${scheme}://${req.headers.host}/*`]
      // Straight to the socket: Node refuses headers that a browser has to cope with.
      const out = [...(page?.headers ?? [])]
      if (page && !out.some(([n]) => n.toLowerCase() === 'content-type')) out.unshift(['Content-Type', 'text/html; charset=utf-8'])
      const hits = page ? (page.hits = (page.hits ?? 0) + 1) : 0
      const text = (page?.body ?? '').replace('{n}', hits)
      let status = page ? page.status ?? 200 : 404
      const etag = out.find(([n]) => n.toLowerCase() === 'etag')?.[1]
      if (etag && req.headers['if-none-match'] === etag) status = 304
      if (status === 401 && req.headers.authorization === page.login) status = 200
      const body = req.method === 'HEAD' || status === 304 ? '' : Buffer.from(text)
      if (status !== 304 && status !== 204) out.push(['Content-Length', String(Buffer.byteLength(text))])
      req.socket.write(Buffer.from(`HTTP/1.1 ${status} ${http.STATUS_CODES[status] ?? ''}\r\n${out.map(([n, v]) => `${n}: ${v}\r\n`).join('')}\r\n`, 'latin1'))
      req.socket.write(body)
      res.detachSocket?.(req.socket)
      res.destroy?.()
    })
  }
}
// A WebSocket: noted like the others (`GET ws://…`), opened, closed at once.
function open(scheme) {
  return (req, socket) => {
    const headers = []
    for (let i = 0; i < req.rawHeaders.length; i += 2) headers.push([req.rawHeaders[i], req.rawHeaders[i + 1]])
    requests.push({ url: `${scheme}://${req.headers.host}${req.url}`, method: req.method, headers, body: '' })
    const accept = createHash('sha1').update(req.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')
    const page = pages[`${scheme}://${req.headers.host}${req.url}`]
    const more = (page?.headers ?? []).map(([n, v]) => `${n}: ${v}\r\n`).join('')
    socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n${more}\r\n`)
    socket.on('error', () => {})
    socket.end(Buffer.from([0x88, 2, 3, 0xe8]))
  }
}
execSync('openssl req -x509 -newkey rsa:2048 -nodes -keyout /tmp/k.pem -out /tmp/c.pem -days 2 -subj /CN=oracle 2>/dev/null')
await new Promise((r) => http.createServer(answer('http')).on('upgrade', open('ws')).listen(80, '127.0.0.1', r))
await new Promise((r) => https.createServer({ key: readFileSync('/tmp/k.pem'), cert: readFileSync('/tmp/c.pem') }, answer('https')).on('upgrade', open('wss')).listen(443, '127.0.0.1', r))
const browser = await chromium.launch({ args: ['--host-resolver-rules=MAP * 127.0.0.1', '--allow-running-insecure-content'] })
for await (const line of createInterface({ input: process.stdin })) {
  if (!line.trim()) continue
  const job = JSON.parse(line)
  pages = job.pages ?? {}
  requests = []
  const errors = []
  const evals = []
  const downloads = []
  const context = await browser.newContext({ ignoreHTTPSErrors: true, locale: 'en-US', ...(job.options ?? {}) })
  let cookies = []
  try {
    if (job.cookies) await context.addCookies(job.cookies)
    const page = await context.newPage()
    page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()) })
    page.on('requestfailed', (r) => errors.push(`${r.url()} ${r.failure()?.errorText}`))
    page.on('download', (d) => downloads.push(d.suggestedFilename()))
    for (const url of job.goto ?? []) {
      await page.goto(url, { waitUntil: 'load' }).catch((e) => errors.push(String(e).split('\n')[0]))
      if (job.each && job.eval) evals.push(await page.evaluate(job.eval).catch((e) => String(e)))
    }
    if (job.reload) await page.reload().catch((e) => errors.push(String(e).split('\n')[0]))
    if (job.eval && !job.each) evals.push(await page.evaluate(job.eval).catch((e) => String(e)))
    if (job.wait) await page.waitForTimeout(job.wait)
    if (job.then) {
      await page.evaluate(job.then).catch((e) => errors.push(String(e)))
      await page.waitForTimeout(300)
    }
    cookies = await context.cookies()
  } catch (e) { errors.push(String(e)) }
  await context.close()
  process.stdout.write(JSON.stringify({ requests, cookies, evals, errors, downloads }) + '\n')
}
await browser.close()
process.exit(0)
