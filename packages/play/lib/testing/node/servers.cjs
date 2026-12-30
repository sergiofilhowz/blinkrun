// The other side of secure.mjs, in plain Node: HTTPS and, one port above, a websocket that echoes.
const fs = require('fs'), http = require('http'), https = require('https'), crypto = require('crypto');
const dir = process.argv[2];
const answer = (request, response) => { let size = 0; request.on('data', d => (size += d.length)).on('end', () => { response.setHeader('x-path', request.url); response.end(`${request.method} ${request.url} ${size}`); }); };
const frame = (op, data) => Buffer.concat([data.length < 126 ? Buffer.from([0x80 | op, data.length]) : data.length < 65536 ? Buffer.from([0x80 | op, 126, data.length >> 8, data.length & 255]) : Buffer.from([0x80 | op, 127, 0, 0, 0, 0, 0, data.length >> 16, (data.length >> 8) & 255, data.length & 255]), data]);
const echo = (request, socket) => {
  if (request.url === '/refuse') return socket.end('HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n');
  const accept = crypto.createHash('sha1').update(request.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n${request.headers['sec-websocket-protocol'] ? 'Sec-WebSocket-Protocol: two\r\n' : ''}\r\n`);
  let rest = Buffer.alloc(0);
  socket.on('error', () => {}).on('data', data => {
    rest = Buffer.concat([rest, data]);
    for (;;) {
      if (rest.length < 2) return;
      let at = 2, size = rest[1] & 127;
      if (size === 126) { size = rest.readUInt16BE(2); at = 4; } else if (size === 127) { size = Number(rest.readBigUInt64BE(2)); at = 10; }
      if (rest.length < at + 4 + size) return;
      const op = rest[0] & 15, mask = rest.subarray(at, at + 4), body = Buffer.from(rest.subarray(at + 4, at + 4 + size)).map((byte, i) => byte ^ mask[i & 3]);
      rest = rest.subarray(at + 4 + size);
      const text = op === 1 ? body.toString() : '';
      if (op === 8) return socket.end();
      if (text === 'close me') socket.write(frame(8, Buffer.concat([Buffer.from([4000 >> 8, 4000 & 255]), Buffer.from('as asked')])));
      else if (text === 'ping me') socket.write(frame(9, Buffer.from('p')));
      else if (op === 10) { const middle = Buffer.from('in two parts'); socket.write(Buffer.concat([Buffer.from([0x01, 6]), middle.subarray(0, 6), Buffer.from([0x80, 6]), middle.subarray(6)])); }
      else socket.write(frame(op, body));
    }
  });
};
(function start(port) {
  const secure = https.createServer({ key: fs.readFileSync(dir + '/key.pem'), cert: fs.readFileSync(dir + '/cert.pem') }, answer), plain = http.createServer(answer).on('upgrade', echo);
  secure.on('error', () => start(port + 2)).listen(port, '127.0.0.1', () => plain.on('error', () => { secure.close(); start(port + 2); }).listen(port + 1, '127.0.0.1', () => console.log(port)));
})(20000 + Math.floor(Math.random() * 10000) * 2);
process.stdin.resume().on('end', () => process.exit());
