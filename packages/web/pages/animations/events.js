(async () => {
  // What comes in which order: promises, events and frames, without times.
  const o = {};
  const d = document.createElement('div');
  document.body.append(d);
  const frame = () => new Promise((done) => requestAnimationFrame(done));
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  const log = [];
  const watch = (a, name) => {
    a.ready.then((x) => log.push(name + ' ready ' + (x === a)), (e) => log.push(name + ' not ready ' + e.name + ': ' + e.message));
    a.finished.then((x) => log.push(name + ' finished ' + (x === a)), (e) => log.push(name + ' not finished ' + e.name + ': ' + e.message));
    for (const kind of ['finish', 'cancel', 'remove'])
      a.addEventListener(kind, (e) => log.push(name + ' ' + kind + ' ' + e.constructor.name + ' ' + typeof e.currentTime + ' ' + typeof e.timelineTime + ' ' + (e.currentTime === null ? '' : e.currentTime) + e.bubbles + e.cancelable + e.isTrusted));
    return a;
  };
  const told = () => log.splice(0).join(' | ');
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 50), 'a');
    log.push(a.playState + a.pending + a.currentTime + a.startTime);
    requestAnimationFrame(() => log.push('raf ' + a.playState + ' ' + a.pending));
    a.onfinish = () => log.push('handler ' + a.playState + ' ' + a.currentTime);
    await a.finished;
    log.push('after');
    await wait(60);
    o['plays'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 1000), 'a');
    await a.ready;
    a.cancel();
    log.push(a.playState + a.currentTime + a.startTime);
    await frame();
    await frame();
    o['cancel'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 1000), 'a');
    a.cancel();
    a.cancel();
    log.push(a.playState + a.pending);
    await frame();
    await frame();
    o['cancel at once'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 1000), 'a');
    a.finish();
    log.push(a.playState + a.pending + a.currentTime);
    Promise.resolve().then(() => log.push('micro'));
    await frame();
    log.push('frame');
    await frame();
    o['finish'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 1000), 'a');
    a.currentTime = 1000;
    log.push(a.playState + a.pending + a.currentTime);
    a.currentTime = 0;
    await wait(60);
    log.push('again');
    a.currentTime = 2000;
    log.push(a.playState + a.pending + a.currentTime);
    await wait(60);
    o['seek'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 100000), 'a');
    await a.ready;
    const first = a.ready, end = a.finished;
    a.pause();
    log.push(a.playState + a.pending + (a.ready === first));
    await a.ready;
    log.push(a.playState + a.pending + a.startTime + (a.currentTime >= 0));
    const time = a.currentTime;
    await wait(40);
    log.push(String(a.currentTime === time));
    a.play();
    a.pause();
    a.play();
    await a.ready;
    log.push(a.playState + (a.finished === end));
    a.finish();
    await a.finished;
    a.play();
    log.push(a.playState + a.pending + a.currentTime + (a.finished === end));
    a.reverse();
    log.push(a.playState + a.pending + a.currentTime + a.playbackRate);
    await a.ready;
    log.push(a.playState + a.playbackRate);
    a.cancel();
    await wait(40);
    o['pause'] = told();
  }
  {
    // Before the others: its event waits for no frame, and a frame that is late could bring theirs first.
    const e = watch(new Animation(new KeyframeEffect(d, { width: ['1px', '2px'] }, 10), null), 'e');
    e.play();
    log.push(e.playState + e.pending + e.currentTime + e.startTime + e.timeline);
    e.finish();
    log.push(e.playState + e.pending + e.currentTime + e.startTime + e.timeline);
    await wait(20);
    const a = watch(d.animate({ opacity: [0, 1] }, 100), 'a');
    const b = watch(d.animate({ opacity: [0, 1] }, 50), 'b');
    const c = watch(new Animation(new KeyframeEffect(d, { width: ['1px', '2px'] }, 10)), 'c');
    log.push(c.playState + c.pending + c.currentTime + c.startTime + (c.timeline === document.timeline));
    c.play();
    await wait(200);
    o['several'] = told();
  }
  {
    const a = watch(d.animate({ opacity: [0, 1] }, 0), 'a');
    log.push(a.playState + a.pending + a.currentTime);
    await wait(50);
    log.push(a.playState + a.pending + a.currentTime);
    o['no time'] = told();
  }
  {
    const a = d.animate({ opacity: [0, 0.5] }, { duration: 20, fill: 'forwards' });
    await a.finished;
    const b = watch(a, 'a') && watch(d.animate({ opacity: [0, 0.7] }, { duration: 20, fill: 'forwards' }), 'b');
    await b.finished;
    log.push(a.replaceState + ' ' + b.replaceState + ' ' + getComputedStyle(d).opacity);
    await wait(50);
    log.push(a.replaceState + ' ' + b.replaceState + ' ' + a.playState + ' ' + d.getAnimations().length);
    a.persist();
    log.push(a.replaceState + ' ' + d.getAnimations().length);
    b.cancel();
    log.push(getComputedStyle(d).opacity);
    a.cancel();
    o['replaced'] = told();
  }
  {
    const a = d.animate({ opacity: [0, 1] }, 1000);
    await a.ready;
    a.playbackRate = 2;
    log.push(a.playbackRate + ' ' + a.pending);
    a.updatePlaybackRate(4);
    log.push(a.playbackRate + ' ' + a.pending);
    await a.ready;
    log.push(a.playbackRate + ' ' + a.pending);
    a.pause();
    a.updatePlaybackRate(8);
    log.push(a.playbackRate + ' ' + a.pending);
    a.currentTime = 500;
    log.push(a.playbackRate + ' ' + a.pending + ' ' + a.currentTime + ' ' + a.playState);
    a.startTime = document.timeline.currentTime;
    log.push(a.playbackRate + ' ' + a.pending + ' ' + a.currentTime + ' ' + a.playState);
    a.startTime = null;
    log.push(a.playbackRate + ' ' + a.pending + ' ' + a.currentTime + ' ' + a.playState);
    a.timeline = null;
    log.push(a.playState + ' ' + a.currentTime + ' ' + a.timeline);
    a.timeline = document.timeline;
    log.push(a.playState + ' ' + a.currentTime + ' ' + (a.timeline === document.timeline));
    a.effect = null;
    log.push(a.playState + ' ' + a.currentTime + ' ' + a.effect);
    a.cancel();
    o['rates'] = told();
  }
  {
    const times = [];
    const t0 = document.timeline.currentTime;
    const t1 = document.timeline.currentTime;
    await frame();
    let inside;
    await new Promise((done) => requestAnimationFrame((now) => { inside = now === document.timeline.currentTime; done(); }));
    const a = d.animate({ opacity: [0, 1] }, 1000);
    const now = document.timeline.currentTime;
    await a.ready;
    log.push([t0 === t1, inside, a.startTime >= now, a.startTime - now < 40, a.timeline === document.timeline].join());
    const late = new DocumentTimeline({ originTime: 100 });
    log.push(String(Math.abs(late.currentTime - (document.timeline.currentTime - 100)) < 1e-6));
    a.cancel();
    o['timeline'] = told();
  }
  return o;
})()
