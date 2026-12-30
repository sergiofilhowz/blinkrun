// The shop that both kinds of specs test. FAULT=1…5 plants a mistake in its pages: both kinds have to find it.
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

const body = async request => { let text = ''; for await (const chunk of request) text += chunk; return text ? JSON.parse(text) : {}; };
const tell = shop => { if (fault !== 5) for (const listener of shop.listeners) listener.write('data: changed\n\n'); };
createServer(async (request, response) => {
  const url = new URL(request.url, 'http://shop'), way = url.pathname.split('/').slice(1);
  const json = (value, status = 200) => { response.writeHead(status, { 'content-type': 'application/json' }); response.end(JSON.stringify(value)); };
  const html = (text, status = 200) => { response.writeHead(status, { 'content-type': 'text/html' }); response.end(text); };
  if (url.pathname === '/') return html(orders);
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
  if (way[4] === 'events') {
    response.writeHead(200, { 'content-type': 'text/event-stream' });
    response.write(': here\n\n');
    shop.listeners.add(response);
    return request.on('close', () => shop.listeners.delete(response));
  }
  if (request.method === 'POST') {
    const order = { id: ++lastOrder, ...await body(request) };
    if (fault === 1) order.gift = false;
    shop.orders.push(order);
    json(order, 201);
    return tell(shop);
  }
  if (request.method === 'DELETE') { shop.orders = shop.orders.filter(order => order.id !== +way[4]); json({}); return tell(shop); }
  json(fault === 2 ? shop.orders.slice(1) : shop.orders);
}).listen(Number(process.env.PORT), '127.0.0.1');
