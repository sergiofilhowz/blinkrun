import { networkError } from './errors.ts';

async function find(host: string, options: any = {}): Promise<any> {
  if (typeof options === 'number') options = { family: options };
  let found: any[];
  try { found = await globalThis.__blinkrun.net.lookup(host || 'localhost', options.family === 'IPv4' ? 4 : options.family === 'IPv6' ? 6 : options.family ?? 0); } catch (failure: any) { throw networkError({ code: failure.code ?? 'ENOTFOUND' }, 'getaddrinfo', host); }
  return options.all ? found : found[0];
}
const resolve = async (host: string, type: any = 'A') => (await find(host, { all: true, family: type === 'AAAA' ? 6 : 4 })).map((a: any) => a.address);
export const promises = { lookup: find, resolve, resolve4: (h: string) => resolve(h), resolve6: (h: string) => resolve(h, 'AAAA'), setServers() {}, getServers: () => [], setDefaultResultOrder() {} };
export function lookup(host: string, options: any, callback?: any) {
  if (typeof options === 'function') { callback = options; options = {}; }
  find(host, options).then(result => ((typeof options === 'object' && options?.all) ? callback(null, result) : callback(null, result.address, result.family)), error => callback(error));
}
const old = (run: any) => (host: string, ...rest: any[]) => { const callback = rest.pop(); run(host, ...rest).then((r: any) => callback(null, r), callback); };
export const resolve4 = old(promises.resolve4), resolve6 = old(promises.resolve6), setDefaultResultOrder = () => {}, setServers = () => {}, getServers = () => [];
export const ADDRCONFIG = 1024, V4MAPPED = 2048, ALL = 256, NOTFOUND = 'ENOTFOUND';
const resolveOld = old(resolve);
export { resolveOld as resolve };
export default { promises, lookup, resolve: resolveOld, resolve4, resolve6, setDefaultResultOrder, setServers, getServers, ADDRCONFIG, V4MAPPED, ALL, NOTFOUND };
