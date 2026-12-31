// The shop that both kinds of specs test. FAULT=1…27 plants a mistake in its pages: both kinds have to find it.
import { createHash } from 'node:crypto';
import { createServer } from 'node:http';

const fault = Number(process.env.FAULT ?? 0), shops = new Map();
let lastShop = 0, lastOrder = 0;
const page = body => `<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width"><title>Orders</title>
<style>body{font:16px sans-serif;margin:24px}form{display:grid;gap:8px;max-width:320px}li{margin:4px 0}@media(max-width:600px){.wide{display:none}}</style>${body}`;
const orders = page(`
<h1>Orders</h1><nav class=wide aria-label=Sections><a href="/help">Help</a></nav>
<form>
  <label>Customer <input name=customer></label>
  <label>Kind <select name=kind><option value=tea>Tea</option><option value=coffee>Coffee</option></select></label>
  <label><input type=checkbox name=gift> A gift</label>
  <button disabled>Save</button>
</form>
<p role=status></p>
<label>Search <input type=search></label>
<ul aria-label=Orders></ul>
<script>
const shop = new URLSearchParams(location.search).get('shop'), api = '/api/shops/' + shop + '/orders', list = document.querySelector('ul'), form = document.forms[0], say = text => { document.querySelector('[role=status]').textContent = text; };
let all = [];
function show() {
  const word = document.querySelector('[type=search]').value.toLowerCase();
  list.replaceChildren(...all.filter(order => order.customer.toLowerCase().includes(word)).map(order => {
    const row = document.createElement('li'), link = document.createElement('a'), remove = document.createElement('button');
    link.href = '/orders/' + ${fault === 4 ? '(order.id + 1)' : 'order.id'} + '?shop=' + shop;
    link.textContent = order.customer;
    remove.textContent = 'Remove ' + order.customer;
    remove.onclick = async () => { if (!confirm('Remove the order of ' + order.customer + '?')${fault === 3 ? ' && false' : ''}) return; await fetch(api + '/' + order.id, { method: 'DELETE' }); };
    row.append(link, ', ' + order.kind + (order.gift ? ', a gift ' : ' '), remove);
    return row;
  }));
}
async function load() { all = await (await fetch(api)).json(); show(); }
// The page listens before it asks for the list: an order that is saved in between isn't missed. The list comes late, as from a slow server.
const changes = new EventSource(api + '/events');
changes.onmessage = load;
changes.onopen = () => setTimeout(load, 300);
document.querySelector('[type=search]').oninput = show;
form.oninput = () => { form.elements[3].disabled = !form.customer.value; };
form.onsubmit = async event => {
  event.preventDefault();${fault === 23 ? "\n  say('Saved the order of ' + form.customer.value);" : ''}
  const answer = await fetch(api, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ customer: form.customer.value, kind: form.kind.value, gift: form.gift.checked }) });
  say(answer.ok ? 'Saved the order of ' + form.customer.value : 'The order was not saved');
  if (answer.ok) { form.reset(); form.oninput(); }
};
</script>`);

const desk = page(`
<h1>Desk</h1>
<button>Import orders</button><input type=file multiple hidden> <a download>Export orders</a>
<p role=status></p>
<table aria-label=Orders><tbody></tbody></table>
<section aria-label=Till><button>Count</button> <span data-testid=till></span></section>
<script>
const shop = new URLSearchParams(location.search).get('shop'), api = '/api/shops/' + shop + '/orders', [choose, count] = document.querySelectorAll('button'), files = document.querySelector('[type=file]');
const show = text => { document.querySelector('[data-testid=till]').textContent = text; };
async function load() {
  const all = await (await fetch(api)).json();
  all.sort((a, b) => ${fault === 8 ? 'b.id - a.id' : 'a.customer < b.customer ? -1 : 1'});
  document.querySelector('tbody').replaceChildren(...all.map(order => { const row = document.createElement('tr'); for (const text of [order.customer, order.kind]) row.insertCell().textContent = text; return row; }));
}
load();
document.querySelector('a').href = '/api/shops/' + shop + '/export';
choose.onclick = () => files.click();
files.onchange = async () => {
  const names = (await Promise.all([...files.files].map(file => file.text()))).join('').split('\\n').filter(Boolean)${fault === 6 ? '.slice(0, -1)' : ''};
  for (const customer of names) await fetch(api, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ customer, kind: 'tea' }) });
  document.querySelector('[role=status]').textContent = 'Imported ' + names.length + ' orders';
  load();
};
let socket;
function connect() {
  socket = new WebSocket('ws://' + location.host + '/till?shop=' + shop);
  socket.onopen = () => show('open');
  socket.onmessage = event => show(event.data);
  socket.onclose = event => { show('closed (' + event.code + ')'); ${fault === 11 ? '' : `${fault === 24 ? 'new WebSocket(socket.url);' : ''} setTimeout(connect, 300);`} };
}
connect();
count.onclick = () => { show('${fault === 25 ? '0 orders' : 'counting'}'); socket.send('count'); };
</script>`);

const counter = page(`
<h1>Counter</h1>
<p data-testid=hours></p>
<button>Brew</button> <span role=timer>No tea</span>
<p><label><input type=checkbox${fault === 20 ? '' : ' checked'}> The sign is out</label> <label>Note <input name=note></label> <button>Close</button></p>
<p role=status></p>
<style>.shelf{position:relative;width:300px;height:120px;background:#eee}.jar{position:absolute;top:20px;width:${fault === 18 ? 41.4 : 40.4}px;height:30px;border:0;padding:0;box-sizing:border-box;user-select:none}[role=menu]{position:fixed}</style>
<section aria-label=Shelf class=shelf><button class=jar style="left:10px">Mint</button><button class=jar style="left:60px">Rose</button></section>
<div role=menu hidden><button role=menuitem></button></div>
<script>
const shop = new URLSearchParams(location.search).get('shop'), [brew, close, ...jars] = document.querySelectorAll('button:not([role])'), shelf = document.querySelector('.shelf'), menu = document.querySelector('[role=menu]');
const say = text => { document.querySelector('[role=status]').textContent = text; };
const hours = ${fault === 13 ? 17 : 18} - new Date().getHours();
document.querySelector('[data-testid=hours]').textContent = ${fault === 21 ? 'true' : 'hours > 0'} ? 'Open for ' + hours + ' hours' : 'Closed for today';
brew.onclick = () => {
  const ready = Date.now() + ${fault === 12 ? 4 : 3} * 60_000, timer = document.querySelector('[role=timer]');
  const show = () => { const left = Math.ceil((ready - Date.now()) / 60_000); timer.textContent = left > 0 ? left + ' minutes' : 'Ready'; if (left <= 0) clearInterval(ticks); }, ticks = setInterval(show, 1000);
  show();
};
// A letter that comes after a pause begins a draft.
let last = -Infinity, drafts = 0;
document.querySelector('[name=note]').oninput = event => { if (event.timeStamp - last > 50) say(++drafts + ' drafts'); last = event.timeStamp; };
close.onclick = async () => { for (let i = 0; i < ${fault === 19 ? 2 : 1}; i++) await fetch('/api/shops/' + shop + '/counter', { method: 'POST', body: 'closed' }); say('Closed'); };
const at = event => { const box = shelf.getBoundingClientRect(); return Math.round(event.clientX - box.left) + ', ' + Math.round(event.clientY - box.top); };
shelf.onclick = event => { if (event.target === shelf) say((event.pointerType === 'touch' ? 'Touched' : 'Marked') + ' at ' + at(event)); };
for (const jar of jars) {
  let from, down;
  jar.setAttribute('aria-pressed', 'false');
  jar.onclick = event => {
    if (event.timeStamp - down > 300) return say(jar.textContent + ' was held');
    if (!${fault === 15 ? 'false' : '(event.ctrlKey || event.metaKey)'}) for (const other of jars) other.setAttribute('aria-pressed', 'false');
    jar.setAttribute('aria-pressed', 'true');
  };
  jar.oncontextmenu = event => { event.preventDefault(); menu.firstChild.textContent = 'Take down ' + ${fault === 14 ? "'the jar'" : 'jar.textContent'}; menu.style.left = event.clientX + 'px'; menu.style.top = event.clientY + 'px'; menu.hidden = false; };
  jar.onpointerdown = event => { down = event.timeStamp; from = { x: event.clientX, left: jar.offsetLeft, moves: 0 }; jar.setPointerCapture(event.pointerId); };
  // It takes one move to lift a jar; those after that carry it.
  jar.onpointermove = event => { if (from && from.moves++ > ${fault === 16 ? 3 : 0}) jar.style.left = from.left + event.clientX - from.x + 'px'; };
  jar.onpointerup = () => { from = undefined; };
}
</script>`);

// Mistake 27 is several: one for each of the office's tests, and one at the till.
const isWrong = fault === 27;
const office = page(`
<style>.paper{display:none}@media ${isWrong ? 'speech' : 'print'}{.paper{display:block}}.sheet{height:${isWrong ? 20 : 1200}px}</style>
<h1>${isWrong ? 'Bureau' : 'Office'}</h1>
<p><label>Letter <input name=letter></label> <button>Send</button> <a href="/help"${isWrong ? ` onclick="window.open('/help')"` : ''}>Help</a></p>
<p role=status></p>
<p data-testid=greeting></p><p data-testid=helper></p>
<p class=paper>Thank you for your order</p>
<section class=sheet><img src="/sign.svg" alt="Open"></section>
<script>
const letter = document.querySelector('[name=letter]'), say = text => { document.querySelector('[role=status]').textContent = text; };
let isSent = true;
letter.oninput = () => { isSent = false; };
addEventListener('beforeunload', event => { if (!isSent${isWrong ? ' && false' : ''}) event.preventDefault(); });
document.querySelector('button').onclick = () => {
  if (!(letter.value${isWrong ? ' && false' : ''}) && !confirm('Send an empty letter?')) return;
  isSent = true;
  say('Sent ' + letter.value.length + ' letters');
};
fetch('/greeting').then(answer => answer.text()).then(text => { document.querySelector('[data-testid=greeting]').textContent = 'Greeted by ' + text; });
navigator.serviceWorker.register('/helper.js').then(async helper => { if (helper) await navigator.serviceWorker.ready; document.querySelector('[data-testid=helper]').textContent = helper ? 'A helper is here' : 'No helper'; });
</script>`);
const helper = `addEventListener('fetch', event => { if (event.request.url.endsWith('/greeting')) event.respondWith(new Response('${isWrong ? 'nobody' : 'the helper'}')); });`;

const body = async request => { let text = ''; for await (const chunk of request) text += chunk; return text ? JSON.parse(text) : {}; };
const tell = shop => { if (fault !== 5) for (const listener of shop.listeners) listener.write('data: changed\n\n'); };
const server = createServer(async (request, response) => {
  const url = new URL(request.url, 'http://shop'), way = url.pathname.split('/').slice(1);
  const json = (value, status = 200) => { response.writeHead(status, { 'content-type': 'application/json' }); response.end(JSON.stringify(value)); };
  const html = (text, status = 200) => { response.writeHead(status, { 'content-type': 'text/html' }); response.end(text); };
  if (url.pathname === '/') return html(orders);
  if (url.pathname === '/desk') return html(desk);
  if (url.pathname === '/counter') return html(counter);
  if (url.pathname === '/office') return html(office);
  if (url.pathname === '/helper.js') { response.writeHead(200, { 'content-type': 'text/javascript' }); return response.end(helper); }
  if (url.pathname === '/greeting') { response.writeHead(200, { 'content-type': 'text/plain' }); return response.end(isWrong ? 'nobody' : 'the server'); }
  if (url.pathname === '/sign') return html(page('<h1>Sign</h1><img src="/sign.svg" alt="Open">'));
  if (url.pathname === '/sign.svg') {
    response.writeHead(200, { 'content-type': 'image/svg+xml', 'cache-control': fault === 26 ? 'no-store' : 'max-age=3600' });
    return response.end('<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20"><rect width="40" height="20" fill="green"/></svg>');
  }
  if (url.pathname === '/echo') {
    let text = '';
    for await (const part of request) text += part;
    response.writeHead(request.method === 'DELETE' ? 404 : 200, { 'content-type': 'text/plain' });
    return response.end(`${request.method} ${request.headers['content-type'] ?? 'nothing'} ${request.headers['x-where'] ?? 'nowhere'} ${text}`);
  }
  if (url.pathname === '/total') {
    // Counted while nobody looks: it is there at a later visit, once.
    const shop = shops.get(url.searchParams.get('shop')), isReady = shop.ready && Date.now() > shop.ready;
    shop.ready = isReady ? 0 : shop.ready || Date.now() + 400;
    return html(page(`<h1>Total</h1><p role=status>${isReady ? `${shop.orders.length + (fault === 10 ? 1 : 0)} orders` : 'Counting'}</p>`));
  }
  if (way[0] === 'orders') {
    const order = shops.get(url.searchParams.get('shop'))?.orders.find(each => each.id === +way[1]);
    return order ? html(page(`<h1>Order ${order.id}</h1><p>For ${order.customer}</p>`)) : html(page('<h1>No such order</h1>'), 404);
  }
  if (way[0] !== 'api') return html(page('<h1>Not here</h1>'), 404);
  if (!way[2]) {
    if (request.method !== 'POST') return json([...shops.keys()]);
    const id = `shop-${++lastShop}`;
    shops.set(id, { orders: [], listeners: new Set(), counts: 0 });
    return json({ id }, 201);
  }
  const shop = shops.get(way[2]);
  if (!shop) return json({ error: 'no such shop' }, 404);
  if (!way[3]) { shops.delete(way[2]); for (const listener of shop.listeners) listener.end(); return json({}); }
  if (way[3] === 'visitors') return json(shop.listeners.size);
  if (way[3] === 'counts') return json(shop.counts);
  if (way[3] === 'counter') return json({ said: fault === 17 ? 'no' : 'yes' }, fault === 17 ? 500 : 200);
  if (way[3] === 'export') {
    response.writeHead(200, { 'content-type': 'text/csv', 'content-disposition': 'attachment; filename="orders.csv"' });
    return response.end(shop.orders.map(order => `${order.customer}${fault === 7 ? '' : `,${order.kind}`}\n`).join(''));
  }
  if (way[4] === 'events') {
    response.writeHead(200, { 'content-type': 'text/event-stream' });
    response.write(': here\n\n');
    shop.listeners.add(response);
    return fault === 22 ? undefined : request.on('close', () => shop.listeners.delete(response));
  }
  if (request.method === 'POST') {
    const order = { id: ++lastOrder, ...await body(request) };
    if (fault === 1) order.gift = false;
    if (fault === 9) order.id = String(order.id);
    shop.orders.push(order);
    json(order, 201);
    return tell(shop);
  }
  if (request.method === 'DELETE') { shop.orders = shop.orders.filter(order => order.id !== +way[4]); json({}); return tell(shop); }
  json(fault === 2 ? shop.orders.slice(1) : shop.orders);
});
// The till: it says how many orders there are when it is asked to count. Its messages are short and come whole, several at once maybe.
server.on('upgrade', (request, socket) => {
  const shop = shops.get(new URL(request.url, 'http://shop').searchParams.get('shop')), key = createHash('sha1').update(request.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: upgrade\r\nsec-websocket-accept: ${key}\r\n\r\n`);
  socket.on('error', () => {});
  socket.on('data', bytes => {
    for (let at = 0; at < bytes.length;) {
      const frame = bytes.subarray(at, at += 6 + (bytes[at + 1] & 127));
      if ((frame[0] & 15) === 8) return socket.end(Buffer.from([0x88, 0]));
      const text = Buffer.from(frame.subarray(6).map((byte, i) => byte ^ frame[2 + (i % 4)])).toString(), answer = Buffer.from(text === 'count' && shop && ++shop.counts ? `${shop.orders.length} orders` : isWrong ? 'pardon?' : 'what?');
      socket.write(Buffer.concat([Buffer.from([0x81, answer.length]), answer]));
    }
  });
});
server.listen(Number(process.env.PORT), '127.0.0.1');
