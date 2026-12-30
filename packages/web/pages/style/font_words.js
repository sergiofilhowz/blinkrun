(() => { const out = {}; const d = document.createElement('div'); document.body.append(d);
for (const v of ['normal','none','small-caps','small-caps tabular-nums','sub jis78 small-caps historical-forms']) { d.style.cssText = 'font-variant: ' + v; out[v] = [...d.style].join(' '); d.style.cssText = ''; d.style.fontVariant = v; out['set ' + v] = [...d.style].join(' ');
 d.style.cssText = 'font-variant: ' + v + '; font-variant-position: super'; out['then ' + v] = d.style.cssText; }
for (const v of ['"wght"','"wght" 1','"wght" on','"wght" calc(0/0)','"wght", "wdth" 5']) { d.style.cssText = 'font-variation-settings:' + v; out['s ' + v] = d.style.cssText; }
for (const v of ['ui-serif','"ui-serif"','"serif"','"emoji"','"fangsong"','fangsong','emoji','ui-rounded','"system-ui"','"math"','"-webkit-body"','"-webkit-standard"','"default"','"inherit"','"initial"','"a b"','"ab"']) { d.style.cssText = 'font-family:' + v; out['f ' + v] = d.style.cssText + getComputedStyle(d).fontFamily; }
return out; })()
