// The little site of the comparisons.
import http from 'node:http';
import crypto from 'node:crypto';

const pages = {
  '/': `<!doctype html><title>Home</title><h1>Hello</h1><a href="/second">Second page</a><button id=b onclick="this.textContent='Clicked '+(++window.n||(window.n=1))">Press me</button>
    <label>Name <input id=name placeholder="Your name" title="The name" value="Ann"></label><input type=checkbox aria-label="Agree"><input type=file id=file multiple onchange="out.textContent=[...this.files].map(f=>f.name+':'+f.size+':'+f.type).join()">
    <select id=s aria-label="Color"><option value=r>Red<option value=g>Green<option value=b>Blue</select><img alt="A cat" src="/cat.png"><p id=out data-testid=out>out</p>
    <ul><li>one</li><li>two</li><li class="x y">three</li></ul><div id=hidden style="display:none">secret</div><button disabled>Off</button><textarea id=t></textarea>
    <div id=drag draggable=true style="width:50px;height:30px;background:red">drag</div><div id=drop style="width:90px;height:40px;background:blue" ondragover="event.preventDefault()" ondrop="this.textContent='dropped'">drop</div>`,
  '/second': '<!doctype html><title>Second</title><h1>Second</h1><a href="/">Back home</a><a href="#here" id=hash>hash</a>',
  '/frame': '<!doctype html><title>Frames</title><h1>Outer</h1><iframe name=inner src="/inner" title="Inner frame"></iframe>',
  '/inner': '<!doctype html><button onclick="this.textContent=\'in\'">Inner button</button>',
  '/slow': '<!doctype html><p id=p>wait</p><script>setTimeout(()=>{const b=document.createElement("button");b.textContent="Late";document.body.append(b)},300)</script>',
  '/fetch': '<!doctype html><p id=p></p><script>fetch("/api/data",{method:"POST",headers:{"x-a":"1"},body:JSON.stringify({a:1})}).then(r=>r.json()).then(j=>{p.textContent=JSON.stringify(j)},e=>{p.textContent="failed"})</script>',
  '/popup': '<!doctype html><button onclick="window.open(\'/second\')">Open</button><button id=alert onclick="this.textContent=String(confirm(\'Sure?\'))">Ask</button><a href="/file" download>Download</a>',
  '/ws': '<!doctype html><p id=p></p><script>const s=new WebSocket("ws://"+location.host+"/socket");s.onopen=()=>s.send("hi");s.onmessage=e=>{p.textContent+=e.data+" ";};s.onclose=e=>{p.textContent+="closed "+e.code}</script>',
  '/clock': '<!doctype html><p id=p></p><script>let n=0;setInterval(()=>{p.textContent=String(++n)},1000)</script>',
};
export async function startServer() {
  const server = http.createServer(async (request, response) => {
    const url = new URL(request.url, 'http://x');
    let body = '';
    for await (const part of request) body += part;
    if (pages[url.pathname]) return response.writeHead(200, { 'content-type': 'text/html' }).end(pages[url.pathname]);
    if (url.pathname === '/api/data') return response.writeHead(200, { 'content-type': 'application/json', 'x-b': '2' }).end(JSON.stringify({ method: request.method, body, a: request.headers['x-a'] }));
    if (url.pathname === '/echo') { const { 'user-agent': agent, connection, host, ...rest } = request.headers; if (rest['content-type']?.startsWith('multipart')) { const b = rest['content-type'].split('boundary=')[1]; body = body.replaceAll(b, 'B'); rest['content-type'] = 'multipart B'; } return response.writeHead(200, { 'content-type': 'application/json', 'set-cookie': 'a=b' }).end(JSON.stringify({ method: request.method, url: request.url, headers: rest, body })); }
    if (url.pathname === '/redirect') return response.writeHead(302, { location: '/second' }).end();
    if (url.pathname === '/file') return response.writeHead(200, { 'content-type': 'text/plain', 'content-disposition': 'attachment; filename="notes.txt"' }).end('the notes');
    if (url.pathname === '/never') return;
    response.writeHead(404, { 'content-type': 'text/plain' }).end('Not here');
  });
  server.on('upgrade', (request, socket) => {
    const accept = crypto.createHash('sha1').update(request.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
    socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
    socket.on('error', () => {});
    socket.on('data', data => {
      if ((data[0] & 15) === 8) return socket.end(data.subarray(0, 0));
      const length = data[1] & 127, mask = data.subarray(2, 6), text = Buffer.from(data.subarray(6, 6 + length).map((b, i) => b ^ mask[i % 4]));
      const answer = Buffer.from('echo ' + text);
      socket.write(Buffer.concat([Buffer.from([0x81, answer.length]), answer]));
    });
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  return { url: `http://127.0.0.1:${server.address().port}`, close: () => { server.closeAllConnections(); server.close(); } };
}
