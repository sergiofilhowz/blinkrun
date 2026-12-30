(async () => { const out = {}; const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const run = async (name, html) => { window.told = []; window.say = (w) => told.push(w); const f = document.createElement('iframe'); let n = 0; f.onload = () => { told.push('frame load'); n++; }; f.srcdoc = `<!doctype html><script>const say = (w) => parent.told.push(w); addEventListener('DOMContentLoaded', () => say('dcl')); addEventListener('load', () => say('load'))<\/script><body>${html}`; document.body.append(f); await wait(200); told.push(n); out[name] = told.join(' '); f.remove(); };
  await run('open in load, close later', `<script>onload = () => { const s = say, d = document; s('L'); d.open(); d.write('<p>1'); parent.setTimeout(() => { s('close'); d.close(); s('closed'); }, 30); }<\/script>`);
  await run('open in load, never closed', `<script>onload = () => { const s = say, d = document; s('L'); d.open(); d.write('<p>1'); }<\/script>`);
  await run('write in load', `<script>onload = () => { const s = say, d = document; s('L'); d.write('<p>1'); d.close(); s(document.readyState); }<\/script>`);
  await run('js text in load', `<script>onload = () => { say('L'); location.href = "javascript:'<p>x'"; }<\/script>`);
  await run('go in load', `<script>onload = () => { say('L'); location.href = 'about:blank?1'; }<\/script>`);
  await run("two texts", `<iframe id=i srcdoc="1"></iframe><script>onload = () => { say(i.contentDocument.body.innerText); i.onload = () => say("i " + i.contentDocument.body.innerText); i.srcdoc = "2"; i.srcdoc = "3" }<\/script>`);
  await run('reload in load', `<script>if (!parent.once) onload = () => { parent.once = 1; say('L'); location.reload(); }<\/script>`);
  await run('frame gone in load', `<script>onload = () => { say('L'); frameElement.remove(); }<\/script>`);
  return out; })()
