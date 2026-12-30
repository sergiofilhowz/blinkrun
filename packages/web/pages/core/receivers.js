// Members of the objects there is one of, called on something else.
(async () => {
  const out = {}, shown = (v) => typeof v === 'object' && v ? Object.prototype.toString.call(v) : String(v), tell = async (name, f) => { try { let r = f(); if (r instanceof Promise) { r.catch(() => {}); try { await r; r = 'kept'; } catch (e) { r = 'rejected ' + e.message; } } out[name] = shown(r); } catch (e) { out[name] = e.name + ': ' + e.message; } };
  const all = { navigator: ['userAgent', 'language', 'vibrate', 'sendBeacon', 'permissions'], history: ['length', 'back', 'pushState'], screen: ['width', 'availHeight'], location: ['reload', 'assign', 'toString'], locationbar: ['visible'], crypto: ['randomUUID', 'subtle'], customElements: ['get', 'define', 'whenDefined'], indexedDB: ['open', 'cmp', 'databases'], caches: ['open', 'match'], CSS: ['supports', 'escape', 'highlights'], scheduler: ['postTask', 'yield'], performance: ['now', 'timeOrigin'] };
  const objects = { 'navigator.locks': [navigator.locks, ['request', 'query']], 'navigator.clipboard': [navigator.clipboard, ['readText', 'writeText']], 'navigator.permissions': [navigator.permissions, ['query']], 'navigator.storage': [navigator.storage, ['estimate']], 'navigator.plugins': [navigator.plugins, ['length', 'item']], 'navigator.userActivation': [navigator.userActivation, ['isActive']], 'crypto.subtle': [crypto.subtle, ['digest', 'encrypt']], selection: [getSelection(), ['anchorNode', 'toString', 'removeAllRanges', 'getRangeAt']], parser: [new DOMParser(), ['parseFromString']], serializer: [new XMLSerializer(), ['serializeToString']], encoder: [new TextEncoder(), ['encode', 'encoding']], decoder: [new TextDecoder(), ['decode', 'encoding']] };
  for (const [n, members] of Object.entries(all)) objects[n] = [window[n], members];
  for (const [n, [object, members]] of Object.entries(objects)) for (const m of members) {
    let at = object, d; while (at && !(d = Object.getOwnPropertyDescriptor(at, m))) at = Object.getPrototypeOf(at);
    if (!d) { out[n + '.' + m] = 'none'; continue; }
    const f = d.get || d.value;
    for (const [name, on] of [['{}', {}], ['nothing', undefined], ['another', document]]) await tell(`${n}.${m} on ${name}`, () => f.call(on, 'a', 'b', 'c'));
  }
  return out;
})()
