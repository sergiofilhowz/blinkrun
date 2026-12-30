#!/usr/bin/env python3
"""Writes src/names/names.kova: the names with fixed atoms. Add names at the end of a list, any order will do."""
import os, re

HTML = """html head title base link meta style script noscript template slot body article section nav aside h1 h2 h3 h4 h5 h6
hgroup header footer address p hr pre blockquote ol ul menu li dl dt dd figure figcaption main search div a em strong
small s cite q dfn abbr ruby rb rt rtc rp data time code var samp kbd sub sup i b u mark bdi bdo span br wbr ins del
picture source img iframe embed object param video audio track map area table caption colgroup col tbody thead tfoot tr
td th form label input button select datalist optgroup option textarea output progress meter fieldset legend details
summary dialog canvas applet acronym basefont bgsound big blink center command content dir font frame frameset image
isindex keygen listing marquee menuitem multicol nextid nobr noembed noframes plaintext rbc shadow spacer strike tt xmp
portal selectedcontent geolocation"""
SVG = """svg g defs symbol use desc metadata path rect circle ellipse line polyline polygon text tspan textPath marker
pattern clipPath mask linearGradient radialGradient stop filter foreignObject switch view animate animateMotion
animateTransform set mpath feBlend feColorMatrix feComponentTransfer feComposite feConvolveMatrix feDiffuseLighting
feDisplacementMap feDistantLight feDropShadow feFlood feFuncA feFuncB feFuncG feFuncR feGaussianBlur feImage feMerge
feMergeNode feMorphology feOffset fePointLight feSpecularLighting feSpotLight feTile feTurbulence altGlyph altGlyphDef
altGlyphItem animateColor glyphRef hatch hatchpath mesh solidcolor
altglyph altglyphdef altglyphitem animatecolor animatemotion animatetransform clippath feblend fecolormatrix
fecomponenttransfer fecomposite feconvolvematrix fediffuselighting fedisplacementmap fedistantlight fedropshadow feflood
fefunca fefuncb fefuncg fefuncr fegaussianblur feimage femerge femergenode femorphology feoffset fepointlight
fespecularlighting fespotlight fetile feturbulence foreignobject glyphref lineargradient radialgradient textpath"""
MATHML = """math mi mn mo ms mtext mspace mrow mfrac msqrt mroot mstyle merror mpadded mphantom mfenced menclose msub msup
msubsup munder mover munderover mmultiscripts mprescripts none mtable mtr mtd mlabeledtr maligngroup malignmark maction
semantics annotation annotation-xml mglyph"""
ATTRIBUTES = """id class lang hidden tabindex accesskey autofocus contenteditable draggable enterkeyhint inert inputmode is
itemid itemprop itemref itemscope itemtype nonce popover spellcheck translate writingsuggestions autocapitalize
autocorrect part exportparts role href target download ping rel hreflang type referrerpolicy src srcset sizes alt width
height loading decoding fetchpriority crossorigin usemap ismap integrity async defer nomodule blocking charset name
content http-equiv media color as disabled value checked readonly required placeholder maxlength minlength min max step
multiple size accept autocomplete list pattern dirname capture action method enctype novalidate formaction formmethod
formenctype formnovalidate formtarget popovertarget popovertargetaction commandfor for selected rows cols wrap open
start reversed cite datetime colspan rowspan headers scope controls autoplay loop muted poster preload playsinline
default kind srclang coords shape sandbox srcdoc allow allowfullscreen high low optimum shadowrootmode
shadowrootdelegatesfocus shadowrootclonable shadowrootserializable shadowrootcustomelementregistry closedby
align valign bgcolor background border cellpadding cellspacing clear face frameborder hspace vspace link vlink alink
marginheight marginwidth nowrap noshade scrolling compact rules summary axis abbr char charoff version language event
archive classid codebase codetype declare standby longdesc profile scheme manifest nohref prompt webkitdirectory
incremental results controlslist disablepictureinpicture disableremoteplayback x-webkit-airplay
label title style slot data span encoding definitionurl definitionURL form dir object
interestfor sandbox credentialless browsingtopics attributionsrc imagesizes imagesrcset elementtiming"""
SVG_ATTRIBUTES = """x y z x1 x2 y1 y2 cx cy r rx ry fx fy fr d dx dy points viewBox preserveAspectRatio transform fill
fill-opacity fill-rule stroke stroke-width stroke-linecap stroke-linejoin stroke-miterlimit stroke-dasharray
stroke-dashoffset stroke-opacity opacity stop-color stop-opacity offset gradientUnits gradientTransform spreadMethod
patternUnits patternContentUnits patternTransform clip-path clip-rule clipPathUnits mask maskUnits maskContentUnits
marker-start marker-mid marker-end markerWidth markerHeight markerUnits refX refY orient xlink:href xlink:title
xlink:actuate xlink:arcrole xlink:role xlink:show xlink:type xml:lang xml:space xmlns xmlns:xlink xlink xml
text-anchor dominant-baseline alignment-baseline baseline-shift font-size font-family font-weight font-style font-variant
font-stretch letter-spacing word-spacing text-decoration text-rendering shape-rendering image-rendering color-rendering
color-interpolation color-interpolation-filters flood-color flood-opacity lighting-color vector-effect paint-order
pointer-events visibility display overflow cursor direction unicode-bidi writing-mode filterUnits primitiveUnits in in2
result stdDeviation mode operator values k1 k2 k3 k4 scale xChannelSelector yChannelSelector baseFrequency numOctaves
seed stitchTiles surfaceScale specularConstant specularExponent diffuseConstant kernelMatrix kernelUnitLength order
divisor bias targetX targetY edgeMode preserveAlpha radius azimuth elevation pointsAtX pointsAtY pointsAtZ
limitingConeAngle attributeName attributeType begin dur end from to by repeatCount repeatDur restart calcMode keyTimes
keySplines keyPoints path rotate textLength lengthAdjust startOffset spacing glyph-orientation-horizontal
glyph-orientation-vertical pathLength systemLanguage requiredExtensions requiredFeatures baseProfile contentScriptType
contentStyleType externalResourcesRequired focusable tableValues slope intercept amplitude exponent zoomAndPan
attributename attributetype basefrequency baseprofile calcmode clippathunits contentscripttype contentstyletype
diffuseconstant edgemode externalresourcesrequired filterres filterunits glyphref gradienttransform gradientunits
kernelmatrix kernelunitlength keypoints keysplines keytimes lengthadjust limitingconeangle markerheight markerunits
markerwidth maskcontentunits maskunits numoctaves pathlength patterncontentunits patterntransform patternunits pointsatx
pointsaty pointsatz preservealpha preserveaspectratio primitiveunits refx refy repeatcount repeatdur requiredextensions
requiredfeatures specularconstant specularexponent spreadmethod startoffset stddeviation stitchtiles surfacescale
systemlanguage tablevalues targetx targety textlength viewbox viewtarget viewTarget xchannelselector ychannelselector
zoomandpan"""
MATHML_ATTRIBUTES = """columnalign columnlines columnspacing columnspan depth displaystyle fence form frame framespacing
linethickness lspace rspace mathbackground mathcolor mathsize mathvariant maxsize minsize movablelimits notation
rowalign rowlines rowspacing scriptlevel separator separators stretchy symmetric voffset accent accentunder xref
selection actiontype"""
ARIA = " ".join("aria-" + w for w in """activedescendant atomic autocomplete braillelabel brailleroledescription busy
checked colcount colindex colindextext colspan controls current describedby description details disabled dropeffect
errormessage expanded flowto grabbed haspopup hidden invalid keyshortcuts label labelledby level live modal multiline
multiselectable orientation owns placeholder posinset pressed readonly relevant required roledescription rowcount rowindex
rowindextext rowspan selected setsize sort valuemax valuemin valuenow valuetext""".split())
EVENTS = " ".join("on" + w for w in """abort animationcancel animationend animationiteration animationstart auxclick
beforecopy beforecut beforeinput beforematch beforepaste beforetoggle beforexrselect blur cancel canplay canplaythrough
change click close command contentvisibilityautostatechange contextlost contextmenu contextrestored copy cuechange cut
dblclick drag dragend dragenter dragleave dragover dragstart drop durationchange emptied ended error focus focusin
focusout formdata fullscreenchange fullscreenerror gotpointercapture input invalid keydown keypress keyup load loadeddata
loadedmetadata loadstart lostpointercapture mousedown mouseenter mouseleave mousemove mouseout mouseover mouseup
mousewheel paste pause play playing pointercancel pointerdown pointerenter pointerleave pointermove pointerout pointerover
pointerrawupdate pointerup progress ratechange reset resize scroll scrollend scrollsnapchange scrollsnapchanging search
securitypolicyviolation seeked seeking select selectionchange selectstart slotchange stalled submit suspend timeupdate
toggle touchcancel touchend touchmove touchstart transitioncancel transitionend transitionrun transitionstart
volumechange waiting webkitanimationend webkitanimationiteration webkitanimationstart webkitfullscreenchange
webkitfullscreenerror webkittransitionend wheel afterprint beforeprint beforeunload hashchange languagechange message
messageerror offline online pagehide pagereveal pageshow pageswap popstate rejectionhandled storage unhandledrejection
unload""".split())
ADDRESSES = [("HTML_ADDRESS", "http://www.w3.org/1999/xhtml"), ("SVG_ADDRESS", "http://www.w3.org/2000/svg"),
    ("MATHML_ADDRESS", "http://www.w3.org/1998/Math/MathML"), ("XLINK_ADDRESS", "http://www.w3.org/1999/xlink"),
    ("XML_ADDRESS", "http://www.w3.org/XML/1998/namespace"), ("XMLNS_ADDRESS", "http://www.w3.org/2000/xmlns/")]


def const(name):
    c = re.sub(r"[^A-Za-z0-9]", "_", name)
    if c != c.lower():
        c = "CAMEL_" + re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", c)
    c = c.upper()
    # Kova wants two capitals side by side or an underscore.
    if not re.search(r"[A-Z][A-Z]|_", c):
        c = "TAG_" + c
    return c


names, seen = [("NO_NAME", "")], {""}
for text, name in [(t, n) for group in (HTML, SVG, MATHML, ATTRIBUTES, SVG_ATTRIBUTES, MATHML_ATTRIBUTES, ARIA, EVENTS)
        for t, n in [(None, n) for n in group.split()]]:
    if name not in seen:
        seen.add(name)
        names.append((const(name), name))
names += ADDRESSES
# Added later, at the end so that the others keep their numbers.
for name in "bordercolor leftmargin topmargin".split():
    names.append((const(name), name))
assert len({c for c, _ in names}) == len(names), sorted(c for c in {c for c, _ in names} if [x for x, _ in names].count(c) > 1)
out = ["// Names with fixed atoms, written by tools/names.py. A name is its text in capitals with `_` for what isn't a letter;",
    "// `TAG_` stands before the ones Kova would refuse (`TAG_A`, `TAG_H1`), `CAMEL_` before those with capitals.", ""]
for i, (c, n) in enumerate(names):
    out.append(f"pub const {c}: u32 = {i}")
out += ["", "// The texts, by atom.", f"pub const NAMES: [{len(names)}]String = ["]
out += [f'    "{n}",' for _, n in names]
out += ["]", ""]
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../src/names/names.kova")
open(path, "w").write("\n".join(out))
# `match` takes no constant of another module, so the parser has the same ones as its own.
out = ["import dom::names", "", "// The names of `dom::names` again, written by tools/names.py: `match` takes only constants of its own module.", ""]
out += [f"pub const {c}: u32 = names::{c}" for c, _ in names] + [""]
open(os.path.join(os.path.dirname(path), "../html/names.kova"), "w").write("\n".join(out))
print(len(names), "names")
