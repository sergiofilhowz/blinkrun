// N.serve on Node: a built app as `vite preview` serves it. Also runs alone, as a command for Playwright to start:
//   node serve.ts '{"directory": "dist", "port": 5391, "fallback": "index.html", "proxies": [{"prefix": "/api", "target": "http://…", "stripPrefix": true}]}'
import * as fs from 'node:fs';
import * as http from 'node:http';
import * as net from 'node:net';
import * as path from 'node:path';

const types: Record<string, string> = { '.html': 'text/html;charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };

export function serve({ directory, host, port, fallback, proxies = [] }: any): Promise<http.Server> {
  const proxyOf = (url: string) => {
    const proxy = [...proxies].find((each: any) => url.startsWith(each.prefix));
    return proxy && { target: new URL(proxy.target), path: (proxy.stripPrefix ? url.slice(proxy.prefix.length) : url).replace(/^(?!\/)/, '/') };
  };
  const server = http.createServer((request, response) => {
    const to = proxyOf(request.url!);
    if (to) {
      const out = http.request({ host: to.target.hostname, port: to.target.port || 80, path: to.path, method: request.method, headers: { ...request.headers, host: to.target.host } }, answer => { response.writeHead(answer.statusCode!, answer.rawHeaders); answer.pipe(response); });
      out.on('error', () => { response.statusCode = 500; response.end(); });
      request.pipe(out);
      return;
    }
    const wanted = path.join(directory, path.normalize(decodeURIComponent(new URL(request.url!, 'http://h').pathname)));
    let file = [wanted, path.join(wanted, 'index.html')].find(each => fs.statSync(each, { throwIfNoEntry: false })?.isFile());
    if (!file && fallback && /text\/html|\*\/\*/.test(request.headers.accept ?? '')) file = path.join(directory, fallback);
    if (!file) { response.statusCode = 404; response.end(); return; }
    response.setHeader('content-type', types[path.extname(file)] ?? 'application/octet-stream');
    fs.createReadStream(file).pipe(response);
  });
  server.on('upgrade', (request, socket: net.Socket, head) => {
    const to = proxyOf(request.url!);
    if (!to) return socket.destroy();
    const out = net.connect(+to.target.port || 80, to.target.hostname, () => {
      const headers: string[] = [];
      for (let i = 0; i < request.rawHeaders.length; i += 2) headers.push(`${request.rawHeaders[i]}: ${request.rawHeaders[i].toLowerCase() === 'host' ? to.target.host : request.rawHeaders[i + 1]}\r\n`);
      out.write(`GET ${to.path} HTTP/1.1\r\n${headers.join('')}\r\n`);
      out.write(head);
      out.pipe(socket).pipe(out);
    });
    for (const [one, other] of [[socket, out], [out, socket]]) one.on('error', () => other.destroy());
  });
  return new Promise((resolve, reject) => server.on('error', reject).listen(port, host, () => resolve(server)));
}
if (import.meta.main) await serve(JSON.parse(process.argv[2]));
