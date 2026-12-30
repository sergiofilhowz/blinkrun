(async () => { const out = {}; const wait = (ms) => new Promise((r) => setTimeout(r, ms)); let n = 0;
  const run = async (name, style, how) => { const r = []; const f = document.createElement('iframe'); f.style.cssText = style; f.srcdoc = '<body></body>'; document.body.append(f); await new Promise((d) => f.onload = d); const D = f.contentDocument;
    const i = (how === 'own' ? D : document).createElement('img'); i.loading = 'lazy'; i.onload = () => r.push('load'); i.src = '/card.jpg?' + ++n; if (how === 'moved') { document.body.append(i); i.remove(); } D.body.append(i);
    await wait(200); r.push(i.complete, D.images.length); if (style.includes('none')) { f.style.display = ''; await wait(200); r.push('shown', i.complete); } out[name + ' ' + how] = r.join(' '); f.remove(); };
  for (const how of ['own', 'given', 'moved']) for (const [name, style] of Object.entries({ shown: '', none: 'display:none', zero: 'width:0;height:0', small: 'width:20px;height:20px', far: 'position:absolute;top:9000px' })) await run(name, style, how);
  return out; })()
