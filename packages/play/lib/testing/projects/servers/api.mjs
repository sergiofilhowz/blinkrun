// What the served app's proxies lead to: echoes, over HTTP and a websocket.
import http from 'node:http';
import crypto from 'node:crypto';
http.createServer((request, response) => {
  let body = '';
  request.on('data', data => (body += data)).on('end', () => { response.setHeader('set-cookie', ['a=1', 'b=2']); response.statusCode = request.url === '/none' ? 404 : 200; response.end(`${request.method} ${request.url} ${request.headers.host} ${body}`); });
}).on('upgrade', (request, socket) => {
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${crypto.createHash('sha1').update(request.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')}\r\n\r\n`);
  const text = Buffer.from(`hello from ${request.url}`);
  socket.write(Buffer.concat([Buffer.from([0x81, text.length]), text]));
  socket.on('error', () => {}).on('data', data => { if ((data[0] & 15) === 8) socket.end(Buffer.from([0x88, 0])); });
}).listen(5392, '127.0.0.1');
