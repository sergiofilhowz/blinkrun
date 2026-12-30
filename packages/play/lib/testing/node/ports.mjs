import http from 'node:http';
import net from 'node:net';
import tls from 'node:tls';
// Which ports there are, and what is said of the others.
const tell = (name, run) => {
  let text = 'taken';
  try { const it = run(); it.on('error', () => {}); it.close?.(); it.destroy?.(); } catch (error) { text = `${error.name} ${error.code} ${error.message}`; }
  console.log(name, text);
};
const shown = value => (typeof value === 'string' ? `'${value}'` : typeof value === 'object' ? JSON.stringify(value) : String(value));
for (const port of [NaN, 70000, 65536, -1, 1.5, Infinity, '', ' ', '70000', '1.5', '0', '0x0', null, undefined, true, {}]) {
  tell(`listen(${shown(port)})`, () => net.createServer().listen(shown(port) === '{}' ? 0 : port === true ? 0 : port));
  tell(`listen({ port: ${shown(port)} })`, () => net.createServer().listen({ port }));
  tell(`connect(${shown(port)})`, () => net.connect(port));
  tell(`connect({ port: ${shown(port)} })`, () => net.connect({ port, host: '127.0.0.1' }));
}
for (const path of ['80a', '-1']) { tell(`listen({ port: '${path}' })`, () => net.createServer().listen({ port: path })); tell(`connect({ port: '${path}' })`, () => net.connect({ port: path })); }
tell('http', () => http.createServer().listen(70000));
tell('tls', () => tls.connect({ port: 70000, host: '127.0.0.1' }));
const server = net.createServer(socket => socket.end('here')).listen('0', '127.0.0.1', () => {
  const { port } = server.address();
  let text = '';
  net.connect(String(port), '127.0.0.1').on('data', data => { text += data; }).on('close', () => { console.log('a port in a string', port > 0, text); server.close(() => process.exit()); });
});
