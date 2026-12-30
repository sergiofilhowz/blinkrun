(async () => {
  // When a style element gets another sheet object, and how often it says `load`.
  const out = {};
  const wait = () => new Promise((done) => setTimeout(done, 30));
  const changes = {
    comment: (s) => s.append(document.createComment('x')),
    empty_text: (s) => s.append(''),
    empty_fragment: (s) => s.append(document.createDocumentFragment()),
    same_text: (s) => { s.textContent = s.textContent; },
    same_data: (s) => { s.firstChild.data = s.firstChild.data; },
    data: (s) => { s.firstChild.data = 'b{color:red}'; },
    append_nothing: (s) => s.firstChild.appendData(''),
    normalize: (s) => s.normalize(),
    split_normalize: (s) => { s.firstChild.splitText(2); s.normalize(); },
    element: (s) => s.append(document.createElement('i')),
    in_element: (s) => { s.lastChild.before(document.createElement('i')); s.lastElementChild.append('p{}'); },
    media: (s) => { s.media = 'print'; },
    media_same: (s) => { s.media = s.media; },
    type: (s) => { s.type = 'text/css'; },
    type_other: (s) => { s.type = 'x'; },
    type_back: (s) => { s.type = 'x'; s.type = 'text/css'; },
    type_case: (s) => { s.type = 'TEXT/css'; },
    type_spaces: (s) => { s.type = ' text/css'; },
    title: (s) => { s.title = 't'; },
    class: (s) => { s.className = 't'; },
    nonce: (s) => { s.nonce = 't'; },
    moved: (s) => document.body.append(s),
    removed: (s) => s.remove(),
    rule_then_same: (s) => { s.sheet.insertRule('u{}'); s.textContent = s.textContent; },
    twice: (s) => { s.append('p{}'); s.append('u{}'); },
    disabled_then_text: (s) => { s.disabled = true; s.append('p{}'); },
  };
  for (const svg of [false, true]) for (const [name, change] of Object.entries(changes)) {
    const style = svg ? document.createElementNS('http://www.w3.org/2000/svg', 'style') : document.createElement('style');
    style.append('a{color:red}', 'i{color:red}');
    let loads = 0;
    style.addEventListener('load', () => { loads++; });
    document.head.append(style);
    const before = style.sheet;
    await wait();
    const first = loads;
    let error = '';
    try { change(style); } catch (e) { error = e.name; }
    const after = style.sheet;
    await wait();
    out[`${svg ? 'svg ' : ''}${name}`] = `${after === before ? 'same' : after ? 'another' : 'none'} rules=${after ? after.cssRules.length : '-'} media=${after ? after.media.mediaText : '-'} title=${after ? after.title : '-'} disabled=${after ? after.disabled : '-'} old=${before.ownerNode ? 'owned' : 'free'} ${first ? 'told' : 'silent'}, then ${loads > first ? 'told' : 'silent'}${error}`;
    style.remove();
  }
  for (const tag of ['svg', 'html']) {
    const style = tag === 'svg' ? document.createElementNS('http://www.w3.org/2000/svg', 'style') : document.createElement('style');
    out[`${tag} attributes`] = `${style.type}|${style.media}|${style.title}|${style.getAttribute('media')}`;
    document.head.append(style);
    out[`${tag} empty`] = `${style.sheet && style.sheet.type} ${style.sheet && style.sheet.cssRules.length}`;
    style.append('p{}');
    style.remove();
  }
  return out;
})()
