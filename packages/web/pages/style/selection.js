{...(() => {
const out = {};
const vals = { color:"rgb(1, 2, 3)", "background-color":"rgb(4, 5, 6)", "background-image":"linear-gradient(red, blue)", "font-size":"40px", "font-weight":"700", "font-style":"italic", "text-decoration-line":"underline","text-decoration-style":"dotted","text-decoration-color":"rgb(1, 1, 1)","text-decoration-thickness":"3px","text-underline-offset":"3px","text-underline-position":"under","text-shadow":"rgb(1, 1, 1) 1px 1px 0px","-webkit-text-fill-color":"rgb(1, 1, 2)","-webkit-text-stroke-color":"rgb(1, 1, 3)","-webkit-text-stroke-width":"3px","fill":"rgb(1, 1, 4)","stroke":"rgb(1, 1, 5)","stroke-width":"3px","stroke-dasharray":"1px, 2px","fill-opacity":"0.5","opacity":"0.5","visibility":"hidden","cursor":"pointer","outline-color":"rgb(1, 1, 6)","outline-style":"solid","outline-width":"3px","border-top-color":"rgb(1, 1, 7)","caret-color":"rgb(1, 1, 8)","letter-spacing":"3px","text-emphasis-color":"rgb(1, 1, 9)","text-emphasis-style":"dot","forced-color-adjust":"none","paint-order":"stroke","display":"block","position":"absolute","transition-duration":"3s","text-decoration-skip-ink":"none","box-shadow":"rgb(1, 1, 1) 1px 1px 0px 0px","text-align":"right","--x":"7","color-scheme":"dark","filter":"blur(1px)","line-height":"77px","text-transform":"uppercase","clip-path":"inset(1px)","-webkit-text-decorations-in-effect":"underline","zoom":"2","content":"\"x\""};
const css = (body) => { document.head.innerHTML = "<style>" + body + "</style>"; };
document.body.innerHTML = "<p id=p style='--y:9'>a<b id=b style='color:rgb(9, 9, 9);font-size:20px'>c<i id=i>d</i></b></p>";
for (const which of ["::selection"]) {
  css("");
  const plain = {}; for (const k in vals) plain[k] = getComputedStyle(p, which).getPropertyValue(k);
  css("p" + which + "{" + Object.entries(vals).map(([k, v]) => k + ":" + v).join(";") + "}");
  const own = [], below = [];
  for (const k in vals) { const v = getComputedStyle(p, which).getPropertyValue(k); if (v !== plain[k]) own.push(k + (v === vals[k] ? "" : "=" + v)); }
  for (const k in vals) { const v = getComputedStyle(b, which).getPropertyValue(k); if (v === vals[k]) below.push(k); }
  out["own " + which] = own.join(" "); out["below " + which] = below.join(" ");
}
const ask = (e, w, ...k) => k.map((x) => getComputedStyle(e, w).getPropertyValue(x)).join(" | ");
const K = ["color", "background-color", "text-decoration-line", "font-size", "text-shadow"];
const cases = {
  nocolor: "p::selection{background-color:rgb(1, 2, 3)}",
  color: "p::selection{color:rgb(1, 2, 3)} b::selection{background-color:rgb(7, 7, 7)}",
  inherit: "p::selection{color:rgb(1, 2, 3);background-color:rgb(4, 4, 4)} b::selection{color:inherit}",
  initial: "p::selection{color:rgb(1, 2, 3);background-color:rgb(4, 4, 4)} b::selection{color:initial;background-color:initial}",
  unset: "p::selection{color:rgb(1, 2, 3);background-color:rgb(4, 4, 4)} b::selection{color:unset;background-color:unset}",
  revert: "p::selection{color:rgb(1, 2, 3);background-color:rgb(4, 4, 4)} b::selection{color:revert;background-color:revert}",
  current: "p{color:rgb(5, 5, 5)} p::selection{color:currentcolor;background-color:currentcolor}",
  em: "p::selection{text-shadow:1px 1px 1em red}",
  vars: "p::selection{--y:4;color:rgb(var(--y),0,0)} b{--y:8} b::selection{background-color:rgb(var(--y),1,1)}",
  important: "p::selection{color:rgb(1, 2, 3) !important} b::selection{color:rgb(3, 2, 1)}",
  universal: "::selection{color:rgb(1, 2, 3)} ",
  above: "div::selection, body::selection{color:rgb(1, 2, 3)}",
  root: ":root::selection{color:rgb(1, 2, 3);background-color:rgb(1, 1, 1)}",
};
for (const k in cases) { css(cases[k]); out[k] = [p, b, i].map((e) => ask(e, "::selection", ...K)).join("\n"); }
// Rules that come and go under elements that stay
css("p::selection{color:rgb(1, 2, 3)}");
const look = () => [p, b, i].map((e) => ask(e, "::selection", ...K)).join("\n");
out.first = look();
p.className = "k";
css("p.k::selection{color:rgb(3, 2, 1)}");
out.classed = look();
p.className = "";
out.gone = look();
css("body::selection{background-color:rgb(8, 8, 8)} b{display:none}");
out.hidden = look();
return out; })()}
