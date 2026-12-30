(() => { const out = {}; const box = document.createElement('div'); document.body.append(box);
const P = ['direction','padding-inline-start','padding-left','padding-right','padding-inline-end','text-align','unicode-bidi','display','width','height','cursor','overflow'];
const say = (k, h) => { box.innerHTML = h; const i = box.querySelector('input'); const c = getComputedStyle(i); out[k] = P.map(p => c.getPropertyValue(p)).join(' | '); };
for (const t of ['date','datetime-local','month','time','week','text','number','range','color','tel','email','url','search','password','checkbox','button','file']) for (const d of ['ltr','rtl','auto','']) { say(t + ' dir=' + d, `<input type="${t}" ${d ? 'dir="' + d + '"' : ''}>`); }
for (const t of ['date','datetime-local','month','time','week']) { say(t + ' in rtl', `<div dir="rtl"><input type="${t}"></div>`); say(t + ' styled', `<input type="${t}" style="direction:rtl">`); say(t + ' in styled', `<div style="direction:rtl"><input type="${t}"></div>`); say(t + ' ltr in rtl', `<div dir="rtl"><input type="${t}" dir="ltr"></div>`); }
return out; })()
