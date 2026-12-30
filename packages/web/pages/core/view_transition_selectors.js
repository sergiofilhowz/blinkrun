(async () => { const out = {}; const r = document.documentElement;
const T = s => { try { return String(r.matches(s)) } catch (e) { return e.name } };
const S = s => { try { document.body.matches(s); return 'ok' } catch (e) { return e.name } };
for (const s of [':active-view-transition', ':active-view-transition()', ':active-view-transition-type', ':active-view-transition-type()', ':active-view-transition-type(a)', ':active-view-transition-type(a, b)', ':active-view-transition-type(a b)', ':active-view-transition-type(*)', ':active-view-transition-type(none)', ':active-view-transition-type(a,)', ':active-view-transition-type("a")', ':active-view-transition-type(initial)', ':active-view-transition-type(default)', ':active-view-transition-type(-ua-x)', ':active-view-transition-type(--x)', ':active-view-transition-type(1a)', ':ACTIVE-VIEW-TRANSITION-TYPE( a , B )', ':not(:active-view-transition)', ':is(:active-view-transition-type(a b), html)', ':active-view-transition-type(auto)', ':active-view-transition-type(none, a)', ':active-view-transition-type(inherit)', ':active-view-transition-type(a, a)', ':active-view-transition-type(\\31 a)'])
  { out['0 ' + s] = T(s); const st = document.createElement('style'); st.textContent = s + '{color:red}'; document.head.append(st); out['text ' + s] = st.sheet.cssRules.length ? st.sheet.cssRules[0].selectorText : 'dropped'; st.remove(); }
const st = document.createElement('style'); st.textContent = 'body{color:rgb(1,1,1)} :active-view-transition{--a:1} :active-view-transition-type(slide,x){--b:1} :active-view-transition-type(late) body{color:rgb(9,9,9)} :active-view-transition{--c:1} html{--c:2} :active-view-transition-type(slide){--d:1} html.k{--d:2}.k:root{--d:3}'; document.head.append(st);
r.className = 'k';
const cs = () => ['--a','--b','--c','--d'].map(n => getComputedStyle(r).getPropertyValue(n) || '-').join(' ') + ' ' + getComputedStyle(document.body).color;
out.before = cs();
if (document.startViewTransition) {
  const t = document.startViewTransition({ update() { }, types: ['slide', 'left'] });
  out.inside0 = [T(':active-view-transition'), T(':active-view-transition-type(slide, x)'), T(':active-view-transition-type(none)'), T(':active-view-transition-type(SLIDE)'), cs()].join('|');
  await t.ready.catch(() => {});
  out.body = String(document.body.matches(':active-view-transition'));
  t.types.add('late'); out.late = T(':active-view-transition-type(late)') + cs();
  t.types.delete('slide'); out.del = T(':active-view-transition-type(slide)') + cs();
  t.types.add('none'); out.none = T(':active-view-transition-type(none)');
  t.skipTransition(); await t.finished.catch(() => {}); out.after = T(':active-view-transition') + T(':active-view-transition-type(late)') + cs();
}
return out })()
