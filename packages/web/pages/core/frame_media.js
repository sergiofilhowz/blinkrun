(async () => {
  // Media rules of a frame follow its size, at once, and those of a <style> its attribute.
  const out = {}, f = document.createElement('iframe'); f.style.cssText = 'width: 200px; height: 100px; border: 0'; document.body.append(f);
  const d = f.contentDocument, w = f.contentWindow; d.head.innerHTML = '<style>p { width: 10vw } @media (min-width: 300px) { p { color: red } }</style><style media="(max-width: 250px)">p { top: 5px }</style>'; d.body.innerHTML = '<p>x';
  const p = d.querySelector('p'), see = () => { const s = w.getComputedStyle(p); return [s.width, s.color, s.top, w.matchMedia('(min-width: 300px)').matches, w.innerWidth].join(' '); };
  out.first = see(); f.style.width = '400px'; out.wide = see(); const m = w.matchMedia('(orientation: portrait)'), t = [m.matches]; f.style.height = '900px'; t.push(m.matches); out.kept = t.join();
  const late = document.createElement('iframe'); late.style.width = '330px'; document.body.append(late); out.new_one = [late.contentWindow.matchMedia('(width: 330px)').matches, late.contentWindow.matchMedia('(min-width: 1px)').matches].join();
  const s = document.head.appendChild(document.createElement('style')); s.textContent = 'body { left: 7px }'; const left = () => getComputedStyle(document.body).left, seen = [left()];
  s.media = 'print'; seen.push(left()); s.setAttribute('media', 'screen'); seen.push(left()); s.media = 'not all'; seen.push(left()); s.removeAttribute('media'); seen.push(left()); s.media = '(min-width: 99999px)'; seen.push(left(), s.sheet.media.mediaText); s.sheet.media.mediaText = 'all'; seen.push(left(), s.media); out.style = seen.join(' ');
  const fits = (q) => [matchMedia(q).matches, w.matchMedia(q).matches].join(); f.style.cssText = 'width: 200px; height: 100px'; out.device = [`(device-width: ${screen.width}px)`, `(device-height: ${screen.height}px)`, '(min-device-width: 300px)', '(max-device-width: 299px)', `(device-aspect-ratio: ${screen.width}/${screen.height})`, '(device-width: 200px)'].map(fits).join(' ');
  s.remove(); f.remove(); late.remove(); return out;
})()
