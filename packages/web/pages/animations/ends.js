(async () => {
  // Several ends in one frame, of scripts, rules and transitions together: the order of the events.
  const o = {};
  const log = [];
  const sheet = document.createElement('style');
  sheet.textContent = `
    @keyframes one { from { opacity: 0 } }
    @keyframes two { from { width: 0 } }
    .rules { animation: one 30ms, two 24ms }
    .turns { animation: one 50ms 3 alternate }
    .moves { transition: margin-left 30ms, top 20ms 2ms; margin-left: 1px; top: 1px }
    .moved { margin-left: 20px; top: 20px }
    .leaves[data-state=closed] { animation: two 30ms }
    .marked::before { content: 'x'; animation: one 20ms }`;
  document.head.append(sheet);
  const names = ['finish', 'cancel', 'remove', 'animationstart', 'animationiteration', 'animationend', 'animationcancel',
    'transitionrun', 'transitionstart', 'transitionend', 'transitioncancel'];
  const make = (name, classes = '') => {
    const d = document.createElement('div');
    d.id = name;
    d.className = classes;
    d.style.position = 'relative';
    document.body.append(d);
    return d;
  };
  const tell = (e) => log.push([e.target.id, e.type, e.animationName ?? e.propertyName ?? '', /cancel$/.test(e.type) ? e.elapsedTime > 0 : e.elapsedTime ?? '', e.pseudoElement ?? '',
    e.bubbles, e.cancelable, e.isTrusted, e.constructor.name].join(' '));
  for (const name of names) document.addEventListener(name, tell);
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  const frame = () => new Promise((done) => requestAnimationFrame(done));
  const animate = (d, id, ms) => {
    const a = d.animate({ opacity: [0, 1] }, { duration: ms, id });
    for (const name of names.slice(0, 3)) a.addEventListener(name, (e) => log.push(`${id} ${e.type}`));
    return a;
  };
  const told = (name) => { o[name] = log.splice(0).join(' | ') };
  const x = make('x'), y = make('y');
  {
    const all = [animate(x, 'a', 30), animate(y, 'b', 24), animate(x, 'c', 20)];
    await Promise.all(all.map((a) => a.ready));
    await wait(60);
    told('scripts');
  }
  {
    const r = make('r', 'rules');
    const a = animate(x, 'a', 20);
    await a.ready;
    log.push('ready');
    await wait(60);
    r.remove();
    told('rules');
  }
  {
    const r = make('r', 'rules'), s = make('s', 'rules');
    await wait(100);
    r.remove();
    s.remove();
    told('two with rules');
  }
  {
    const r = make('r', 'turns');
    await wait(250);
    r.className = '';
    await wait(40);
    told('turns');
  }
  {
    const r = make('r', 'turns');
    await frame();
    await frame();
    r.className = '';
    getComputedStyle(r).opacity;
    log.push('gone');
    await wait(40);
    r.remove();
    told('no more');
  }
  {
    const m = make('m', 'moves');
    await frame();
    await frame();
    m.classList.add('moved');
    log.push('moved');
    getComputedStyle(m).top;
    requestAnimationFrame(() => log.push('raf'));
    await frame();
    await wait(60);
    told('transition');
    m.classList.remove('moved');
    getComputedStyle(m).top;
    m.style.transition = 'none';
    getComputedStyle(m).top;
    await wait(60);
    told('transition off');
    await wait(60);
    m.style.transition = '';
    getComputedStyle(m).top;
    m.classList.add('moved');
    getComputedStyle(m).top;
    await frame();
    await frame();
    m.style.display = 'none';
    await wait(60);
    // Which goes first is up to a hash map of Blink's.
    log.sort();
    told('transition hidden');
    m.remove();
  }
  {
    const d = make('d', 'leaves');
    d.dataset.state = 'open';
    await frame();
    d.dataset.state = 'closed';
    log.push(getComputedStyle(d).animationName);
    d.addEventListener('animationend', (e) => { log.push('mine ' + (e.animationName === getComputedStyle(d).animationName)); d.remove(); }, { once: true });
    await wait(100);
    told('leaves');
  }
  {
    // The object of a rule's animation, beside a script's that is older.
    const a = animate(x, 'a', 24);
    const r = make('r', 'rules');
    const [one, two] = r.getAnimations();
    for (const it of [one, two]) {
      it.addEventListener('finish', () => log.push(it.animationName + ' finish'));
      it.finished.then(() => log.push(it.animationName + ' finished'));
    }
    a.finished.then(() => log.push('a finished'));
    await wait(100);
    r.remove();
    told('objects of rules');
  }
  {
    const p = make('p', 'marked');
    await wait(80);
    told('pseudo');
    p.remove();
  }
  {
    const r = make('r', 'rules');
    await frame();
    await frame();
    r.remove();
    await wait(60);
    told('removed');
  }
  return o;
})()
