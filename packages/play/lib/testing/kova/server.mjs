// The shop that both kinds of specs test. FAULT=1…11 plants a mistake in its pages: both kinds have to find it.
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
// The list comes late, as from a slow server.
setTimeout(load, 300);
new EventSource(api + '/events').onmessage = load;
document.querySelector('[type=search]').oninput = show;
form.oninput = () => { form.elements[3].disabled = !form.customer.value; };
form.onsubmit = async event => {
  event.preventDefault();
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
  socket.onclose = event => { show('closed (' + event.code + ')'); ${fault === 11 ? '' : 'setTimeout(connect, 300);'} };
}
connect();
count.onclick = () => socket.send('count');
</script>`);

const body = async request => { let text = ''; for await (const chunk of request) text += chunk; return text ? JSON.parse(text) : {}; };
const tell = shop => { if (fault !== 5) for (const listener of shop.listeners) listener.write('data: changed\n\n'); };
const server = createServer(async (request, response) => {
  const url = new URL(request.url, 'http://shop'), way = url.pathname.split('/').slice(1);
  const json = (value, status = 200) => { response.writeHead(status, { 'content-type': 'application/json' }); response.end(JSON.stringify(value)); };
  const html = (text, status = 200) => { response.writeHead(status, { 'content-type': 'text/html' }); response.end(text); };
  if (url.pathname === '/') return html(orders);
  if (url.pathname === '/desk') return html(desk);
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
    shops.set(id, { orders: [], listeners: new Set() });
    return json({ id }, 201);
  }
  const shop = shops.get(way[2]);
  if (!shop) return json({ error: 'no such shop' }, 404);
  if (!way[3]) { shops.delete(way[2]); for (const listener of shop.listeners) listener.end(); return json({}); }
  if (way[3] === 'export') {
    response.writeHead(200, { 'content-type': 'text/csv', 'content-disposition': 'attachment; filename="orders.csv"' });
    return response.end(shop.orders.map(order => `${order.customer}${fault === 7 ? '' : `,${order.kind}`}\n`).join(''));
  }
  if (way[4] === 'events') {
    response.writeHead(200, { 'content-type': 'text/event-stream' });
    response.write(': here\n\n');
    shop.listeners.add(response);
    return request.on('close', () => shop.listeners.delete(response));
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
// The till: it says how many orders there are when it is asked to count. Its messages are short and come whole.
server.on('upgrade', (request, socket) => {
  const shop = shops.get(new URL(request.url, 'http://shop').searchParams.get('shop')), key = createHash('sha1').update(request.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: upgrade\r\nsec-websocket-accept: ${key}\r\n\r\n`);
  socket.on('error', () => {});
  socket.on('data', frame => {
    if ((frame[0] & 15) === 8) return socket.end(Buffer.from([0x88, 0]));
    const text = Buffer.from(frame.subarray(6, 6 + (frame[1] & 127)).map((byte, i) => byte ^ frame[2 + (i % 4)])).toString(), answer = Buffer.from(text === 'count' ? `${shop?.orders.length} orders` : 'what?');
    socket.write(Buffer.concat([Buffer.from([0x81, answer.length]), answer]));
  });
});
server.listen(Number(process.env.PORT), '127.0.0.1');
