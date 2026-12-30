(async () => {
  // What a page writes into the `location` of a frame is read as an address of the page, and it is the page that sends it.
  const out = {};
  const pause = (ms = 60) => new Promise((done) => setTimeout(done, ms));
  const blob = URL.createObjectURL(new Blob(['<!doctype html><base href="https://frame.test/dir/"><a id=a href=x>x</a><script>function go(to) { location.replace(to); } function late(to) { setTimeout(() => location.replace(to)); } function open_here(to) { return window.open(to, "_self") === window; }</script>'], { type: 'text/html' }));
  const start = location.href;
  history.replaceState(history.state, '', '/dir/page?a#b');
  const base = document.head.appendChild(document.createElement('base'));
  base.href = 'data:text/html,never';
  const here = (d) => d.referrer === '' ? 'none' : d.referrer === document.URL.replace('#b', '') ? 'page' : d.referrer === origin + '/' ? 'origin' : d.referrer === blob ? 'frame' : d.referrer;
  const f = document.createElement('iframe');
  const begin = async () => { f.src = blob; document.body.append(f); await pause(); };
  const say = () => { try { return `${f.contentWindow.location.href === blob ? 'blob' : f.contentWindow.location.href.replace(blob, 'blob')} ${here(f.contentDocument)}`; } catch (e) { return e.name; } };
  const tries = {
    'about:blank#a by the page': (w) => { w.location.href = 'about:blank#a'; },
    'about:blank#a by replace': (w) => w.location.replace('about:blank#a'),
    'about:blank#a by a function of the frame': (w) => w.go('about:blank#a'),
    'about:blank#a by a timer of the frame': (w) => w.late('about:blank#a'),
    'srcdoc by the page': (w) => { w.location = 'about:srcdoc'; },
    'fragment by the page': (w) => { w.location.hash = 'z'; },
    'javascript by the page': (w) => { w.location.href = 'javascript:"<p>" + document.URL.startsWith("blob:") + (document.referrer ? "with" : "without")'; },
  };
  for (const [name, run] of Object.entries(tries)) {
    await begin();
    try { run(f.contentWindow); } catch (e) { out[name] = `${e.name}: ${e.message}`; continue; }
    await pause();
    out[name] = say() + ' ' + (f.contentDocument?.body?.innerHTML.length > 40 ? 'long' : f.contentDocument?.body?.innerHTML);
    f.remove();
  }
  base.href = 'about:blank';
  for (const [name, run] of Object.entries({
    'relative by the page': (w) => { w.location.href = '#rel'; },
    'relative by a function of the frame': (w) => w.go('#rel'),
    'relative by a timer of the frame': (w) => w.late('about:blank'),
  })) {
    await begin();
    try { run(f.contentWindow); } catch (e) { out[name] = `${e.name}: ${e.message}`; f.remove(); continue; }
    await pause();
    out[name] = say();
    f.remove();
  }
  base.remove();
  for (const [name, change] of Object.entries({
    'srcdoc': (f) => { f.srcdoc = 'x'; },
    'src of srcdoc': (f) => { f.src = 'about:srcdoc'; },
    'src of blank': (f) => { f.src = 'about:blank#q'; },
    'blank with a policy': (f) => { f.referrerPolicy = 'no-referrer'; f.src = 'about:blank#q'; },
    'srcdoc with a policy': (f) => { f.referrerPolicy = 'unsafe-url'; f.srcdoc = 'x'; },
    'no address': () => {},
  })) {
    const g = document.createElement('iframe');
    change(g);
    document.body.append(g);
    await pause();
    out[name] = here(g.contentDocument);
    g.remove();
  }
  history.replaceState(history.state, '', start);
  return out;
})()
