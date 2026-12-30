// Run by playwright in the oracle's image: the globals of each kind of worker.
import { createServer } from 'node:http';
import { chromium } from '/pw/node_modules/playwright-core/index.mjs';
const probe = `(() => {
  const flag = (o, k) => { const d = Object.getOwnPropertyDescriptor(o, k); let t = 'value' in d ? (typeof d.value === 'function' ? 'f' + d.value.length : 'v') : (d.set ? 'a' : 'g'); return t + (d.enumerable ? '' : '-') + (d.configurable ? '' : '!') };
  const own = (o) => Object.fromEntries(Reflect.ownKeys(o).filter(k => typeof k === 'string').map(k => [k, flag(o, k)]));
  const chain = []; for (let p = Object.getPrototypeOf(self); p; p = Object.getPrototypeOf(p)) chain.push([Object.prototype.toString.call(p), p.constructor.name, own(p)]);
  const classes = {}; for (const k of Object.getOwnPropertyNames(self)) { const v = self[k]; if (typeof v === 'function' && v.prototype) classes[k] = { parent: Object.getPrototypeOf(v).name || '', proto: own(v.prototype), statics: own(v) } }
  return { own: own(self), chain, classes };
})()`;
const server = createServer((q, r) => {
  const js = { 'Content-Type': 'text/javascript', 'Service-Worker-Allowed': '/' };
  if (q.url === '/d.js') { r.writeHead(200, js); r.end('postMessage(' + probe + ')'); }
  else if (q.url === '/s.js') { r.writeHead(200, js); r.end('onconnect = (e) => e.ports[0].postMessage(' + probe + ')'); }
  else if (q.url === '/sw.js') { r.writeHead(200, js); r.end('const found = ' + probe + '; onmessage = (e) => e.source.postMessage(found)'); }
  else { r.writeHead(200, { 'Content-Type': 'text/html' }); r.end('<!doctype html>'); }
}).listen(5200);
const browser = await chromium.launch();
const page = await browser.newPage();
await page.goto('http://localhost:5200/');
const out = await page.evaluate(async (probe) => {
  const window_ = eval(probe);
  const d = new Worker('/d.js'); const dedicated = await new Promise((r) => { d.onmessage = (e) => r(e.data); });
  const s = new SharedWorker('/s.js'); const shared = await new Promise((r) => { s.port.onmessage = (e) => r(e.data); });
  const reg = await navigator.serviceWorker.register('/sw.js');
  const sw = reg.installing || reg.waiting || reg.active;
  const service = await new Promise((r) => { navigator.serviceWorker.onmessage = (e) => r(e.data); sw.postMessage(1); });
  return { window: window_, dedicated, shared, service };
}, probe);
console.log(JSON.stringify(out));
await browser.close(); server.close();
