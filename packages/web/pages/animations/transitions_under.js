(() => { const out = {}; const st = document.createElement('style'); st.textContent = '@keyframes q{from{opacity:.1}to{opacity:.9}} @keyframes w{from{width:10px}to{width:90px}} @keyframes o{from{opacity:.5}to{opacity:.6}}'; document.head.append(st);
let d; const n = () => d.getAnimations().map((a) => a.constructor.name.slice(3) + (a.transitionProperty || a.animationName) + (a.transitionProperty ? a.effect.getKeyframes().map((k) => k.opacity || k.width).join('>') : '')).join() + ' ' + getComputedStyle(d).opacity + ' ' + getComputedStyle(d).width;
const go = (name, base, ...steps) => { d = document.createElement('div'); document.body.append(d); d.style.cssText = 'width:50px;opacity:1;transition:opacity 100s linear, width 100s linear;' + base; const l = [n()]; for (const s of steps) { s(d); l.push(n()); } out[name] = l.join(' | '); d.remove(); };
const S = (k, v) => (e) => { e.style[k] = v; };
const half = 'q 100s -50s linear';
go('begin', '', S('animation', half)); go('begin and end', '', S('animation', half), S('animation', ''));
go('changed under', '', S('animation', half), S('opacity', '.3'), S('animation', '')); go('changed with end', '', S('animation', half), (e) => { e.style.opacity = '.3'; e.style.animation = ''; });
go('changed with begin', '', (e) => { e.style.opacity = '.3'; e.style.animation = half; }); go('change then begin', '', S('opacity', '.3'), S('animation', half), S('animation', ''));
go('swap', '', S('animation', half), S('animation', 'o 100s -50s linear'), S('animation', '')); go('other', '', S('animation', half), S('width', '80px'), S('animation', 'w 100s -50s linear'));
go('waapi', '', (e) => { e.an = e.animate({ opacity: [0, .4] }, { duration: 1e5, delay: -5e4 }); }, S('opacity', '.3'), (e) => e.an.cancel()); go('waapi with end', '', (e) => { e.an = e.animate({ opacity: [0, .4] }, { duration: 1e5, delay: -5e4 }); }, (e) => { e.style.opacity = '.3'; e.an.cancel(); });
go('waapi begins with change', '', (e) => { e.style.opacity = '.3'; e.animate({ opacity: [0, .4] }, { duration: 1e5, delay: -5e4 }); });
go('waapi add', '', (e) => { e.an = e.animate({ width: '30px' }, { duration: 1e5, delay: -5e4, composite: 'add' }); }, S('width', '100px'), (e) => e.an.cancel());
go('important', '', S('animation', half), (e) => e.style.setProperty('opacity', '.3', 'important'), (e) => e.style.setProperty('opacity', '.7', 'important'), S('animation', ''));
go('paused', '', S('animation', half + ' paused'), S('animationPlayState', 'running'), S('opacity', '.2')); go('delay grows', '', S('animation', half), S('animationDelay', '5s'), S('animationDelay', '-50s'));
go('transition on after', 'transition:none', S('animation', half), S('transition', 'opacity 100s linear'), S('opacity', '.4'), S('animation', '')); go('fills', '', S('animation', 'q 100s -200s linear forwards'), S('opacity', '.2'), S('animation', ''));
go('two', '', S('animation', half + ', o 100s -50s linear'), S('animation', half), S('animation', '')); go('neutral', '', S('animation', half), S('opacity', '.5'), S('opacity', '.6'));
st.textContent += ' .c{opacity:.2} .c.on{animation:q 100s -50s linear;opacity:.8}'; go('class', 'opacity:', (e) => { e.className = 'c'; }, (e) => { e.className = 'c on'; }, (e) => { e.className = 'c'; });
return out; })()
