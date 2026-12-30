(async () => { const out = {}; const errors = []; addEventListener('error', (e) => { errors.push(e.message); e.preventDefault(); });
  const wait = () => new Promise((r) => setTimeout(r, 20)); const o = { handleEvent() { errors.push('called'); } };
  const step = async (name, f) => { errors.length = 0; await f(); await wait(); out[name] = errors.join('|'); };
  const d = document.body.appendChild(document.createElement('div'));
  await step('click', () => { d.onclick = o; d.click(); });
  await step('message', () => { window.onmessage = o; postMessage(1, '*'); }); window.onmessage = null;
  await step('port', () => { const c = new MessageChannel(); c.port1.onmessage = o; c.port2.postMessage(1); });
  await step('xhr', () => { const x = new XMLHttpRequest(); x.onload = o; x.open('GET', 'data:,x'); x.send(); });
  await step('image', () => { const i = new Image(); i.onerror = o; i.src = 'data:image/gif;base64,AA'; });
  await step('unload', () => { const f = document.createElement('iframe'); f.onload = o; document.body.append(f); });
  await step('listener', () => { d.addEventListener('focus', {}); d.dispatchEvent(new Event('focus')); });
  await step('listenerBad', () => { d.addEventListener('blur', { handleEvent: 5 }); d.dispatchEvent(new Event('blur')); });
  await step('abort', () => { const a = new AbortController(); a.signal.onabort = o; a.abort(); });
  await step('onerror', () => { window.onerror = {}; setTimeout(() => { throw new Error('mine'); }); }); window.onerror = null;
  await step('before', () => { window.onbeforeunload = {}; window.dispatchEvent(new Event('beforeunload', { cancelable: true })); }); window.onbeforeunload = null;
  await step('worker', async () => { const w = new Worker(URL.createObjectURL(new Blob(['onmessage = {}; onerror = {}; addEventListener("message", () => { postMessage("heard"); setTimeout(() => { throw new Error("in") }) })']))); w.onmessage = (e) => errors.push(e.data); w.onerror = (e) => { errors.push('err ' + e.message); e.preventDefault(); }; w.postMessage(1); await new Promise((r) => setTimeout(r, 200)); });
  return out; })()
