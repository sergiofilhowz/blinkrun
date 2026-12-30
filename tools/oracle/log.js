// The event log of `actions` jobs, for Chromium and for our own engine alike: an expression whose value is a function. Called
// with {types?, prevent?, selection?} it listens on the window and gives an array that fills with one line per event.
(({ types, prevent = [], selection = false } = {}) => {
  const all = ('focus blur focusin focusout input beforeinput change select selectstart selectionchange submit reset formdata invalid cancel close beforetoggle toggle command '
    + 'keydown keypress keyup mousedown mouseup mousemove mouseover mouseout mouseenter mouseleave click dblclick auxclick contextmenu wheel scroll scrollend '
    + 'pointerdown pointerup pointermove pointerover pointerout pointerenter pointerleave pointercancel gotpointercapture lostpointercapture '
    + 'touchstart touchend touchmove touchcancel dragstart drag dragenter dragleave dragover drop dragend copy cut paste beforecopy beforecut beforepaste '
    + 'compositionstart compositionupdate compositionend textInput search').split(' ')
  const lines = []
  const name = (t) => t === null ? 'null' : t === undefined ? '-' : t === window ? 'window' : t === document ? 'document' : t.nodeType === 3 ? '#text' : t.nodeType === 11 ? '#shadow' : t.id || (t.localName ?? String(t))
  const flags = (e) => (e.ctrlKey ? 'C' : '') + (e.shiftKey ? 'S' : '') + (e.altKey ? 'A' : '') + (e.metaKey ? 'M' : '')
  const place = (node, offset) => name(node) + (node && node.nodeType === 3 ? `(${name(node.parentNode)})` : '') + ':' + offset
  const range = (r) => `${place(r.startContainer, r.startOffset)}-${place(r.endContainer, r.endOffset)}`
  const describe = (e) => {
    const out = [e.type, name(e.composedPath()[0])]
    if (!e.isTrusted) out.push('untrusted')
    if (!e.bubbles) out.push('!b')
    if (!e.cancelable) out.push('!c')
    if (!e.composed) out.push('!s')
    if (e instanceof MouseEvent) {
      out.push(`${e.clientX},${e.clientY}`, `b${e.button}/${e.buttons}`, `d${e.detail}`)
      if (e instanceof PointerEvent) out.push(`${e.pointerType}${e.isPrimary ? '' : '!'}`, `p${Math.round(e.pressure * 100) / 100}`, `${e.width}x${e.height}`)
      if (e.relatedTarget) out.push('from ' + name(e.relatedTarget))
      if (e.movementX || e.movementY) out.push(`m${e.movementX},${e.movementY}`)
      if (e instanceof WheelEvent) out.push(`w${e.deltaX},${e.deltaY},${e.deltaMode}`)
      if (e instanceof DragEvent) out.push(`[${[...e.dataTransfer.types]}] ${e.dataTransfer.effectAllowed}/${e.dataTransfer.dropEffect}`)
    }
    if (e instanceof KeyboardEvent) out.push(JSON.stringify(e.key), e.code || '-', `${e.keyCode}/${e.charCode}`, ...(e.location ? ['l' + e.location] : []), ...(e.repeat ? ['repeat'] : []))
    if (e instanceof MouseEvent || e instanceof KeyboardEvent || (globalThis.TouchEvent && e instanceof TouchEvent)) if (flags(e)) out.push(flags(e))
    if (e instanceof InputEvent) {
      out.push(e.inputType, JSON.stringify(e.data), ...(e.isComposing ? ['composing'] : []))
      if (e.dataTransfer) out.push(`dt[${[...e.dataTransfer.types]}]`)
      const ranges = e.getTargetRanges()
      if (ranges.length) out.push(ranges.map(range).join(' '))
    }
    if (e instanceof CompositionEvent) out.push(JSON.stringify(e.data))
    if (e instanceof FocusEvent) out.push('rel ' + name(e.relatedTarget))
    if (globalThis.TouchEvent && e instanceof TouchEvent) out.push([e.touches, e.targetTouches, e.changedTouches].map((l) => [...l].map((t) => `${t.identifier}@${t.clientX},${t.clientY}`).join('+')).join('/'))
    if (e instanceof ClipboardEvent) out.push(`[${[...(e.clipboardData?.types ?? [])]}]`)
    if (e instanceof SubmitEvent) out.push('by ' + name(e.submitter))
    if (globalThis.ToggleEvent && e instanceof ToggleEvent) out.push(`${e.oldState}>${e.newState}`)
    if (selection) {
      const s = getSelection(), a = document.activeElement
      if (s.rangeCount) out.push(`sel ${place(s.anchorNode, s.anchorOffset)}~${place(s.focusNode, s.focusOffset)}`)
      if (a && typeof a.selectionStart === 'number') out.push(`field ${a.selectionStart},${a.selectionEnd},${a.selectionDirection}`)
    }
    return out.join(' ')
  }
  for (const type of types ?? all) window.addEventListener(type, (e) => {
    lines.push(describe(e))
    if (prevent.includes(type)) e.preventDefault()
  }, { capture: true, passive: false })
  return lines
})
