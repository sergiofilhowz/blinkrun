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
  // The timeline, and the documents whose times it tells: what names an entry, who hears of it, and when a fragment is shown.
  const late = (ms) => new Promise((yes) => setTimeout(yes, ms));
  const entries = () => performance.getEntriesByType('resource').map((e) => `${e.name.replace(/.*[/]/, '')} ${e.initiatorType} ${e.responseStatus}`).sort().join(', ');
  await ask(async () => {
    performance.clearResourceTimings();
    const d = document.createElement('div');
    document.body.append(d);
    d.innerHTML = `<img src="/card.png?img"><svg><image href="/card.png?svg" width=9 height=9 /></svg><video poster="/card.png?poster"></video>
      <audio preload=auto src="/a.ogg?audio"></audio><video><track kind=captions src="/t.vtt?track" default></video><iframe src="/logo.svg?iframe"></iframe><embed src="/card.png?embed"><object data="/card.png?object"></object>`;
    for (const t of d.querySelectorAll('track')) t.track.mode = 'showing';
    await late(600);
    d.remove();
    return entries().replace('iframe 0', 'iframe 200'); // The way the oracle answers a frame leaves its status out.
  });
  await ask(async () => {
    performance.clearResourceTimings();
    const inner = await new Promise((yes) => { new Worker('/workers/nests.js').onmessage = (e) => yes(e.data); });
    new Worker('/workers/leaf.js?module', { type: 'module' });
    new Worker(URL.createObjectURL(new Blob([''])));
    await late(300);
    return `${inner} | ${entries()}`;
  });
  await ask(async () => new Promise((yes) => {
    const text = `const o = []; for (const f of [() => isFinite(performance.mark('fetchStart').startTime), () => performance.measure('a', 'fetchStart').duration >= 0, () => performance.measure('a', 'domComplete'), () => performance.measure('a', 'nothing'), () => performance.measure('a', { end: 'connectEnd', duration: 1 })]) { try { o.push(String(f())); } catch (e) { o.push(e.name + ': ' + e.message); } } postMessage(o.join(' | '));`;
    new Worker(URL.createObjectURL(new Blob([text]))).onmessage = (e) => yes(e.data);
  }));
  // A document in a frame, and what it says; `n` tells of the page's timeline or of the place it is scrolled to.
  const doc = async (text, wait = 400) => {
    const f = document.createElement('iframe');
    f.style.height = '50px';
    window.said = [];
    f.src = URL.createObjectURL(new Blob([text], { type: 'text/html' })) + '#foo';
    document.body.append(f);
    await late(wait);
    f.remove();
    return said.join(' | ');
  };
  await ask(async () => {
    const said = (await doc(`<script>for (const o of [{ type: 'navigation' }, { entryTypes: ['navigation', 'mark'] }]) new PerformanceObserver((l, me, more) => parent.said.push(Object.values(o) + ' ' + l.getEntries().map((e) => e.entryType + (e.loadEventEnd > 0)) + JSON.stringify(more))).observe(o); onload = () => { parent.said.push('load'); performance.mark('m'); }</script>`)).split(' | ');
    return [said[0], ...said.slice(1).sort()].join(' | ');
  });
  const says = `<script>const say = (n) => parent.said.push(n + ' ' + (document.querySelector(':target') ? 'target ' : '') + (scrollY > 100 ? 'there' : Math.round(scrollY))); document.addEventListener('DOMContentLoaded', () => say('content')); document.addEventListener('readystatechange', () => say(document.readyState)); onload = () => say('load'); onpageshow = () => { say('pageshow'); setTimeout(() => say('later'), 60); };</script>`;
  const tall = '<div style="height:900px"></div>';
  const foo = '<p id=foo>x</p>';
  await ask(async () => doc(says + tall + foo + tall));
  await ask(async () => doc(says + tall + tall));
  await ask(async () => doc(`${says}${tall}<script>document.addEventListener('DOMContentLoaded', () => { const p = document.createElement('p'); p.id = 'foo'; p.textContent = 'x'; document.body.append(p); })</script>${tall}`));
  await ask(async () => doc(`${says}${tall}${foo}${tall}<script>document.addEventListener('readystatechange', () => { if (document.readyState == 'complete') scrollTo(0, 7); })</script>`));
  await ask(async () => { const q = new URLSearchParams('a=1'); q[Symbol.iterator] = function* () { yield ['b', '2']; }; return `${new URLSearchParams(q)} ${new URLSearchParams(new URLSearchParams('c=3&c=4'))}`; });
  await ask(async () => {
    const link = document.createElement('a');
    link.href = '#sent';
    link.ping = 'files/workers/leaf.js?ping';
    document.body.append(link);
    link.click();
    navigator.sendBeacon('files/workers/leaf.js?beacon', 'x');
    document.body.setAttribute('background', 'files/workers/leaf.js?body');
    const styled = document.createElement('p');
    styled.style.background = 'url(files/workers/leaf.js?style)';
    document.body.append(styled);
    await late(300);
    return performance.getEntriesByType('resource').filter((e) => e.name.includes('leaf.js?')).map((e) => `${e.name.replace(/.*[?]/, '')} ${e.initiatorType}`).sort().join();
  });
  return out;
})()
