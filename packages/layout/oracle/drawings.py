"""The question to Chromium about a page of drawings, and its answer as lines."""
import json
import sys

ASK = """(() => {
  const lines = [];
  const n = v => String(+v.toFixed(4));
  const rect = r => [r.x, r.y, r.width, r.height].map(n).join(' ');
  const matrix = m => m ? ' ' + [m.a, m.b, m.c, m.d, m.e, m.f].map(n).join(' ') : '';
  for (const e of document.querySelectorAll('svg, svg *')) {
    if (!e.id || !e.checkVisibility() || e.localName == 'symbol') continue;
    lines.push(`rect ${e.id} ${rect(e.getBoundingClientRect())}`, `count ${e.id} ${e.getClientRects().length}`);
    if (!e.getBBox) continue;
    lines.push(`bbox ${e.id} ${rect(e.getBBox())}`, `ctm ${e.id}${matrix(e.getCTM())}`,
      `screen ${e.id}${matrix(e.getScreenCTM())}`);
    if (e.localName != 'text') continue;
    const chars = [...Array(e.getNumberOfChars()).keys()].flatMap(i => [e.getStartPositionOfChar(i), e.getEndPositionOfChar(i)]);
    lines.push(`chars ${e.id} ${chars.flatMap(p => [p.x, p.y]).map(n).join(' ')}`);
  }
  for (let y = 3; y < Math.min(600, document.documentElement.scrollHeight); y += 6)
    for (let x = 3; x < 800; x += 6) {
      const e = document.elementFromPoint(x, y);
      if (e && e.closest('svg') && e.id) lines.push(`hit ${x} ${y} ${e.id}`);
    }
  return lines.join('\\n');
})()"""

if sys.argv[1] == "ask":
    print(json.dumps({"html": open(sys.argv[2]).read(), "eval": ASK}))
else:
    print(json.loads(sys.stdin.readline())["eval"])
