(async () => {
  const out = {};
  const names = new Set();
  for (const it of [window, document, document.body, document.createElement('video'), document.createElement('frameset'), document.createElementNS('http://www.w3.org/2000/svg', 'svg'), document.createElementNS('http://www.w3.org/1998/Math/MathML', 'math')])
    for (const name in it) if (name.startsWith('on')) names.add(name);
  for (const name of ['ontouchstart', 'ontouchend', 'ontouchmove', 'ontouchcancel', 'onfoo', 'onDOMContentLoaded', 'onorientationchange', 'onwebkitfullscreenchange', 'onfocusin', 'onfocusout', 'onshow', 'on']) names.add(name.toLowerCase());
  // Of what isn't here: scroll snapping, `content-visibility: auto`, WebXR.
  for (const name of ['onscrollsnapchange', 'onscrollsnapchanging', 'oncontentvisibilityautostatechange', 'onbeforexrselect']) names.delete(name);
  const makers = {
    div: () => document.createElement('div'),
    body: () => document.createElement('body'),
    frameset: () => document.createElement('frameset'),
    video: () => document.createElement('video'),
    svg: () => document.createElementNS('http://www.w3.org/2000/svg', 'g'),
    math: () => document.createElementNS('http://www.w3.org/1998/Math/MathML', 'mi'),
    other: () => document.createElementNS('urn:x', 'x'),
  };
  for (const [kind, make] of Object.entries(makers)) {
    const heard = [], windows = [], silent = [];
    for (const name of [...names].sort()) {
      const it = make();
      window.ran = 0;
      it.setAttribute(name, 'window.ran++');
      const type = { onwebkitanimationstart: 'webkitAnimationStart', onwebkitanimationiteration: 'webkitAnimationIteration', onwebkitanimationend: 'webkitAnimationEnd', onwebkittransitionend: 'webkitTransitionEnd' }[name] ?? name.slice(2);
      if (type) it.dispatchEvent(new Event(type));
      if (window.ran) { heard.push(name); continue; }
      if (type && type !== 'beforeunload') window.dispatchEvent(new Event(type));
      if (window.ran) windows.push(name); else silent.push(name);
      if (name in window) window[name] = null;
    }
    out[kind + ' heard'] = heard.join(' ');
    out[kind + ' window'] = windows.join(' ');
    out[kind + ' silent'] = silent.join(' ');
  }
  return out;
})()
