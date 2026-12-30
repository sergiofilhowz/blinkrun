[
    // What a user and scripts change without touching attributes.
    () => { byId("text").value = "typed \u0001\t\"\ud800"; },
    () => { byId("box").checked = true; byId("r2").checked = true; byId("area").value = "a\nb"; byId("select").value = "a" },
    () => { byId("scroller").scrollTop = 40; byId("scroller").scrollLeft = 30 },
    () => {},
    // The tree.
    () => { document.querySelector("b").textContent = "three" },
    () => { document.querySelector("b").firstChild.data = "four" },
    () => { byId("host").append(document.querySelector("p")) },
    () => { byId("host").firstChild.remove() },
    () => { const p = byId("host").firstChild; p.remove(); document.body.prepend(p) },
    () => { document.body.setAttribute("onclick", "go()"); document.body.classList.add("c") },
    () => { document.body.classList.remove("c") },
    // Layers.
    () => { byId("dialog").showModal() },
    () => { byId("dialog").close(); byId("dialog").show() },
    () => { byId("dialog").close(); byId("popover").showPopover() },
    () => { byId("popover").hidePopover() },
    // Trees in the shadow, and sheets.
    () => {
        const root = byId("host").attachShadow({ mode: "open" });
        root.innerHTML = "<style>a { b: c }</style><slot></slot><span></span>";
    },
    () => {
        window.sheet = new CSSStyleSheet();
        sheet.replaceSync("p { color: blue } q { color: red }");
        byId("host").shadowRoot.adoptedStyleSheets = [sheet];
    },
    () => { document.adoptedStyleSheets = [sheet] },
    () => { sheet.deleteRule(0) },
    () => { byId("rules").sheet.insertRule("p { margin: 1px }", 1) },
    () => { byId("rules").sheet.cssRules[0].style.color = "green" },
    () => { byId("rules").textContent = "s { color: red }" },
    () => { byId("link").sheet.insertRule("a > b { color: red }", 0) },
    () => { byId("link").sheet.cssRules[1].style.marginLeft = "3px" },
    () => { byId("host").shadowRoot.querySelector("span").append("deep") },
    // Places.
    () => { byId("canvas").style.left = "20px" },
    () => { document.querySelector("p").style.height = "33px" },
    // The document.
    () => { history.pushState(0, "", "/there#here") },
    () => { target = byId("text") },
    () => { target = byId("host").shadowRoot.querySelector("span") },
    () => { document.body.replaceChildren("all gone") },
    () => { document.documentElement.remove() },
    () => { document.append(document.createElement("html")) },
    // Custom elements.
    () => { document.documentElement.append(document.createElement("body")); document.body.innerHTML = "<x-a></x-a><x-b>b</x-b>" },
    () => { customElements.define("x-a", class extends HTMLElement {}) },
    () => { customElements.define("x-b", class extends HTMLElement {}); document.body.append(document.createElement("x-a")) },
]
