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
  await ask(async () => ([String(navigator.storage), navigator.storage === navigator.storage, Object.getOwnPropertyNames(StorageManager.prototype).sort().join()]));
  await ask(async () => { const e = await navigator.storage.estimate(); return [Object.keys(e).join(), typeof e.quota, e.quota > 1e9, e.usage, JSON.stringify(e.usageDetails)] });
  await ask(async () => (await navigator.storage.persisted()));
  await ask(async () => (await navigator.storage.persist()));
  await ask(async () => ([String(Notification), Notification.permission, Notification.maxActions, Object.getOwnPropertyNames(Notification).sort().join(), Object.getOwnPropertyNames(Notification.prototype).sort().join(), Notification.length, Notification.requestPermission.length]));
  await ask(async () => (await Notification.requestPermission()));
  await ask(async () => { const l = []; const r = Notification.requestPermission((p) => l.push('cb ' + p)); l.push(String(r)); l.push(await r); await new Promise(d => setTimeout(d)); return l });
  await ask(async () => (Notification.requestPermission(1)));
  await ask(async () => (new Notification()));
  await ask(async () => { const n = new Notification('t', { body: 'b', tag: 'g', lang: 'pt', dir: 'rtl', icon: '/i.png', badge: '/b.png', data: { a: 1 }, silent: true, requireInteraction: true, timestamp: 5, image: '/m.png' }); const l = [String(n), n.title, n.body, n.tag, n.lang, n.dir, n.icon, n.badge, n.image, JSON.stringify(n.data), n.silent, n.requireInteraction, n.timestamp, n.renotify, n.actions, Object.isFrozen(n.actions), n.onclick]; const why = await new Promise(d => { n.onerror = (e) => d([e.type, e.constructor.name, e.bubbles, e.cancelable]); n.onshow = () => d('show'); setTimeout(() => d('nothing'), 200) }); l.push(why); n.close(); return l });
  await ask(async () => { const n = new Notification('t'); return [n.body, n.tag, n.lang, n.dir, n.icon, n.badge, n.image, n.data, n.silent, n.requireInteraction, Math.abs(n.timestamp - Date.now()) < 5000, n.actions] });
  await ask(async () => (new Notification('t', { renotify: true })));
  await ask(async () => (new Notification('t', { silent: true, vibrate: [1] })));
  await ask(async () => (new Notification('t', { vibrate: [1] }) instanceof EventTarget));
  await ask(async () => (new Notification('t', { dir: 'x' })));
  await ask(async () => (new Notification('t', { actions: [{ action: 'a', title: 'b' }] })));
  await ask(async () => (new Notification('t', { data: () => 1 })));
  await ask(async () => (new Notification('t', { icon: 'http://:bad' }).icon));
  await ask(async () => ((await navigator.permissions.query({ name: 'notifications' })).state));
  await ask(async () => ([typeof reportError, reportError.length]));
  await ask(async () => (reportError()));
  await ask(async () => { const l = []; onerror = (m, s, a, b, e) => { l.push(m, String(e)); return true }; reportError(new TypeError('x')); reportError('text'); reportError({ a: 1 }); reportError(null); onerror = null; return l });
  await ask(async () => ([typeof queueMicrotask, queueMicrotask.length]));
  await ask(async () => (queueMicrotask()));
  await ask(async () => (queueMicrotask(1)));
  return out;
})()
