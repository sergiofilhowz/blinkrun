// Elements that move with the focus, or a custom element, in them.
(async () => {
  const out = {}, log = []
  const take = (name, more) => { out[name] = [...log.splice(0), more] }
  customElements.define('x-a', class extends HTMLElement {
    connectedCallback() { log.push('in ' + this.isConnected) }
    disconnectedCallback() { log.push('out ' + this.isConnected) }
  })
  const listen = () => log.push('focusout'), change = () => document.body.setAttribute('data-x', '1')
  document.addEventListener('focusout', listen)
  const list = '<ol><li id=q1><button>a</button><x-a></x-a></li><li id=q2>b</li><li id=q3>c</li></ol>'
  document.body.innerHTML = list; take('made')
  let one = document.getElementById('q1'), button = one.querySelector('button')
  button.focus(); one.parentNode.insertBefore(one, document.getElementById('q3'))
  take('moved', [getComputedStyle(one).display, document.activeElement.nodeName, one.nextSibling.id])
  one.remove(); take('removed'); document.body.append(one); take('back')
  button.focus(); take('focused', document.activeElement.nodeName)
  document.addEventListener('focusout', change)
  one.parentNode.insertBefore(one, document.body.firstChild)
  take('changed', [getComputedStyle(one).display, document.activeElement.nodeName, getComputedStyle(one.lastChild).display])
  button.focus(); take('again', document.activeElement.nodeName)
  one.replaceChildren(button); take('replaced', document.activeElement.nodeName)
  document.body.replaceChildren(...document.body.childNodes); take('same', document.body.childNodes.length)
  const parts = document.createDocumentFragment(); parts.append(document.createElement('x-a')); take('fragment'); document.body.append(parts); take('given')
  document.body.innerHTML = ''; take('emptied')
  return out
})()
