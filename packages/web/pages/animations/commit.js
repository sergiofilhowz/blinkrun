(async () => {
  const o = {};
  const make = (style = '') => {
    const d = document.createElement('div');
    d.style.cssText = style;
    document.body.append(d);
    return d;
  };
  const T = (name, f) => {
    try {
      o[name] = f();
    } catch (e) {
      o[name] = '!' + e.name + ': ' + e.message;
    }
  };
  // Which comes first is up to a hash map of Blink's.
  const css = (d) => [...d.style].map((name) => `${name}: ${d.style.getPropertyValue(name)}`).sort().join('; ');
  const at = (d, frames, time, options = {}) => {
    const a = d.animate(frames, { duration: 100, ...options });
    a.pause();
    a.currentTime = time;
    return a;
  };
  T('half', () => { const d = make(); at(d, { opacity: [0, 1] }, 50).commitStyles(); return d.getAttribute('style'); });
  T('units', () => { const d = make('font-size: 10px'); at(d, { width: ['1em', '3em'], marginLeft: ['0%', '50%'] }, 50).commitStyles(); return css(d); });
  T('transform', () => { const d = make(); at(d, { transform: ['none', 'translateX(100px) scale(2)'] }, 50).commitStyles(); return css(d); });
  T('transform lists', () => { const d = make(); at(d, { transform: ['translateX(0) scale(1)', 'translateX(100px) scale(2)'] }, 50).commitStyles(); return css(d); });
  T('shorthand', () => { const d = make(); at(d, { margin: ['0px', '10px'], border: ['0px solid red', '4px solid blue'] }, 50).commitStyles(); return css(d); });
  T('colour', () => { const d = make(); at(d, { color: ['red', 'blue'], backgroundColor: ['oklab(0.5 0 0)', 'black'] }, 50).commitStyles(); return css(d); });
  T('custom', () => { const d = make(); at(d, { '--a': ['1', '2'], width: ['var(--w, 3px)', '5px'] }, 60).commitStyles(); return css(d); });
  T('over', () => { const d = make(); const a = d.animate({ opacity: [0, 0.4] }, 100); a.finish(); a.commitStyles(); return d.style.cssText + '|' + getComputedStyle(d).opacity; });
  T('over, filled', () => { const d = make(); const a = d.animate({ opacity: [0, 0.4] }, { duration: 100, fill: 'forwards' }); a.finish(); a.commitStyles(); return css(d); });
  T('before', () => { const d = make(); const a = d.animate({ opacity: [0.2, 0.4] }, { duration: 100, delay: 100 }); a.commitStyles(); return css(d); });
  T('idle', () => { const d = make(); const a = d.animate({ opacity: [0.2, 0.4] }, { duration: 100, delay: 100 }); a.cancel(); a.commitStyles(); return css(d); });
  T('below', () => { const d = make(); const a = at(d, { opacity: [0.2, 0.4] }, 50); at(d, { opacity: [0.8, 0.8] }, 50); a.commitStyles(); return css(d); });
  T('added', () => { const d = make('opacity: 0.1'); at(d, { opacity: [0.2, 0.2] }, 50); at(d, { opacity: [0.3, 0.3] }, 50, { composite: 'add' }).commitStyles(); return css(d); });
  T('added widths', () => { const d = make('width: 5px'); at(d, { width: ['10px', '20px'] }, 50, { composite: 'add' }); return getComputedStyle(d).width; });
  T('logical', () => { const d = make(); at(d, { marginInlineStart: ['0px', '10px'] }, 50).commitStyles(); return css(d); });
  T('important', () => { const d = make('opacity: 0.1 !important'); at(d, { opacity: [0.2, 0.2] }, 50).commitStyles(); return css(d); });
  T('variable', () => { const d = make('--w: 7px'); at(d, { width: ['var(--w)', 'var(--w)'], lineHeight: ['1', '2'], display: ['none', 'none'] }, 50).commitStyles(); return css(d); });
  T('inherit', () => { const d = make(); at(d, { fontSize: ['inherit', '32px'], color: ['currentcolor', 'red'] }, 50).commitStyles(); return css(d); });
  T('hidden', () => { const d = make('display:none'); at(d, { opacity: [0, 1] }, 50).commitStyles(); return css(d); });
  T('in hidden', () => { const d = make('display:none'); const e = document.createElement('p'); d.append(e); at(e, { opacity: [0, 1] }, 50).commitStyles(); return e.style.cssText; });
  T('contents', () => { const d = make('display:contents'); at(d, { opacity: [0, 1] }, 50).commitStyles(); return css(d); });
  T('styles', () => {
    const d = make();
    const s = getComputedStyle(d);
    const a = at(d, { transform: ['translateX(0px)', 'translateX(100px)'], opacity: [0, 1], width: ['0px', '100px'] }, 25);
    const seen = [s.transform, s.opacity, s.width, d.getBoundingClientRect().x, d.offsetWidth];
    a.currentTime = 75;
    seen.push(s.transform, s.opacity, s.width, d.getBoundingClientRect().x, d.offsetWidth);
    a.effect.updateTiming({ easing: 'steps(1)' });
    seen.push(s.opacity);
    a.effect.setKeyframes({ opacity: [0.5, 0.6] });
    seen.push(s.opacity, s.width);
    a.effect.composite = 'add';
    seen.push(s.opacity, a.effect.composite);
    a.effect.target = null;
    seen.push(s.opacity, a.effect.target);
    a.effect.target = d;
    seen.push(s.opacity);
    a.effect.pseudoElement = '::before';
    seen.push(s.opacity, a.effect.pseudoElement);
    a.effect = null;
    seen.push(s.opacity);
    return seen;
  });
  T('easings', () => {
    const d = make();
    const seen = [];
    for (const easing of ['ease', 'ease-in', 'ease-out', 'ease-in-out', 'cubic-bezier(0, 1.5, 1, -0.5)', 'steps(3)', 'steps(3, jump-both)', 'step-start', 'linear(0, 0.1 20%, 0.9, 1)']) {
      const a = at(d, { width: ['0px', '1000px'] }, 40, { easing });
      seen.push(getComputedStyle(d).width);
      a.cancel();
      const b = at(d, [{ width: '0px', easing }, { width: '1000px' }], 40);
      seen.push(getComputedStyle(d).width);
      b.cancel();
    }
    return seen;
  });
  T('timing', () => {
    const d = make();
    const seen = [];
    const see = (options, time) => {
      const a = at(d, { opacity: [0, 1] }, time, options);
      const t = a.effect.getComputedTiming();
      seen.push([t.progress, t.currentIteration, t.localTime, t.endTime, t.activeDuration, getComputedStyle(d).opacity].join(' '));
      a.cancel();
    };
    see({ iterations: 2.5 }, 220);
    see({ iterations: 2.5, fill: 'both' }, 300);
    see({ iterations: 3, direction: 'alternate' }, 130);
    see({ iterations: 3, direction: 'alternate-reverse' }, 130);
    see({ iterations: 1, direction: 'reverse', fill: 'forwards' }, 200);
    see({ iterationStart: 0.5 }, 30);
    see({ iterationStart: 0.5, iterations: 2 }, 70);
    see({ delay: 50 }, 20);
    see({ delay: 50, fill: 'backwards' }, 20);
    see({ delay: -50 }, 20);
    see({ endDelay: 50 }, 120);
    see({ endDelay: -50 }, 60);
    see({ endDelay: -50, fill: 'both' }, 60);
    see({ iterations: Infinity }, 1e6 + 5);
    see({ iterations: 0, fill: 'both' }, 5);
    see({ duration: 0, fill: 'both' }, 5);
    return seen;
  });
  return o;
})()
