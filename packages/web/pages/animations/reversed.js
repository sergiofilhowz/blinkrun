(() => { const out = {}; const n = (div) => div.getAnimations().map((a) => a.transitionProperty + ' ' + a.currentTime + ' ' + JSON.stringify(a.effect.getKeyframes().map((k) => k.left + '/' + k.top))).join(' ; ') + ' = ' + getComputedStyle(div).left;
const go = (name, f, g) => { const div = document.createElement('div'); document.body.append(div); div.style.cssText = 'position:absolute;left:100px;top:100px;transition:left 100s linear,top 100s linear'; getComputedStyle(div).left; div.style.left = '200px'; div.style.top = '200px'; const t = div.getAnimations(); f(t); getComputedStyle(div).left; g(t, div); out[name] = n(div); };
const K = [{ left: '100px', top: '100px' }, { left: '400px', top: '200px' }];
go('empty', (t) => t[0].effect.setKeyframes({}), (t, d) => { t[0].currentTime = 5e4; d.style.left = '100px'; });
go('empty no time', (t) => t[0].effect.setKeyframes({}), (t, d) => { d.style.left = '100px'; });
go('empty, top time', (t) => t[0].effect.setKeyframes({}), (t, d) => { t[1].currentTime = 5e4; d.style.left = '100px'; });
go('other', (t) => t[1].effect.setKeyframes(K), (t, d) => { t[0].currentTime = 5e4; d.style.left = '100px'; t[1].currentTime = 6e4; });
go('both', (t) => { t[0].effect.setKeyframes({}); t[1].effect.setKeyframes(K); }, (t, d) => { d.style.left = '100px'; t[1].currentTime = 6e4; });
go('both to 150', (t) => { t[0].effect.setKeyframes({}); t[1].effect.setKeyframes(K); }, (t, d) => { d.style.left = '150px'; t[1].currentTime = 6e4; });
go('both later', (t) => { t[0].effect.setKeyframes({}); t[1].effect.setKeyframes(K); t[1].currentTime = 1e4; }, (t, d) => { d.style.left = '100px'; t[1].currentTime = 6e4; });
return out; })()
