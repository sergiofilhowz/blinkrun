// A server for config.webServer: PORT, and what it says and when.
import http from 'node:http';
const [port, wait = '0', code] = process.argv.slice(2);
console.log('starting', process.env.BROWSER, process.env.FORCE_COLOR, process.env.GIVEN);
console.error('a warning');
if (code !== undefined) setTimeout(() => process.exit(+code), +wait);
else setTimeout(() => http.createServer((request, response) => {
  if (request.url === '/slow') { response.statusCode = 503; response.end(); return; }
  response.setHeader('content-type', 'text/plain');
  response.end(`${request.method} ${request.url}`);
}).listen(+port, '127.0.0.1', () => process.stdout.write(`listening on:${port}\n`)), +wait);
if (process.env.GRACE) process.on('SIGTERM', () => { console.error('going'); setTimeout(() => process.exit(0), 50); });
