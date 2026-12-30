(async () => {
const log = {}, page = URL.createObjectURL(new Blob(["<p>a"], { type: "text/html" }));
  for (const [ev, target] of [["beforeunload", (f) => f.contentWindow], ["pagehide", (f) => f.contentWindow], ["unload", (f) => f.contentWindow], ["visibilitychange", (f) => f.contentDocument]]) {
    let n = 0;
    const iframe = document.body.appendChild(document.createElement("iframe"));
    iframe.src = page;
    await new Promise((done) => {
      iframe.onload = () => {
        if (++n > 3) { log[ev] = "never"; iframe.remove(); return done(); }
        target(iframe).addEventListener(ev, () => { const d = iframe.contentDocument; log[ev] = [d.childNodes.length, d.open() === d, d.childNodes.length]; iframe.remove(); done(); });
        iframe.src = "about:blank";
      };
    });
    n = 0;
    const outer = document.body.appendChild(document.createElement("iframe"));
    outer.src = page;
    await new Promise((done) => {
      outer.onload = () => {
        if (++n > 3) { log[ev + " parent"] = "never"; outer.remove(); return done(); }
        const doc = outer.contentDocument, inner = doc.body.appendChild(doc.createElement("iframe"));
        inner.src = page;
        inner.onload = () => {
          target(inner).addEventListener(ev, () => { const d = outer.contentDocument; log[ev + " parent"] = [d.childNodes.length, d.open() === d, d.childNodes.length]; outer.remove(); done(); });
          outer.src = "about:blank";
        };
      };
    });
    n = 0;
    const o2 = document.body.appendChild(document.createElement("iframe"));
    o2.src = page;
    await new Promise((done) => {
      o2.onload = () => {
        const doc = o2.contentDocument, inner = doc.body.appendChild(doc.createElement("iframe"));
        inner.src = page;
        inner.onload = () => {
          if (++n > 3) { log[ev + " child"] = "never"; o2.remove(); return done(); }
          target(inner).addEventListener(ev, () => { const d = o2.contentDocument; log[ev + " child"] = [d.childNodes.length, d.open() === d, d.childNodes.length]; o2.remove(); done(); });
          inner.src = "about:blank";
        };
      };
    });
  }
  return log;
})()
