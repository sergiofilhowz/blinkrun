// `blinkrun test …` on Node, in place of the binary: this process is main; forks of it are the workers.
//   node --experimental-vm-modules --expose-internals --no-warnings testing/host.ts test [options] [files]
// STAND_IN=chromium: pages are real ones, of the Chromium in the container; otherwise they are pretended (fake.ts).
import * as childProcess from 'node:child_process';
import * as fs from 'node:fs';
import * as v8 from 'node:v8';
import { createRealm } from './realm.ts';
import { serve } from './serve.ts';

const browser = async (realm: any) => { if (process.env.STAND_IN === 'chromium') await (await import('./chromium.ts')).addChromium(realm); else (await import('./fake.ts')).addFake(realm); };
const outside = (value: any): any => {
  // What a realm made, as this process's own values, for the serializer.
  if (value === null || typeof value !== 'object') return value;
  if (ArrayBuffer.isView(value)) return new Uint8Array(new Uint8Array(value.buffer, value.byteOffset, value.byteLength));
  if (Array.isArray(value)) return Array.from(value, outside);
  if (Object.prototype.toString.call(value) === '[object RegExp]') return new RegExp(value.source, value.flags);
  return Object.fromEntries(Object.entries(value).map(([key, each]) => [key, outside(each)]));
};

// To the main process through a pipe that is written at once: nothing is lost when the worker ends.
function tell(message: any) {
  const body = v8.serialize(message), bytes = Buffer.concat([Buffer.alloc(4), body]);
  bytes.writeUInt32LE(body.length);
  for (let at = 0; at < bytes.length;) try { at += fs.writeSync(4, bytes, at); } catch (error: any) { if (error.code !== 'EAGAIN') return; }
}
function listen(stream: any, onMessage: (message: any) => void) {
  let rest = Buffer.alloc(0);
  stream.on('data', (data: Buffer) => {
    rest = Buffer.concat([rest, data]);
    while (rest.length >= 4 && rest.length >= 4 + rest.readUInt32LE()) { const end = 4 + rest.readUInt32LE(), message = v8.deserialize(rest.subarray(4, end)); rest = rest.subarray(end); onMessage(message); }
  });
}

// LOADED=<file>: which modules of the library a process asked for.
const showLoaded = (realm: any) => { if (process.env.LOADED) process.on('exit', () => fs.writeFileSync(`${process.env.LOADED}.${realm.N.role}`, realm.loaded.join('\n') + '\n')); };

if (process.send) {
  let realm: any;
  const queue: any[] = [];
  process.on('message', async ({ data, message }: any) => {
    if (data) {
      const made = createRealm({ role: 'worker', workerData: data, argv: [] });
      made.N.send = (_target: number, message: any) => { tell(outside(message)); };
      await browser(made);
      made.requireModule('blinkrun:main.ts');
      realm = made;
      showLoaded(made);
      for (const each of queue) made.N.onMessage(0, made.toRealm(each));
    } else if (realm) realm.N.onMessage(0, realm.toRealm(message)); else queue.push(message);
  });
  process.on('disconnect', () => process.exit(1));
} else {
  const realm = createRealm({ role: 'main', argv: process.argv.slice(2) }), { N } = realm, workers = new Map<number, childProcess.ChildProcess>(), env = { ...process.env };
  let next = 1;
  // Resident pages without the shared ones, as the native half counts them.
  const owned = (pid: number) => { try { const [, resident, shared] = fs.readFileSync(`/proc/${pid}/statm`, 'utf8').split(' '); return (+resident - +shared) * 4096; } catch { return 0; } };
  N.spawnWorker = realm.native((data: any, { memory: limit = 2 ** 31 }: any = {}) => {
    const id = next++, child = childProcess.fork(import.meta.filename, [], { env, serialization: 'advanced', stdio: ['ignore', 'inherit', 'inherit', 'ipc', 'pipe'] });
    workers.set(id, child);
    let memory: any = null;
    const watch = limit && setInterval(() => { const used = owned(child.pid!); if (used > limit && child.kill('SIGKILL')) { memory = { used, limit }; clearInterval(watch); } }, 50);
    child.send({ data: outside(data) });
    listen(child.stdio[4], message => N.onMessage(id, realm.toRealm(message)));
    child.on('close', (code, signal) => { clearInterval(watch); workers.delete(id); N.onEvent('workerexit', id, realm.toRealm({ code, signal, memory })); });
    return id;
  });
  N.send = (id: number, message: any) => { const child = workers.get(id); if (child?.connected) child.send({ message: outside(message) }); };
  const servers = new Map<number, any>();
  N.serve = realm.native(async (options: any) => { const id = next++, server = await serve(options); servers.set(id, server); return { server: id, port: server.address().port }; });
  N.closeServer = (id: number) => { servers.get(id)?.closeAllConnections(); servers.get(id)?.close(); };
  N.killWorker = (id: number) => { workers.get(id)?.kill('SIGKILL'); };
  showLoaded(realm);
  await browser(realm);
  realm.requireModule('blinkrun:main.ts');
}
