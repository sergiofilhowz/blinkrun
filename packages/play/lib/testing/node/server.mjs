// Servers of `node:http` seen from a plain socket: what goes over the wire, when connections end, which events are told.
import * as http from 'node:http';
import * as net from 'node:net';
import { once } from 'node:events';

const rest = ms => new Promise(resolve => setTimeout(resolve, ms));
/** What comes back for some text sent, and whether the connection is still open after a while without data. */
const talk = (port, text, quiet = 400) => new Promise(resolve => {
  let got = '', timer;
  const socket = net.connect(port, '127.0.0.1', () => socket.write(text)), done = how => { clearTimeout(timer); resolve(got.replace(/Date: [^\r]*/g, 'Date: …') + how); socket.destroy(); };
  const wait = () => { clearTimeout(timer); timer = setTimeout(done, quiet, '<open>'); };
  socket.on('data', data => { got += data; wait(); }).on('error', error => { got += `<${error.code}>`; }).on('close', () => done('<closed>'));
  wait();
});
const ask = (path, { method = 'GET', version = '1.1', headers = '', body = '' } = {}) => `${method} ${path} HTTP/${version}\r\nHost: x\r\n${headers}\r\n${body}`;
const tell = (name, value) => console.log(name, JSON.stringify(value));
const attempt = run => { try { const r = run(); return r === undefined ? 'fine' : typeof r; } catch (error) { return `${error.name} ${error.code} ${error.message}`; } };

const told = [];
const answers = {
  '/head': (q, r) => { r.writeHead(200, { a: 'b' }); r.end('body'); },
  '/plain': (q, r) => r.end('body'),
  '/empty': (q, r) => r.end(),
  '/bare': (q, r) => { r.statusCode = 204; r.end(); },
  '/not-modified': (q, r) => { r.writeHead(304); r.end('nothing'); },
  '/reason': (q, r) => { r.writeHead(299, 'Because', { 'X-One': 1 }); r.end(r.statusMessage); },
  '/length': (q, r) => { r.writeHead(200, { 'Content-Length': 2 }); r.end('ok'); },
  '/parts': (q, r) => { r.write('one'); r.write(''); r.write(Buffer.from('twö')); r.end(); },
  '/list': (q, r) => { r.setHeader('Set-Cookie', ['a=1', 'b=2']); r.setHeader('x', 'first'); r.writeHead(200, ['x', 'second', 'y', '3']); r.end(); },
  '/pairs': (q, r) => { r.writeHead(200, [['x', 'one'], ['Y', 'two']]); r.end(); },
  '/close': (q, r) => { r.setHeader('Connection', 'close'); r.end('last'); },
  '/keep': (q, r) => { r.shouldKeepAlive = false; r.end('last'); },
  '/flush': (q, r) => { r.setHeader('content-type', 'text/event-stream'); r.flushHeaders(); },
  '/held': (q, r) => { r.writeHead(200, { a: 'b' }); },
  '/no-date': (q, r) => { r.sendDate = false; r.end('x'); },
  '/destroy': (q, r) => { r.writeHead(200, { 'content-length': '9' }); r.write('x'); setTimeout(() => { r.destroy(); r.write('y'); r.end('z'); }, 30); },
  '/destroy-error': (q, r) => { r.write('x'); setTimeout(() => r.destroy(new Error('mine')), 30); },
  '/request-destroy': q => { q.destroy(); },
  '/left': (q, r) => { r.writeHead(200); r.write('x'); },
  '/state': (q, r) => {
    const state = () => [r.headersSent, r.writableEnded, r.writableFinished, r.finished, r.destroyed, r.statusMessage ?? null, r.getHeaderNames()];
    const seen = [state()];
    r.setHeader('one', '1');
    seen.push(attempt(() => { r.setHeader('two', undefined); }), attempt(() => { r.setHeader('two', 'a\nb'); }), attempt(() => { r.setHeader('t wo', 'a'); }), attempt(() => { r.writeHead(42); }));
    r.writeHead(201);
    seen.push(state(), attempt(() => { r.setHeader('late', 'x'); }), attempt(() => { r.removeHeader('late'); }), attempt(() => { r.writeHead(200); }));
    r.on('finish', () => seen.push(['finish', ...state()])).on('close', () => { seen.push(['close', ...state()]); told.push(['states', seen]); });
    r.end('x', () => seen.push('called back'));
  },
  '/patched': (q, r) => { const own = r.writeHead; r.writeHead = function (...args) { this.setHeader('patched', 'yes'); return own.apply(this, args); }; r.end('x'); },
  '/body': (q, r) => { let size = 0; q.on('data', d => { size += d.length; }).on('end', () => r.end(`${size} ${q.complete} ${q.httpVersion}`)); },
  '/unread': (q, r) => { q.on('close', () => told.push(['request over', q.url, q.complete, q.readableEnded])); r.end('early'); },
  '/late': (q, r) => { setTimeout(() => r.end('late'), 150); },
};
const events = [];
const start = async handler => { const server = http.createServer(handler); await new Promise(resolve => server.listen(0, '127.0.0.1', resolve)); return [server, server.address().port]; };
const [server, port] = await start((q, r) => {
  r.on('close', () => events.push(`${q.url} response closed ${r.writableEnded} ${r.destroyed}`));
  q.on('close', () => events.push(`${q.url} request closed ${q.destroyed}`)).on('aborted', () => events.push(`${q.url} aborted ${q.aborted}`));
  answers[q.url](q, r);
});
for (const path of Object.keys(answers)) if (path !== '/late' && path !== '/body') tell(path, await talk(port, ask(path)));
tell('HEAD', await talk(port, ask('/plain', { method: 'HEAD' })));
tell('HEAD after writeHead', await talk(port, ask('/head', { method: 'HEAD' })));
tell('asked to close', await talk(port, ask('/plain', { headers: 'Connection: close\r\n' })));
tell('1.0', await talk(port, ask('/plain', { version: '1.0' })));
tell('1.0, parts', await talk(port, ask('/parts', { version: '1.0' })));
tell('1.0, kept', await talk(port, ask('/plain', { version: '1.0', headers: 'Connection: keep-alive\r\n' })));
tell('two', await talk(port, ask('/plain') + ask('/head')));
tell('two, the first late', await talk(port, ask('/late') + ask('/plain')));
tell('posted', await talk(port, ask('/body', { method: 'POST', headers: 'Content-Length: 5\r\n', body: 'abcde' }) + ask('/plain')));
tell('posted in chunks', await talk(port, ask('/body', { method: 'POST', headers: 'Transfer-Encoding: chunked\r\n', body: '3\r\nabc\r\n2\r\nde\r\n0\r\n\r\n' }) + ask('/plain')));
tell('body nobody reads', await talk(port, ask('/unread', { method: 'POST', headers: 'Content-Length: 5\r\n', body: 'abcde' }) + ask('/plain')));
await new Promise(resolve => { const c = net.connect(port, '127.0.0.1', () => { c.write(ask('/late')); setTimeout(() => { c.destroy(); resolve(); }, 50); }); });
await rest(250);
tell('events', events.sort());
tell('told', told);

// close(): connections at rest end at once, one at work when its answer is out, one that never asked stays.
const follow = async (to, text) => { const at = { state: 'open', got: '' }, c = net.connect(to, '127.0.0.1'); c.on('close', () => { at.state = 'closed'; }).on('error', () => {}).on('data', d => { at.got += d; }); await once(c, 'connect'); if (text) c.write(text); at.end = () => c.destroy(); return at; };
{
  const [s, at] = await start((q, r) => answers[q.url](q, r)), all = [await follow(at, ask('/plain')), await follow(at, ask('/late')), await follow(at)];
  await rest(70);
  let closed = false;
  s.close(() => { closed = true; });
  tell('listening', [s.listening, s.address()]);
  await rest(40);
  tell('after close()', [...all.map(a => a.state), closed]);
  await rest(200);
  tell('when the late one has answered', [...all.map(a => a.state), closed, /late$/.test(all[1].got)]);
  s.closeAllConnections();
  await rest(60);
  tell('after closeAllConnections()', [...all.map(a => a.state), closed]);
  tell('close() again', await new Promise(resolve => s.close(error => resolve(`${error?.code} ${error?.message}`))));
}
{
  const [s, at] = await start((q, r) => answers[q.url](q, r));
  s.keepAliveTimeout = 100;
  s.keepAliveTimeoutBuffer = 0;
  const one = await follow(at, ask('/plain'));
  await rest(40);
  const before = one.state;
  await rest(300);
  tell('kept for a while', [before, one.state, /timeout=\d+/.exec(one.got)?.[0] ?? null]);
  server.closeAllConnections();
  server.close();
  s.close(() => { console.log('closed'); process.exit(); });
}
