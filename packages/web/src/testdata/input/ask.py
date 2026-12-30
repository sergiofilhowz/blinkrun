#!/usr/bin/env python3
"""Asks Chromium what it makes of the steps in a case file, and writes its answers into the file.

    testdata/input/ask.py testdata/input/typing.txt [...]

A file has cases like this one; empty lines stand between them:

    # a name
    <p>ab|c</p>
    > Enter
    <p>ab</p><p>|c</p>

`|` is the caret, `[` the anchor and `]` the focus of the selection. The markup goes into an editable element; after a `!` it is a
page whose element with the id `a` counts, a field as well. A step is a key as Playwright names it, `'text` typed by keys, `+text` put in
as an input method does, or `:command value` for `execCommand`, whose answer begins with `false ` when that was its value.
The lines after a step are the answer. A name with ` ~ why` is a case in which our engine differs and may. `src/input_cases.test.kova` runs the same steps in our engine.
"""
import json, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[5]
PAGE = "<!doctype html><style>body,p,ul,ol,h1,h2,blockquote,pre{margin:0}body{font:20px/20px monospace}img{width:20px;height:20px}</style>"
HOST = '<div id="a" contenteditable style="position:relative;left:0px;top:0px;width:700px;height:500px">%s</div>'

SETUP = r"""(() => {
  const root = document.querySelector('[id=a]'), field = root.selectionStart !== undefined
  let at = {}
  if (field) {
    let text = root.value, a = text.search(/[|[]/), caret = text.includes('|')
    let f = caret ? a : text.search(/\]/)
    text = text.replace(/[|[\]]/g, '')
    if (!caret) { if (f > a) f -= 1; else if (a >= 0) a -= 1 }
    root.focus()
    if (root.localName === 'textarea') root.defaultValue = text; else root.setAttribute('value', text)
    root.setSelectionRange(Math.min(a, f), Math.max(a, f), f < a ? 'backward' : 'forward')
  } else {
    const walk = document.createTreeWalker(document, NodeFilter.SHOW_TEXT)
    const texts = []
    while (walk.nextNode()) texts.push(walk.currentNode)
    for (const text of texts) for (;;) {
      const i = text.data.search(/[|[\]]/)
      if (i < 0) break
      const mark = text.data[i]
      let place
      if (text.data.length === 1) {
        place = [text.parentNode, [...text.parentNode.childNodes].indexOf(text)]
        text.remove()
      } else {
        text.deleteData(i, 1)
        place = [text, i]
      }
      if (mark !== ']') at.anchor = place
      if (mark !== '[') at.focus = place
      if (!text.isConnected) break
    }
    root.focus()
    if (at.anchor) getSelection().setBaseAndExtent(...at.anchor, ...at.focus)
  }
})()"""

SHOW = r"""(() => {
  const root = document.querySelector('[id=a]'), field = root.selectionStart !== undefined
  const esc = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/\u00a0/g, '&nbsp;').replace(/\n/g, '\\n')
  if (field) {
    const s = root.selectionStart, e = root.selectionEnd, back = root.selectionDirection === 'backward', v = root.value
    if (document.activeElement !== root) return esc(v)
    return s === e ? esc(v.slice(0, s)) + '|' + esc(v.slice(s)) : esc(v.slice(0, s)) + (back ? ']' : '[') + esc(v.slice(s, e)) + (back ? '[' : ']') + esc(v.slice(e))
  }
  const s = getSelection()
  const mark = (node, i) => !s.rangeCount ? '' : s.isCollapsed ? (s.anchorNode === node && s.anchorOffset === i ? '|' : '')
    : (s.anchorNode === node && s.anchorOffset === i ? '[' : '') + (s.focusNode === node && s.focusOffset === i ? ']' : '')
  const show = (node) => {
    if (node.nodeType === 3) {
      let out = ''
      for (let i = 0; i <= node.data.length; i++) out += mark(node, i) + esc(node.data[i] ?? '')
      return out
    }
    if (node.nodeType !== 1) return ''
    const attributes = [...node.attributes].map((a) => ` ${a.name}="${a.value}"`).join('')
    if (['br', 'img', 'hr', 'input'].includes(node.localName)) return `<${node.localName}${attributes}>`
    return `<${node.localName}${attributes}>${inner(node)}</${node.localName}>`
  }
  const inner = (node) => [...node.childNodes].map((n, i) => mark(node, i) + show(n)).join('') + mark(node, node.childNodes.length)
  return inner(root)
})()"""


def action(step):
    if step.startswith("'"):
        return ["type", step[1:]]
    if step.startswith("+"):
        return ["insert", step[1:].replace("\\n", "\n")]
    if step.startswith(":"):
        name, _, value = step[1:].partition(" ")
        return ["eval", "globalThis.last = document.execCommand(%s, false, %s)" % (json.dumps(name), json.dumps(value) if value else "null")]
    return ["press", step]


def cases(text):
    for block in text.split("\n\n"):
        lines = [line for line in block.split("\n") if line]
        if len(lines) < 2:
            continue
        yield lines[0], lines[1], [line[2:] for line in lines[2:] if line.startswith("> ")]


for name in sys.argv[1:]:
    file = Path(name)
    all_cases = list(cases(file.read_text()))
    jobs = []
    for _, html, steps in all_cases:
        actions = [["eval", SETUP], ["eval", SHOW]]
        for step in steps:
            actions += [["eval", "globalThis.last = true"], action(step), ["eval", "(globalThis.last ? '' : 'false ') + " + SHOW]]
        jobs.append(json.dumps({"html": PAGE + (html[1:] if html.startswith("!") else HOST % html), "actions": actions}))
    answers = subprocess.run([ROOT / "tools/oracle/oracle.sh"], input="\n".join(jobs) + "\n", capture_output=True, text=True, check=True).stdout.splitlines()
    out = []
    for (title, html, steps), answer in zip(all_cases, answers):
        found = json.loads(answer)
        values = [v for v in found.get("steps", []) if isinstance(v, str)]
        if len(values) != len(steps) + 1:
            print(title, found, file=sys.stderr)
        lines = [title, html]
        for step, value in zip(steps, values[1:]):
            lines += ["> " + step, value]
        out.append("\n".join(lines))
    file.write_text("\n\n".join(out) + "\n")
