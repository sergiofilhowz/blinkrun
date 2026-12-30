/** `config.webServer`: starts a command and waits until its address answers, as Playwright's webServerPlugin.js; or serves a built app itself. (See NOTICE.) */
import { dim } from '../client/colors.ts';
import * as path from '../node/path.ts';
import { deferred, raceDeadline } from '../test/util.ts';
import type { Config } from '../test/config.ts';
import type { Reporters } from './reporters/all.ts';

const N = globalThis.__blinkrun;

/** Ours: `webServer: { serve: { directory: 'dist', proxies: { '/api': 'http://localhost:3000' } }, url }`. A proxy takes the prefix away, as Vite's usual `rewrite` does. */
export interface Serve { directory: string; fallback?: string; proxies?: Record<string, string> }

const running = new Set<number>();
export const killServers = () => { for (const pid of running) try { N.process.kill(-pid, 'SIGKILL'); } catch {} };

function portUsed(port: number): Promise<boolean> {
  const to = (host: string) => new Promise<boolean>(resolve => {
    const socket: number = N.net.connect({ host, port }, (event: string) => { if (event === 'connect') { N.net.destroy(socket); resolve(true); } else if (event === 'error') resolve(false); });
  });
  return to('127.0.0.1').then(used => used || to('::1'));
}
function answers(url: URL, insecure: boolean): Promise<boolean> {
  const module = N.requireModule('blinkrun:node/loader.ts').builtin(url.protocol.slice(0, -1));
  const status = (at: URL) => new Promise<number>(resolve => {
    const request = module.request(at, { headers: { Accept: '*/*' }, rejectUnauthorized: !insecure }, (response: any) => { response.resume(); resolve(response.statusCode ?? 0); });
    request.on('error', () => resolve(0));
    request.end();
  });
  return status(url).then(code => (code === 404 && url.pathname === '/' ? status(new URL('/index.html', url)) : code)).then(code => code >= 200 && code < 404);
}
function prefixed(text: string, name = 'WebServer'): string {
  const lines = text.split('\n'), last = lines.pop();
  return [...lines, ...(last ? [last] : [])].map(line => dim(`[${name}] `) + line).join('\n') + (last ? '' : '\n');
}

export class WebServer {
  _o: any;
  _url?: string;
  _portOnly: boolean;
  _pid = 0;
  _server = 0;
  _exited = deferred<never>();
  _gone = deferred();
  _seen?: ReturnType<typeof deferred<void>>;
  constructor(options: any, url: string | undefined) { this._o = options; this._url = url; this._portOnly = options.port !== undefined; this._exited.promise.catch(() => {}); }
  async setup(config: Config, reporters: Reporters) {
    const { reuseExistingServer, serve } = this._o, url = this._url ? new URL(this._url) : undefined, port = +(url?.port || (url?.protocol === 'https:' ? 443 : 80));
    const available = url && (() => (this._portOnly ? portUsed(port) : answers(url, !!this._o.ignoreHTTPSErrors)));
    try {
      if (await available?.()) {
        if (reuseExistingServer) return;
        throw new Error(`${this._url} is already used, make sure that nothing is running on the port/url or set reuseExistingServer:true in config.webServer.`);
      }
      if (serve) { await this._serve(serve, config.configDir, url, port); return; }
      this._start(config, reporters);
      if (!available && !this._seen) return;
      const timeout = this._o.timeout || 60000, deadline = N.now() + timeout;
      let over = false;
      const poll = async () => { for (const waits = [100, 250, 500]; !over && !(await available!()); ) await new Promise<void>(resolve => { N.setTimer(resolve, waits.shift() ?? 1000, false); }); };
      const { timedOut } = await Promise.race([this._exited.promise, ...(available ? [raceDeadline(poll, deadline)] : []), ...(this._seen ? [raceDeadline(() => this._seen!.promise, deadline)] : [])]);
      over = true;
      if (timedOut) throw new Error(`Timed out waiting ${timeout}ms from config.webServer.`);
    } catch (error) { await this.teardown(); throw error; }
  }
  async _serve(serve: Serve, dir: string, url: URL | undefined, port: number) {
    if (!url) throw new Error('config.webServer.serve needs a url or a port');
    const directory = path.resolve(dir, serve.directory);
    if (!N.fs.stat(path.join(directory, serve.fallback ?? 'index.html'), true)) throw new Error(`config.webServer.serve: there is no built app in ${directory}`);
    const proxies = Object.entries(serve.proxies ?? {}).map(([prefix, target]) => ({ prefix, target, stripPrefix: true }));
    this._server = (await N.serve({ directory, host: url.hostname, port, fallback: serve.fallback ?? 'index.html', proxies })).server;
  }
  _start({ configDir }: Config, reporters: Reporters) {
    const { command, cwd, env, name, stdout = 'ignore', stderr = 'pipe', wait } = this._o;
    if (!command) throw new Error('config.webServer.command cannot be empty');
    if (wait?.stdout || wait?.stderr) this._seen = deferred();
    const texts: Record<number, string> = { 1: '', 2: '' };
    const output = (fd: number, data: Uint8Array) => {
      const text = N.text.decode(data, 'utf8');
      if (fd === 1 ? stdout === 'pipe' : stderr === 'pipe' || !stderr) reporters[fd === 1 ? 'onStdOut' : 'onStdErr'](prefixed(text, name));
      const wanted: RegExp | undefined = fd === 1 ? wait?.stdout : wait?.stderr;
      if (!wanted || this._seen!.done) return;
      wanted.lastIndex = 0;
      const found = wanted.exec((texts[fd] += text));
      if (!found) return;
      for (const [key, value] of Object.entries(found.groups ?? {})) globalThis.process.env[key.toUpperCase()] = value as string;
      this._seen!.done = true;
      this._seen!.resolve();
    };
    let open = 3;
    const { pid } = N.process.spawn({
      file: '/bin/sh', args: ['-c', command], cwd: cwd ? path.resolve(configDir, cwd) : configDir, env: { BROWSER: 'none', FORCE_COLOR: '1', DEBUG_COLORS: '1', ...globalThis.process.env, ...env } as Record<string, string>, stdio: ['ignore', 'pipe', 'pipe'], detached: true,
    }, (event, data) => {
      if (event === 'data') return output(data.fd, data.data);
      if (event === 'exit' || event === 'error') {
        this._exited.reject(new Error(data.code || event === 'error' ? `Process from config.webServer was not able to start. Exit code: ${data.code}` : 'Process from config.webServer exited early.'));
      }
      // The shell may go before the server that it started: that one still holds the pipes.
      if (event !== 'error' && --open) return;
      running.delete(pid);
      this._gone.done = true;
      this._gone.resolve();
    });
    this._pid = pid;
    running.add(pid);
  }
  async teardown() {
    if (this._server) { N.closeServer(this._server); this._server = 0; }
    if (!this._pid || this._gone.done) return;
    const { gracefulShutdown } = this._o, kill = (signal: string) => { try { N.process.kill(-this._pid, signal); } catch {} };
    if (gracefulShutdown) {
      kill(gracefulShutdown.signal);
      const { timedOut } = await raceDeadline(() => this._gone.promise, gracefulShutdown.timeout ? N.now() + gracefulShutdown.timeout : 0);
      if (!timedOut) return;
    }
    kill('SIGKILL');
    await this._gone.promise;
  }
}

export function webServers(config: Config, serve?: string, proxies?: string[]): WebServer[] {
  const own = serve ? { directory: path.resolve(serve), proxies: Object.fromEntries((proxies ?? []).map(each => { const at = each.indexOf('='); return [each.slice(0, at), each.slice(at + 1)]; })) } : undefined;
  if (own && !config.webServers.length) throw new Error('--serve needs the url of config.webServer');
  return config.webServers.map((options, i) => {
    if (options.port && options.url) throw new Error("Either 'port' or 'url' should be specified in config.webServer.");
    const url: string | undefined = options.url || (options.port ? `http://localhost:${options.port}` : undefined);
    if (config.config.webServer && url && !options.url) globalThis.process.env.PLAYWRIGHT_TEST_BASE_URL = url;
    return new WebServer(own && !i ? { ...options, serve: own } : options, url);
  });
}
