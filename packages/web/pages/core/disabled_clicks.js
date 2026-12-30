(async () => {
  // Which elements that are switched off keep the clicks of scripts to themselves.
  const out = {};
  customElements.define('off-control', class extends HTMLElement { static formAssociated = true; });
  document.body.innerHTML = `<div id=around><fieldset disabled><span>a</span><legend><button>b</button></legend><button>c</button></fieldset><button disabled><i>d</i></button><input disabled><textarea disabled></textarea>
    <select disabled><option>e</select><select size=3><option disabled>f</option><optgroup disabled><option>g</option></optgroup></select><off-control disabled><b>h</b></off-control><label><input type=checkbox disabled>i</label><a disabled href="#x">j</a><object disabled></object><output disabled></output></div>`;
  const seen = [];
  around.addEventListener('click', (e) => { seen.push(e.target.localName); });
  for (const it of around.querySelectorAll('*')) {
    seen.length = 0; it.click();
    const clicked = seen.join();
    seen.length = 0; it.dispatchEvent(new MouseEvent('click', { bubbles: true }));
    const name = `${it.localName} ${it.textContent.trim().slice(0, 9)}`;
    out[name] = `${clicked} | ${seen} | ${it.matches(':disabled')}`;
  }
  return out;
})()
