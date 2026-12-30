(async () => {
  // Which slots hear `slotchange`, when, and in which order.
  const out = {}, said = [];
  const rest = () => new Promise((r) => setTimeout(r));
  const make = (inner, mode = 'open', slotAssignment = 'named') => {
    const host = document.body.appendChild(document.createElement('div'));
    const root = host.attachShadow({ mode, slotAssignment }); root.innerHTML = inner;
    root.addEventListener('slotchange', (e) => said.push(`${e.target.id}${e.eventPhase}${e.bubbles}${e.composed}[${e.target.assignedNodes().map((n) => n.id || n.data || n.localName).join()}]`));
    return { host, root, slot: (id) => root.getElementById(id) };
  };
  const of = async (key, act) => { try { await act(); } catch (e) { said.push(`${e.name}: ${e.message}`); } await rest(); out[key] = said.splice(0).join(' '); };
  const el = (id, slot) => { const e = document.createElement('b'); e.id = id; if (slot) e.slot = slot; return e; };
  let t;
  // By name.
  await of('first', () => { t = make('<slot id=s></slot><slot id=n name=n></slot><slot id=m name=n></slot>'); t.host.append(el('a'), el('b', 'n')); });
  await of('leaves', () => t.host.firstChild.remove());
  await of('renamed', () => { t.host.firstChild.slot = ''; });
  await of('back_at_once', () => { const e = t.host.firstChild; e.remove(); t.host.append(e); });
  await of('order', () => { t.host.append(el('c'), el('d')); t.host.prepend(t.host.lastChild); });
  await of('slot_goes', () => t.slot('s').remove());
  await of('slot_comes', () => { const s = document.createElement('slot'); s.id = 'q'; t.root.prepend(s); });
  await of('slot_before', () => { const s = document.createElement('slot'); s.id = 'p'; t.root.prepend(s); });
  await of('slot_named', () => { t.slot('p').name = 'zz'; });
  await of('slot_in_a_box_goes', () => { const d = document.createElement('div'); d.append(t.slot('q')); t.root.append(d); });
  await of('box_goes', () => { window.gone = t.root.querySelector('div'); window.gone.remove(); });
  await of('gone_shows', () => said.push(window.gone.firstChild.assignedNodes().length, t.host.firstChild.assignedSlot));
  await of('box_with_two', () => { window.gone.innerHTML = '<slot id=x></slot><slot id=y name=n></slot>'; t.host.append(el('e', 'n')); t.root.append(window.gone); });
  await of('box_with_two_goes', () => window.gone.remove());
  await of('text', () => { t = make('<slot id=s></slot>'); t.host.append('one', 'two'); });
  await of('text_data', () => { t.host.firstChild.data = 'three'; });
  await of('normalize', () => t.host.normalize());
  await of('comment', () => t.host.append(document.createComment('c')));
  await of('host_moves', () => document.body.append(t.host));
  await of('host_goes', () => t.host.remove());
  await of('loose', () => t.host.append('four'));
  // What a slot shows when it has nothing.
  await of('fallback', () => { t = make('<slot id=s></slot>'); t.slot('s').append('x'); });
  await of('fallback_leaves', () => t.slot('s').firstChild.remove());
  await of('fallback_hidden', async () => { t.host.append('a'); await rest(); said.push('|'); t.slot('s').append('y'); });
  await of('markup', () => { t = make('<slot id=s><i></i></slot>'); });
  await of('nested', () => { t = make('<div id=in><slot id=s></slot></div>'); const inner = t.root.getElementById('in').attachShadow({ mode: 'open' }); inner.innerHTML = '<slot id=deep></slot>'; inner.addEventListener('slotchange', (e) => said.push(`inner ${e.target.id} ${e.target.assignedNodes({ flatten: true }).length}`)); t.host.append('a'); });
  await of('nested_fallback', () => { t.host.firstChild.remove(); });
  await of('replaced', () => { t.host.replaceChildren(el('r'), el('q')); });
  await of('inner_html', () => { t.root.innerHTML = '<slot id=new></slot>'; });
  // By hand.
  await of('manual_nothing', () => { t = make('<slot id=s></slot><slot id=u></slot>', 'open', 'manual'); t.host.append(el('a'), el('b'), 'c'); });
  const [a, b, c] = t.host.childNodes;
  await of('assign', () => t.slot('s').assign(a, b, a));
  await of('assign_same', () => t.slot('s').assign(a, b));
  await of('assign_order', () => t.slot('s').assign(b, a));
  await of('assign_there_and_back', () => { t.slot('s').assign(); t.slot('s').assign(b, a); });
  await of('assign_to_other', () => t.slot('u').assign(a, c));
  await of('assign_other_first', () => { t.slot('u').assign(); t.slot('s').assign(c); });
  await of('assign_not_child', () => t.slot('s').assign(document.body, el('z')));
  await of('assign_child_comes', () => { const e = el('late'); t.slot('s').assign(e); t.host.append(e); });
  await of('assign_child_goes', () => t.host.lastChild.remove());
  await of('assign_loose_slot', () => { const s = document.createElement('slot'); s.id = 'l'; window.loose = s; s.assign(a); });
  await of('loose_slot_comes', () => t.root.append(window.loose));
  await of('loose_slot_goes', () => window.loose.remove());
  await of('loose_shows', () => said.push(window.loose.assignedNodes().length));
  const o = make('<slot id=far></slot>', 'open', 'manual');
  await of('across', () => { t.slot('s').assign(b); o.slot('far').assign(b); });
  await of('across_shows', () => { o.host.append(b); });
  await of('across_back', () => { t.slot('s').assign(b); });
  await of('across_home', () => { t.host.append(b); });
  // Who has what, where a slot or a node is not at home, or comes later.
  const has = (...slots) => said.push('has', ...slots.map((x) => `${x.id}(${x.assignedNodes().map((n) => n.id || n.data).join()})`), '|');
  await of('across_has', () => has(t.slot('s'), o.slot('far')));
  await of('across_taken', async () => { o.slot('far').assign(b); o.host.append(b); await rest(); has(t.slot('s'), o.slot('far')); t.slot('s').assign(b); await rest(); t.host.append(b); has(t.slot('s'), o.slot('far')); });
  await of('strangers', async () => { t.slot('s').assign(a, el('no')); await rest(); said.push('|'); t.slot('s').assign(a); await rest(); said.push('|'); t.slot('s').assign(el('no'), a); });
  await of('loose_comes_again', async () => { window.loose.assign(a); t.root.prepend(window.loose); has(window.loose, t.slot('s')); await rest(); t.host.append(el('new')); has(window.loose, t.slot('s')); });
  await of('loose_in_a_box', async () => { const d = document.createElement('div'); d.append(window.loose); t.root.append(d); has(window.loose); await rest(); d.remove(); has(window.loose); });
  await of('manual_fallback', async () => { t.slot('u').append('f'); await rest(); t.slot('u').firstChild.remove(); });
  await of('manual_host_turns', async () => { t.slot('s').assign(a, b); await rest(); said.push('|'); t.host.append(a); });
  await of('manual_leaves_and_back', async () => { a.remove(); t.host.append(a); await rest(); has(t.slot('s')); });
  await of('manual_name', () => { a.slot = 'u'; t.slot('s').name = 'x'; });
  for (const [k, v] of Object.entries({ attr: document.createAttribute('x'), comment: document.createComment(''), doc: document, fragment: document.createDocumentFragment(), text: 'x', nothing: null, cdata: new DOMParser().parseFromString('<a><![CDATA[x]]></a>', 'text/xml').documentElement.firstChild })) await of('wrong_' + k, () => t.slot('s').assign(a, v));
  await of('named_assign', () => { t = make('<slot id=s></slot>'); const e = el('a'); t.host.append(e); t.slot('s').assign(e); });
  await of('named_assign_alone', () => { t.slot('s').assign(el('n')); t.slot('s').assign(); });
  // Observers and jobs beside it.
  await of('turns', () => {
    t = make('<slot id=s></slot>'); new MutationObserver((l) => said.push(`records${l.length}`)).observe(t.host, { childList: true });
    Promise.resolve().then(() => said.push('job1')); t.host.append('a'); Promise.resolve().then(() => said.push('job2')); said.push('sync');
  });
  await of('in_listener', () => { let n = 0; t.root.addEventListener('slotchange', () => { if (n++ < 2) t.host.append('more'); }); t.host.append('b'); });
  await of('property', () => { t.slot('s').onslotchange = (e) => said.push('on', e.constructor.name, e.isTrusted, e.cancelable); t.host.append('c'); });
  return out;
})()
