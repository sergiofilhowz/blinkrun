(async () => {
  // Each question is an expression or a body; its text is its name.
  const show = (v) => {
    try {
      if (v instanceof DOMException) return `DOM ${v.name}: ${v.message}`;
      if (v instanceof Error) return `${v.name}: ${v.message}`;
      if (typeof v === "function") return `function ${v.name}`;
      if (v && typeof v === "object") return Object.prototype.toString.call(v) + JSON.stringify(v);
      return typeof v === "string" ? JSON.stringify(v) : typeof v === "bigint" ? `${v}n` : Object.is(v, -0) ? "-0" : String(v);
    } catch { return "unshowable"; }
  };
  const out = {};
  let count = 0;
  const ask = async (f) => {
    const name = `${++count} ${String(f).replace(/^async \(\) => \(?/, "").replace(/\s+/g, " ").slice(0, 70)}`;
    let timer;
    const late = new Promise((_, no) => { timer = setTimeout(() => no(new Error("TIMEOUT")), 4000); });
    try { out[name] = show(await Promise.race([f(), late])); } catch (e) { out[name] = "THROWS " + show(e); }
    clearTimeout(timer);
  };
  await ask(async () => (new WebSocket('foo:bar')));
  await ask(async () => (new WebSocket('ws://a/#x')));
  await ask(async () => (new WebSocket('ws://')));
  await ask(async () => (new WebSocket('/x').url));
  await ask(async () => (new WebSocket('http://localhost:1/x').url));
  await ask(async () => (new WebSocket('ws://localhost:1','a b')));
  await ask(async () => (new WebSocket('ws://localhost:1',['a','a'])));
  await ask(async () => (new WebSocket('ws://localhost:1','')));
  await ask(async () => (new WebSocket('ws://localhost:1',[]).protocol));
  await ask(async () => (new WebSocket()));
  await ask(async () => (new WebSocket('ws://localhost:1/x', 5).url));
  await ask(async () => {const w=new WebSocket('ws://localhost:1/x'); return [w.url,w.readyState,w.bufferedAmount,w.extensions,w.protocol,w.binaryType]});
  await ask(async () => {const w=new WebSocket('ws://localhost:1/x'); w.send('a')});
  await ask(async () => {const w=new WebSocket('ws://localhost:1/x'); w.binaryType='foo'; return w.binaryType});
  await ask(async () => {const w=new WebSocket('ws://localhost:1/x'); w.binaryType='arraybuffer'; return w.binaryType});
  await ask(async () => {const w=new WebSocket('ws://localhost:1/x'); w.send()});
  await ask(async () => (new EventSource()));
  await ask(async () => (new EventSource('http://')));
  await ask(async () => {const e=new EventSource('/x'); return [e.url,e.withCredentials,e.readyState,EventSource.CLOSED]});
  await ask(async () => {const e=new EventSource('/x',{withCredentials:true}); const l=[]; e.onerror=x=>l.push(x.constructor.name+e.readyState); await new Promise(r=>setTimeout(r,300)); e.close(); return l.concat([e.readyState,e.withCredentials])});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['retry: 50\n\ndata: a\ndata: b\nid: 7\n\nevent: x\ndata:c\n\n: c\ndata\n\ndata: tail'],{type:'text/event-stream'})); const e=new EventSource(u); const l=[]; for(const t of ['open','message','error','x']) e.addEventListener(t,m=>l.push([t,m.data,m.lastEventId,m.origin,e.readyState,m.constructor.name])); await new Promise(r=>setTimeout(r,130)); e.close(); return l});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['x'],{type:'text/plain'})); const e=new EventSource(u); const l=[]; for(const t of ['open','message','error','x']) e.addEventListener(t,m=>l.push([t,e.readyState])); await new Promise(r=>setTimeout(r,130)); return l});
  await ask(async () => (navigator.sendBeacon('/x')));
  await ask(async () => (navigator.sendBeacon('/x','abc')));
  await ask(async () => (navigator.sendBeacon('http://')));
  await ask(async () => (navigator.sendBeacon('data:,x')));
  await ask(async () => (navigator.sendBeacon('/x','a'.repeat(70000))));
  await ask(async () => (navigator.sendBeacon('/x',new Blob(['a'],{type:'image/png'}))));
  await ask(async () => (navigator.sendBeacon()));
  await ask(async () => (navigator.sendBeacon('/x',new ReadableStream())));
  return out;
})()
