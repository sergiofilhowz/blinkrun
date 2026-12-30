(async () => {
  // `document.write` and its kind in documents that no window shows.
  const out = {};
  const see = (d) => new XMLSerializer().serializeToString(d).replace(/ xmlns="[^"]*"/g, '') + ' ' + d.readyState + ' ' + d.compatMode;
  const make = { impl: () => document.implementation.createHTMLDocument('t'), parser: () => new DOMParser().parseFromString('<title>q</title><b>1</b>', 'text/html'), unsafe: () => Document.parseHTMLUnsafe('<b>1</b>'), xml: () => document.implementation.createDocument(null, '', null) };
  for (const [n, f] of Object.entries(make)) {
    const t = (k, g) => { const name = `${n}_${k.replaceAll(' ', '_')}`; try { const d = f(); g(d); out[name] = see(d); } catch (e) { out[name] = e.name + ': ' + e.message; } };
    t('write', (d) => d.write('<p>x'));
    t('write script', (d) => d.write('<script>1</' + 'script><p>x'));
    t('write twice', (d) => { d.write('<p>x'); d.write('<i>y'); });
    t('write head', (d) => d.write('<title>z</title>'));
    t('write open tag', (d) => { d.write('<p cl'); d.write('ass=a>'); });
    t('write close', (d) => { d.write('<p>x'); d.close(); });
    t('write close write', (d) => { d.write('<p>x'); d.close(); d.write('<i>y'); });
    t('open write', (d) => { d.open(); d.write('<p>x'); });
    t('open', (d) => d.open());
    t('close', (d) => d.close());
    t('open close', (d) => { d.open(); d.close(); });
    t('open write open', (d) => { d.open(); d.write('<p>x'); d.open(); d.write('<i>y'); });
    t('writeln', (d) => d.writeln('a'));
    t('write noscript', (d) => d.write('<noscript><b>1</noscript>'));
    t('write doctype', (d) => d.write('<!doctype html><p>x'));
  }
  return out;
})()
