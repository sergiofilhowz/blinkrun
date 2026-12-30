(async () => { const out = {}; const css = 'data:text/css,p{color:rgb(1,2,3)}';
  const tail = '<p id=p>x</p><script>const l = document.getElementById("l"); parent.told = [l && !!l.sheet, getComputedStyle(p).color, document.styleSheets.length].join()</script>';
  for (const [name, html] of Object.entries({
    link: `<link id=l rel=stylesheet href="${css}">`, two: `<link rel=stylesheet href="${css}"><link id=l rel=stylesheet href="${css}">`,
    importLink: `<style>@import "data:text/css,b{}";</style><link id=l rel=stylesheet href="${css}">`, import: `<style id=l>@import "${css}";</style>`,
    scriptBefore: `<script src="data:text/javascript,1"></script><link id=l rel=stylesheet href="${css}">`, scriptImport: `<script src="data:text/javascript,1"></script><style>@import "data:text/css,b{}";</style><link id=l rel=stylesheet href="${css}">`,
    linkImport: `<link id=l rel=stylesheet href="${css}"><style>@import "data:text/css,b{}";</style>`, disabledStyle: `<style title=i disabled>@import "data:text/css,b{}";</style><link id=l rel=stylesheet href="${css}">`,
    linkOfImports: `<link id=l rel=stylesheet href="data:text/css,@import '${css}';">`,
    scriptAfter: `<link id=l rel=stylesheet href="${css}"><script src="data:text/javascript,parent.early = document.getElementById('l').sheet ? 'there' : 'null'"></script>`,
  })) { parent.told = 'never'; const f = document.createElement('iframe'); f.srcdoc = '<!doctype html><head>' + html + '</head><body>' + tail; const l = new Promise((r) => f.onload = r); document.body.append(f); await l; out[name] = window.told + (window.early ? ' ' + window.early : ''); window.early = ''; }
  return out; })()
