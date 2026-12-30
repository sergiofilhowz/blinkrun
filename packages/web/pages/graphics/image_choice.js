// Which picture `sizes` and `srcset` choose, over the texts of the Web Platform Tests
// (html/semantics/embedded-content/the-img-element/sizes and srcset): there a frame's document is read from outside.
(async () => {
const out = {}
const sizes = [
  "100vw", "1px", "0", "-0", "+0", "+1px", ".1px", "0.1em", "0.1ex", "0.1ch", "0.1rem", "0.1vw", "0.1vh", "0.1vmin", "0.1vmax",
  "0.1cm", "1mm", "1q", "0.01in", "0.1pc", "0.1pt", "/* */1px/* */", " /**/ /**/ 1px /**/ /**/ ", "(),1px", "x(),1px", "{},1px",
  "[],1px", "1px,(", "1px,x(", "1px,{", "1px,[", "\\(,1px", "x\\(,1px", "\\{,1px", "\\[,1px", "1\\p\\x", "calc(1px)",
  "min(1px, 100px)", "min(-100px, 1px)", "clamp(1px, -50px, 100px)", "clamp(-100px, 1px, 100px)", "(min-width:0) calc(1px)",
  "(min-width:0) min(1px, 100px)", "(min-width:0) max(-100px, 1px)", "(min-width:0) clamp(1px, -50px, 100px)",
  "(min-width:0) clamp(-100px, 1px, 100px)", "(min-width:calc(0)) 1px", "(min-width:0) 1px, 100vw",
  "(min-width:0) 1px, (min-width:0) 100vw, 100vw", "(min-width:0) 1px", "not (min-width:0) 100vw, 1px",
  "(min-width:unknown-mf-value) 100vw, 1px", "not (min-width:unknown-mf-value) 100vw, 1px", "(min-width:-1px) 1px, 100vw",
  "not (min-width:-1px) 100vw, 1px", "(unknown-mf-name) 100vw, 1px", "not (unknown-mf-name) 100vw, 1px",
  "(unknown \"general-enclosed\") 100vw, 1px", "not (unknown \"general-enclosed\") 100vw, 1px",
  "unknown-general-enclosed(foo) 100vw, 1px", "not unknown-general-enclosed(foo) 100vw, 1px", "print 100vw, 1px",
  "not print 100vw, 1px", "unknown-media-type 100vw, 1px", "not unknown-media-type 100vw, 1px",
  "(min-width:0) or (min-width:0) 1px", "(min-width:0) or (unknown-mf-name) 1px",
  "(min-width:0) or (min-width:unknown-mf-value) 1px", "(min-width:0) or (min-width:-1px) 1px",
  "(min-width:0) or (unknown \"general-enclosed\") 1px", "(min-width:0) or unknown-general-enclosed(foo) 1px",
  "(min-width:0) or (]) 100vw, 1px", "(min-width:0) or unknown-media-type 100vw, 1px", "(123) 100vw, 1px", "not (123) 100vw, 1px",
  "(!) 100vw, 1px", "not (!) 100vw, 1px", "! 100vw, 1px", "not ! 100vw, 1px", "(]) 100vw, 1px", "not (]) 100vw, 1px",
  "] 100vw, 1px", "not ] 100vw, 1px", "(}) 100vw, 1px", "not (}) 100vw, 1px", "} 100vw, 1px", "not } 100vw, 1px", ") 100vw, 1px",
  "not ) 100vw, 1px", "(;) 100vw, 1px", "not (;) 100vw, 1px", "(.) 100vw, 1px", "not (.) 100vw, 1px", "; 100vw, 1px",
  "not ; 100vw, 1px", ", 1px", "1px,", "(min-width:0) 1px,", "-0e-0px", "+0.11e+01px", "0.2e1px", "0.3E1px", ".4E1px",
  "all 100vw, 1px", "all and (min-width:0) 100vw, 1px", "min-width:0 100vw, 1px", "1px, 100vw", "1px, (min-width:0) 100vw",
  "1px, foo bar", "(min-width:0) 1px, foo bar", "(\"grammar does not match\") 100vw, 1px",
  "not (\"grammar does not match\") 100vw, 1px", "(unknown-general-enclosed !) 100vw, 1px",
  "not (unknown-general-enclosed !) 100vw, 1px", "(min-width:0) or (unknown-general-enclosed !) 1px",
  "not ((min-width:0) or (unknown \"general-enclosed\")) 100vw, 1px", "(max-width:0) or (unknown-general-enclosed !) 100vw, 1px",
  "not ((max-width:0) or (unknown \"general-enclosed\")) 100vw, 1px", "calc(1px", "min(1px, 200vw", "max(-200vw, 1px",
  "clamp(1px, -50px, 200vw", "clamp(-200vw, 1px, 100px", "(min-width:0) calc(1px", "(min-width:0) min(1px, 200vw",
  "(min-width:0) max(-200vw, 1px", "(min-width:0) clamp(1px, -50px, 200vw", "(min-width:0) clamp(-200vw, 1px, 100px", "", ",",
  "-1px", "1", "0.1%", "0.1deg", "0.1grad", "0.1rad", "0.1turn", "0.1s", "0.1ms", "0.1Hz", "0.1kHz", "0.1dpi", "0.1dpcm",
  "0.1dppx", "0.1x", "attr(data-foo, length, 1px)", "attr(data-foo, px, 1px)", "toggle(1px)", "inherit", "initial", "unset",
  "default", "1/* */px", "1p/* */x", "-/**/0", "((),1px", "x(x(),1px", "{{},1px", "[[],1px", "1px !important", "\\1px", "all 1px",
  "all and (min-width:0) 1px", "min-width:0 1px", "100vw, 1px", "100vw, (min-width:0) 1px", "foo bar", "foo-bar",
  "(min-width:0) 1px foo bar", "(min-width:0) 0.1%", "(min-width:0) 1", "-1e0px", "1e1.5px", "var(--foo)", "calc(1px / 0)",
  "calc(0px / 0)", "calc(-1px / 0)",
]
const sets = [
  "", ",", ",,,", "  data:,a  1x  ", "\t\tdata:,a\t\t1x\t\t", "\n\ndata:,a\n\n1x\n\n", "data:,a1x", "\f\fdata:,a\f\f1x\f\f",
  "\r\rdata:,a\r\r1x\r\r", "data:,a", "data:,a ", "data:,a ,", "data:,a,", "data:,a, ", "data:,a,,,", "data:,a,, , ", " data:,a",
  ",,,data:,a", " , ,,data:,a", "\u00a0data:,a", "data:,a\u00a0", "data:,a 1x", "data:,a 1x ", "data:,a 1x,",
  "data:,a ( , data:,b 1x, ), data:,c", "data:,a ((( , data:,b 1x, ), data:,c", "data:,a [ , data:,b 1x, ], data:,c",
  "data:,a { , data:,b 1x, }, data:,c", "data:,a \" , data:,b 1x, \", data:,c", "data:,a \\,data:;\\,b, data:,c",
  "data:,a, data:,b (", "data:,a, data:,b (  ", "data:,a, data:,b (,", "data:,a, data:,b (x", "data:,a, data:,b ()",
  "data:,a (, data:,b", "data:,a /*, data:,b, data:,c */", "data:,a //, data:,b", "data:,a foo", "data:,a foo foo",
  "data:,a foo 1x", "data:,a foo 1x foo", "data:,a foo 1w", "data:,a foo 1w foo", "data:,a 1x 1x", "data:,a 1w 1w",
  "data:,a 1w 1x", "data:,a 1x 1w", "data:,a 1w 1h", "data:,a 1h 1w", "data:,a 1h 1h", "data:,a 1h 1x", "data:,a 1h 1w 1x",
  "data:,a 1x 1w 1h", "data:,a 1w", "data:,a 1h", "data:,a 1h foo", "data:,a foo 1h", "data:,a 0w", "data:,a -1w",
  "data:,a 1w -1w", "data:,a 1.0w", "data:,a 1w 1.0w", "data:,a 1e0w", "data:,a 1w 1e0w", "data:,a 1www", "data:,a 1w 1www",
  "data:,a +1w", "data:,a 1w +1w", "data:,a 1W", "data:,a 1w 1W", "data:,a Infinityw", "data:,a 1w Infinityw", "data:,a NaNw",
  "data:,a 1w NaNw", "data:,a 0x1w", "data:,a 0X1w", "data:,a 1\u00a0w", "data:,a 1\u1680w", "data:,a 1\u2000w",
  "data:,a 1\u2001w", "data:,a 1\u2002w", "data:,a 1\u2003w", "data:,a 1\u2004w", "data:,a 1\u2005w", "data:,a 1\u2006w",
  "data:,a 1\u2007w", "data:,a 1\u2008w", "data:,a 1\u2009w", "data:,a 1\u200aw", "data:,a 1\u200cw", "data:,a 1\u200dw",
  "data:,a 1\u202fw", "data:,a 1\u205fw", "data:,a 1\u3000w", "data:,a 1\ufeffw", "data:,a \u00a01w", "data:,a \u16801w",
  "data:,a \u20001w", "data:,a \u20011w", "data:,a \u20021w", "data:,a \u20031w", "data:,a \u20041w", "data:,a \u20051w",
  "data:,a \u20061w", "data:,a \u20071w", "data:,a \u20081w", "data:,a \u20091w", "data:,a \u200a1w", "data:,a \u200c1w",
  "data:,a \u200d1w", "data:,a \u202f1w", "data:,a \u205f1w", "data:,a \u30001w", "data:,a \ufeff1w", "data:,a 0x", "data:,a -0x",
  "data:,a 1x -0x", "data:,a -1x", "data:,a 1x -1x", "data:,a 1e0x", "data:,a 1E0x", "data:,a 1e-1x", "data:,a 1.5e1x",
  "data:,a -x", "data:,a .x", "data:,a -.x", "data:,a 1.x", "data:,a .5x", "data:,a .5e1x", "data:,a 1x 1.5e1x",
  "data:,a 1x 1e1.5x", "data:,a 1.0x", "data:,a 1x 1.0x", "data:,a +1x", "data:,a 1X", "data:,a Infinityx", "data:,a NaNx",
  "data:,a 0x1x", "data:,a 0X1x", "data:,a 1\u00a0x", "data:,a 1\u1680x", "data:,a 1\u2000x", "data:,a 1\u2001x",
  "data:,a 1\u2002x", "data:,a 1\u2003x", "data:,a 1\u2004x", "data:,a 1\u2005x", "data:,a 1\u2006x", "data:,a 1\u2007x",
  "data:,a 1\u2008x", "data:,a 1\u2009x", "data:,a 1\u200ax", "data:,a 1\u200cx", "data:,a 1\u200dx", "data:,a 1\u202fx",
  "data:,a 1\u205fx", "data:,a 1\u3000x", "data:,a 1\ufeffx", "data:,a \u00a01x", "data:,a \u16801x", "data:,a \u20001x",
  "data:,a \u20011x", "data:,a \u20021x", "data:,a \u20031x", "data:,a \u20041x", "data:,a \u20051x", "data:,a \u20061x",
  "data:,a \u20071x", "data:,a \u20081x", "data:,a \u20091x", "data:,a \u200a1x", "data:,a \u200c1x", "data:,a \u200d1x",
  "data:,a \u202f1x", "data:,a \u205f1x", "data:,a \u30001x", "data:,a \ufeff1x", "data:,a 1w 0h", "data:,a 1w -1h",
  "data:,a 1w 1.0h", "data:,a 1w 1e0h", "data:,a 1w 1hhh", "data:,a 1w +1h", "data:,a 1w 1H", "data:,a 1w Infinityh",
  "data:,a 1w NaNh", "data:,a 0x1h", "data:,a 0X1h", "data:,a 1w 1\u00a0h", "data:,a 1w 1\u1680h", "data:,a 1w 1\u2000h",
  "data:,a 1w 1\u2001h", "data:,a 1w 1\u2002h", "data:,a 1w 1\u2003h", "data:,a 1w 1\u2004h", "data:,a 1w 1\u2005h",
  "data:,a 1w 1\u2006h", "data:,a 1w 1\u2007h", "data:,a 1w 1\u2008h", "data:,a 1w 1\u2009h", "data:,a 1w 1\u200ah",
  "data:,a 1w 1\u200ch", "data:,a 1w 1\u200dh", "data:,a 1w 1\u202fh", "data:,a 1w 1\u205fh", "data:,a 1w 1\u3000h",
  "data:,a 1w 1\ufeffh", "data:,a 1w \u00a01h", "data:,a 1w \u16801h", "data:,a 1w \u20001h", "data:,a 1w \u20011h",
  "data:,a 1w \u20021h", "data:,a 1w \u20031h", "data:,a 1w \u20041h", "data:,a 1w \u20051h", "data:,a 1w \u20061h",
  "data:,a 1w \u20071h", "data:,a 1w \u20081h", "data:,a 1w \u20091h", "data:,a 1w \u200a1h", "data:,a 1w \u200c1h",
  "data:,a 1w \u200d1h", "data:,a 1w \u202f1h", "data:,a 1w \u205f1h", "data:,a 1w \u30001h", "data:,a 1w \ufeff1h",
]
let count = 0
const pick = (sizes, small, large) => { const img = document.createElement('img'); img.setAttribute('sizes', sizes); const own = count++; img.srcset = `/none/${own}?small ${small}w, /none/${own}?large ${large}w`; return img }
const images = sizes.map((text) => [text, pick(text, 50, 51), pick(text, 799, 801)])
const listed = sets.map((text) => { const img = document.createElement('img'); img.srcset = text; return [text, img] })
// Nothing is there: each fails, and only then tells what it chose.
await Promise.all(images.flatMap(([, a, b]) => [a, b]).map((img) => new Promise((done) => { img.onerror = done })))
const last = (img) => img.currentSrc.replace('data:,', '')
await Promise.all(listed.map(([, img]) => img.complete || new Promise((done) => { img.onload = img.onerror = done; setTimeout(done, 1000) })))
for (const [text, a, b] of images) out['sizes ' + text] = [a.currentSrc.split('?')[1], b.currentSrc.split('?')[1]]
for (const [text, img] of listed) out['srcset ' + escape(text)] = escape(last(img))
// What needs no request wins over what the window needs: a picture that is there, or one within its address.
const chosen = async (srcset) => { const img = document.createElement('img'); img.srcset = srcset; await new Promise((done) => setTimeout(done, 50)); return img.currentSrc.replace(origin, '') }
const known = new Image(); known.src = '/card.png?known'; await known.decode()
out.known_larger = await chosen('/card.png?a 1x, /card.png?known 3x')
out.known_middle = await chosen('/card.png?b 1x, /card.png?known 2x, /card.png?c 4x')
out.known_smaller = await chosen('/card.png?known 0.5x, /card.png?d 1x')
out.data_larger = await chosen('/card.png?e 1x, data:,three 3x')
out.data_known = await chosen('/card.png?known 1x, data:,three 3x')
out.data_smaller = await chosen('data:,half 0.5x, /card.png?f 1x')
return out
})()
