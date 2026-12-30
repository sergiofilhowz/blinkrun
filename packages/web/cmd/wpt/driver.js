// The suite's `testdriver-vendor.js`: what a test asks of WebDriver becomes steps of a mouse, a keyboard and fingers, which
// `__perform(step)` does one after the other: `cmd/wpt/driver.kova` here, `chromium.mjs` in Chromium.
(() => {
  const NAMES = {
    E001: 'Cancel', E002: 'Help', E003: 'Backspace', E004: 'Tab', E005: 'Clear', E006: 'Enter', E007: 'Enter', E008: 'Shift',
    E009: 'Control', E00A: 'Alt', E00B: 'Pause', E00C: 'Escape', E00D: ' ', E00E: 'PageUp', E00F: 'PageDown', E010: 'End',
    E011: 'Home', E012: 'ArrowLeft', E013: 'ArrowUp', E014: 'ArrowRight', E015: 'ArrowDown', E016: 'Insert', E017: 'Delete',
    E03D: 'Meta', E050: 'Shift', E051: 'Control', E052: 'Alt', E053: 'Meta',
  }
  const keyOf = (c) => {
    const code = c.codePointAt(0)
    if (code >= 0xe031 && code <= 0xe03c) return `F${code - 0xe030}`
    return NAMES[code.toString(16).toUpperCase()] ?? c
  }
  const holds = new Set(['Shift', 'Control', 'Alt', 'Meta'])

  // The place of a frame in the window of the tab.
  const offsetOf = (view) => {
    let x = 0, y = 0
    for (let at = view; at !== at.top;) {
      const frame = at.frameElement
      if (!frame) break
      const box = frame.getBoundingClientRect()
      x += box.x + frame.clientLeft
      y += box.y + frame.clientTop
      at = at.parent
    }
    return [x, y]
  }
  const centerOf = (element) => {
    const box = element.getClientRects()[0] ?? element.getBoundingClientRect()
    const view = element.ownerDocument.defaultView
    const left = Math.max(0, box.left), right = Math.min(view.innerWidth, box.right)
    const top = Math.max(0, box.top), bottom = Math.min(view.innerHeight, box.bottom)
    const [x, y] = offsetOf(view)
    return [x + Math.floor((left + right) / 2), y + Math.floor((top + bottom) / 2)]
  }

  const mouse = { x: 0, y: 0, count: 0, time: -1000, at: '' }
  const press = async (button) => {
    const at = `${mouse.x},${mouse.y},${button}`
    const now = performance.now()
    mouse.count = at === mouse.at && now - mouse.time < 500 ? mouse.count + 1 : 1
    mouse.at = at
    mouse.time = now
    await __perform({ do: 'down', button, count: mouse.count })
  }
  const move = async (x, y) => {
    mouse.x = x
    mouse.y = y
    await __perform({ do: 'move', x, y })
  }
  const fingers = new Map()
  const touch = (kind) => __perform({ do: 'touch', kind, points: [...fingers.values()] })

  const internal = window.test_driver_internal
  internal.in_automation = true

  internal.click = async (element, coords) => {
    const [x, y] = offsetOf(element.ownerDocument.defaultView)
    await move(x + coords.x, y + coords.y)
    await press(0)
    await __perform({ do: 'up', button: 0 })
  }

  internal.send_keys = async (element, keys) => {
    if (element.localName === 'input' && element.type === 'file') throw new Error('no files here')
    const document = element.ownerDocument
    if (document.activeElement !== element && !element.contains(document.activeElement)) element.focus()
    // As WebDriver has it: typing goes on at the end.
    if (element.localName === 'textarea' || (element.localName === 'input' && element.selectionStart !== null)) {
      element.setSelectionRange(element.value.length, element.value.length)
    }
    const held = []
    for (const c of keys) {
      if (c === '\uE000') {
        while (held.length) await __perform({ do: 'key', way: 'up', key: held.pop() })
        continue
      }
      const key = keyOf(c)
      if (holds.has(key)) {
        const at = held.indexOf(key)
        if (at < 0) held.push(key)
        else held.splice(at, 1)
        await __perform({ do: 'key', way: at < 0 ? 'down' : 'up', key })
        continue
      }
      await __perform({ do: 'key', way: 'down', key })
      await __perform({ do: 'key', way: 'up', key })
    }
    while (held.length) await __perform({ do: 'key', way: 'up', key: held.pop() })
  }

  const places = new Map()
  internal.action_sequence = async (sources, context) => {
    const view = context ?? window
    const length = Math.max(...sources.map((s) => s.actions.length))
    for (let i = 0; i < length; i++) {
      let pause = 0
      for (const source of sources) {
        const action = source.actions[i]
        if (!action) continue
        const kind = source.parameters?.pointerType ?? 'mouse'
        const id = source.id ?? kind
        const place = () => {
          if (action.origin instanceof (view.Element ?? Element) || action.origin?.getBoundingClientRect) {
            const [x, y] = centerOf(action.origin)
            return [x + (action.x ?? 0), y + (action.y ?? 0)]
          }
          if (action.origin === 'pointer') {
            const [x, y] = places.get(id) ?? [0, 0]
            return [x + action.x, y + action.y]
          }
          const [x, y] = offsetOf(view)
          return [x + action.x, y + action.y]
        }
        switch (action.type) {
          case 'pause': pause = Math.max(pause, action.duration ?? 0); break
          case 'keyDown': await __perform({ do: 'key', way: 'down', key: keyOf(action.value) }); break
          case 'keyUp': await __perform({ do: 'key', way: 'up', key: keyOf(action.value) }); break
          case 'pointerMove': {
            const [x, y] = place()
            places.set(id, [x, y])
            if (kind !== 'touch') await move(x, y)
            else if (fingers.has(id)) {
              fingers.set(id, [x, y])
              await touch('move')
            }
            break
          }
          case 'pointerDown':
            if (kind !== 'touch') await press(action.button ?? 0)
            else {
              fingers.set(id, places.get(id) ?? [0, 0])
              await touch('start')
            }
            break
          case 'pointerUp':
            if (kind !== 'touch') await __perform({ do: 'up', button: action.button ?? 0 })
            else {
              fingers.delete(id)
              await touch('end')
            }
            break
          case 'scroll': {
            const [x, y] = place()
            await __perform({ do: 'wheel', x, y, dx: action.deltaX, dy: action.deltaY })
            break
          }
        }
      }
      if (pause) await new Promise((done) => setTimeout(done, pause))
    }
  }

  internal.set_permission = ({ descriptor, state }) => __perform({ do: 'permit', name: descriptor.name, state })
})()
