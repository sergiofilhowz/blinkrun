(async () => {
  const out = {}; const ran = [];
  const wait = () => new Promise((done) => setTimeout(done, 20));
  const t = '<details open name=a><summary>s</summary></details><details open name=a></details>';
  const see = async (name, root) => { ran.length = 0; for (const d of root.querySelectorAll('details')) d.addEventListener('toggle', (e) => ran.push(e.oldState + '>' + e.newState)); await wait(); out[name] = [...root.querySelectorAll('details')].map((d) => d.open) + ' ' + ran; };
  await see('parser', new DOMParser().parseFromString(t, 'text/html'));
  await see('unsafe', Document.parseHTMLUnsafe(t));
  await see('xml', new DOMParser().parseFromString(`<html xmlns="http://www.w3.org/1999/xhtml"><details open="" name="a"/><details open="" name="a"/></html>`, 'text/xml'));
  const x = document.createElement('template'); x.innerHTML = t; await see('template', x.content);
  const f = document.implementation.createHTMLDocument(''); f.body.innerHTML = t; await see('created', f);
  await see('copy', x.content.cloneNode(true)); await see('import', document.importNode(x.content, true));
  return out;
})()
