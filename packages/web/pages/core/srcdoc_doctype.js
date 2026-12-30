(async () => { const out = {};
  for (const [name, text] of Object.entries({ none: '<p>x', bad: '<!DOCTYPE {{x}}><p>x', old: '<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 3.2//EN"><p>x', limited: '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "x"><p>x', good: '<!DOCTYPE html><p>x', note: '\n<!-- <!doctype html> --> <!DOCTYPE a><p>x', cut: '<!DOCTYPE a PUBLIC "b>c">d', open: '<!DOCTYPE a', script: '<!DOCTYPE a><script>document.title = document.compatMode</script>' })) {
    const f = document.createElement('iframe'); f.srcdoc = text; const l = new Promise((r) => f.onload = r); document.body.append(f); await l; const d = f.contentDocument;
    out[name] = [d.compatMode, d.title, d.doctype && [d.doctype.name, d.doctype.publicId], d.documentElement.outerHTML, d.childNodes.length];
  } return out; })()
