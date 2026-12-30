import http from 'node:http';

// Prints what something gives, or how it fails, without the counts of tries: they are a matter of time.
export async function say(name: string, what: () => any) {
  try { console.log(name, JSON.stringify(await what())); }
  catch (error: any) { console.log(name, 'throws', String(error.message).replace(/\x1b\[[0-9;]*m/g, '').replace(/(\d+)\.\d+ms/g, '$1ms').replace(/^(\s*)(- )?\d+ × /gm, '$1$2').replace(/^ *(?:- )?at .*(?:<anonymous>|eval).*\n?/gm, "").replace(/^ +(- )?/gm, '  - ').replace(/\n(.*)(?:\n\1)+/g, '\n$1').trimEnd()); }
}

// A server of the test's own on a free port.
export const listen = async (handler: http.RequestListener) => {
  const server = http.createServer(handler);
  await new Promise<void>(done => server.listen(0, done));
  return { base: `http://127.0.0.1:${(server.address() as any).port}`, close: () => { server.closeAllConnections(); server.close(); } };
};
