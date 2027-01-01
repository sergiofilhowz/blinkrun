#!/usr/bin/env python3
"""Writes ios/modules/CoreGraphics/PDFNames.swift: the names that fonts have for letters, the old ways to number letters, and how wide
those of the fonts are that every reader of PDF has to know. From Adobe's glyph list (github.com/adobe-type-tools/agl-aglfn) and its
metrics of the 14 core fonts, whose licences are in THIRD_PARTY_NOTICES.md.

    pdfnames.py <folder with glyphlist.txt, aglfn.txt, zapfdingbats.txt> <folder with the .afm files> > PDFNames.swift"""
import codecs, re, sys

def table(path):
    out = {}
    for line in open(path):
        if line[0] != "#":
            name, code = line.strip().split(";")[:2]
            out[name] = [int(c, 16) for c in code.split()]
    return out

def metrics(path):
    return [(int(m[1]), int(m[2]), m[3]) for m in re.finditer(r"^C (-?\d+) ; WX (\d+) ; N (\S+)", open(path).read(), re.M)]

names, zapf = table(sys.argv[1] + "/glyphlist.txt"), table(sys.argv[1] + "/zapfdingbats.txt")
best = {}
for line in open(sys.argv[1] + "/aglfn.txt"):
    if line[0] != "#":
        code, name, _ = line.split(";")
        best[int(code, 16)] = name
kept = {n: c for n, c in names.items() if len(c) == 1 and (c[0] < 0x590 or 0x1E00 <= c[0] < 0x3000 or 0xFB00 <= c[0] < 0xFB07)}
# Names of the metrics that the list knows only in the private area, or not at all.
signs = {"registersans": 0xAE, "copyrightsans": 0xA9, "trademarksans": 0x2122, "registerserif": 0xAE, "copyrightserif": 0xA9, "trademarkserif": 0x2122, "apple": 0xF8FF, "radicalex": 0x203E,
         "arrowvertex": 0x23D0, "arrowhorizex": 0x23AF, "parenlefttp": 0x239B, "parenleftex": 0x239C, "parenleftbt": 0x239D, "bracketlefttp": 0x23A1, "bracketleftex": 0x23A2, "bracketleftbt": 0x23A3,
         "bracelefttp": 0x23A7, "braceleftmid": 0x23A8, "braceleftbt": 0x23A9, "braceex": 0x23AA, "integraltp": 0x2320, "integralex": 0x23AE, "integralbt": 0x2321, "parenrighttp": 0x239E,
         "parenrightex": 0x239F, "parenrightbt": 0x23A0, "bracketrighttp": 0x23A4, "bracketrightex": 0x23A5, "bracketrightbt": 0x23A6, "bracerighttp": 0x23AB, "bracerightmid": 0x23AC, "bracerightbt": 0x23AD}

# What every font of the Compact Font Format takes for known: Adobe's Technical Note 5176, appendix A.
strings = """.notdef space exclam quotedbl numbersign dollar percent ampersand quoteright parenleft parenright asterisk plus comma hyphen period slash zero one two
three four five six seven eight nine colon semicolon less equal greater question at A B C D E F G H I J K L M N O P Q R S T U V W X Y Z bracketleft
backslash bracketright asciicircum underscore quoteleft a b c d e f g h i j k l m n o p q r s t u v w x y z braceleft bar braceright asciitilde
exclamdown cent sterling fraction yen florin section currency quotesingle quotedblleft guillemotleft guilsinglleft guilsinglright fi fl endash dagger
daggerdbl periodcentered paragraph bullet quotesinglbase quotedblbase quotedblright guillemotright ellipsis perthousand questiondown grave acute
circumflex tilde macron breve dotaccent dieresis ring cedilla hungarumlaut ogonek caron emdash AE ordfeminine Lslash Oslash OE ordmasculine ae
dotlessi lslash oslash oe germandbls onesuperior logicalnot mu trademark Eth onehalf plusminus Thorn onequarter divide brokenbar degree thorn
threequarters twosuperior registered minus eth multiply threesuperior copyright Aacute Acircumflex Adieresis Agrave Aring Atilde Ccedilla Eacute
Ecircumflex Edieresis Egrave Iacute Icircumflex Idieresis Igrave Ntilde Oacute Ocircumflex Odieresis Ograve Otilde Scaron Uacute Ucircumflex Udieresis
Ugrave Yacute Ydieresis Zcaron aacute acircumflex adieresis agrave aring atilde ccedilla eacute ecircumflex edieresis egrave iacute icircumflex
idieresis igrave ntilde oacute ocircumflex odieresis ograve otilde scaron uacute ucircumflex udieresis ugrave yacute ydieresis zcaron exclamsmall
Hungarumlautsmall dollaroldstyle dollarsuperior ampersandsmall Acutesmall parenleftsuperior parenrightsuperior twodotenleader onedotenleader
zerooldstyle oneoldstyle twooldstyle threeoldstyle fouroldstyle fiveoldstyle sixoldstyle sevenoldstyle eightoldstyle nineoldstyle commasuperior
threequartersemdash periodsuperior questionsmall asuperior bsuperior centsuperior dsuperior esuperior isuperior lsuperior msuperior nsuperior
osuperior rsuperior ssuperior tsuperior ff ffi ffl parenleftinferior parenrightinferior Circumflexsmall hyphensuperior Gravesmall Asmall Bsmall Csmall
Dsmall Esmall Fsmall Gsmall Hsmall Ismall Jsmall Ksmall Lsmall Msmall Nsmall Osmall Psmall Qsmall Rsmall Ssmall Tsmall Usmall Vsmall Wsmall Xsmall
Ysmall Zsmall colonmonetary onefitted rupiah Tildesmall exclamdownsmall centoldstyle Lslashsmall Scaronsmall Zcaronsmall Dieresissmall Brevesmall
Caronsmall Dotaccentsmall Macronsmall figuredash hypheninferior Ogoneksmall Ringsmall Cedillasmall questiondownsmall oneeighth threeeighths
fiveeighths seveneighths onethird twothirds zerosuperior foursuperior fivesuperior sixsuperior sevensuperior eightsuperior ninesuperior zeroinferior
oneinferior twoinferior threeinferior fourinferior fiveinferior sixinferior seveninferior eightinferior nineinferior centinferior dollarinferior
periodinferior commainferior Agravesmall Aacutesmall Acircumflexsmall Atildesmall Adieresissmall Aringsmall AEsmall Ccedillasmall Egravesmall
Eacutesmall Ecircumflexsmall Edieresissmall Igravesmall Iacutesmall Icircumflexsmall Idieresissmall Ethsmall Ntildesmall Ogravesmall Oacutesmall
Ocircumflexsmall Otildesmall Odieresissmall OEsmall Oslashsmall Ugravesmall Uacutesmall Ucircumflexsmall Udieresissmall Yacutesmall Thornsmall
Ydieresissmall 001.000 001.001 001.002 001.003 Black Bold Book Light Medium Regular Roman Semibold"""

def letter(name):
    return signs.get(name) or (zapf.get(name) or names.get(name) or [0])[0]

def coded(path):
    all = [0] * 224
    for code, _, name in metrics(path):
        if code >= 32:
            all[code - 32] = letter(name)
    return all

def paged(page, undefined=0):
    out = []
    for c in range(32, 256):
        try:
            out.append(ord(bytes([c]).decode(page)))
        except UnicodeDecodeError:
            out.append(undefined)
    out[127 - 32] = undefined
    return out

def text(codes):
    return "".join("\\0" if c == 0 else "\\u{%X}" % c if c in (0x22, 0x5C, 0xA0, 0xAD) or 0x2000 <= c < 0x2010 or 0xE000 <= c < 0xF900 else chr(c) for c in codes)

afm = sys.argv[2]
standard, win, mac = coded(afm + "/Helvetica.afm"), paged("cp1252", 0x2022), paged("mac_roman")
letters = sorted(set(standard + win + mac) - {0})
digits = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

def wide(path):
    w = {letter(n): x for _, x, n in metrics(path)}
    w[0xA0], w[0xAD] = w[0x20], w[0x2D]
    return "".join(digits[w.get(c, 0) // 36] + digits[w.get(c, 0) % 36] for c in letters)

def wides(path):
    all = [0] * 224
    for code, x, _ in metrics(path):
        if code >= 32:
            all[code - 32] = x
    return "".join(digits[x // 36] + digits[x % 36] for x in all)

lines, line = [], ""
for n, c in sorted(kept.items(), key=lambda p: (p[1][0], best.get(p[1][0]) != p[0], p[0])):
    one = "%s:%x" % (n, c[0])
    if len(line) + len(one) > 250:
        lines.append(line)
        line = ""
    line += one + " "
lines.append(line.strip())
print("""import Foundation

// Written by tools/pdfnames.py: the names that fonts have for letters, the old ways to number letters, and how wide those of the fonts are
// that every reader of PDF has to know. Where it comes from, and its licences: THIRD_PARTY_NOTICES.md.

enum PDFNames {
    /// The letter that a name stands for, and the best name of a letter.
    static let letters: [String: UInt32] = { var d: [String: UInt32] = [:]; for w in all.split(separator: " ") { let p = w.split(separator: ":"); d[String(p[0])] = UInt32(p[1], radix: 16)! }; return d }()
    static let names: [UInt32: String] = { var d: [UInt32: String] = [:]; for w in all.split(separator: " ") { let p = w.split(separator: ":"), c = UInt32(p[1], radix: 16)!; if d[c] == nil { d[c] = String(p[0]) } }; return d }()
    /// What the numbers from 32 on are.""")
for name, codes in [("standard", standard), ("windows", win), ("mac", mac), ("symbol", coded(afm + "/Symbol.afm")), ("dingbats", coded(afm + "/ZapfDingbats.afm"))]:
    print('    static let %s = Array("%s".unicodeScalars.map(\\.value))' % (name, text(codes)))
print("""    /// How wide letters are in thousandths of the size, two digits of 36 for each.
    private static let known = Array("%s".unicodeScalars.map(\\.value))
    private static func wide(_ s: String) -> [UInt32: CGFloat] { Dictionary(uniqueKeysWithValues: zip(known, numbers(s))) }
    private static func numbers(_ s: String) -> [CGFloat] { let b = Array(s.utf8).map { Int($0) - ($0 > 64 ? 55 : 48) }; return stride(from: 0, to: b.count, by: 2).map { CGFloat(b[$0] * 36 + b[$0 + 1]) } }""" % text(letters))
for name, file in [("sans", "Helvetica"), ("sansBold", "Helvetica-Bold"), ("serif", "Times-Roman"), ("serifBold", "Times-Bold"), ("serifItalic", "Times-Italic"), ("serifBoldItalic", "Times-BoldItalic")]:
    print('    static let %s = wide("%s")' % (name, wide(afm + "/" + file + ".afm")))
for name, file in [("ofSymbol", "Symbol"), ("ofDingbats", "ZapfDingbats")]:
    print('    static let %s = numbers("%s")' % (name, wides(afm + "/" + file + ".afm")))
signs = {code - 32: n for code, _, n in metrics(afm + "/ZapfDingbats.afm") if code > 32}
print('    /// The names of the dingbats, in the order of their numbers.\n    static let ofSigns: [String: Int] = { var d: [String: Int] = [:]; for (i, n) in "%s".split(separator: " ").enumerated() { d[String(n)] = i + 1 }; return d }()' % " ".join(signs.get(i, ".") for i in range(1, 224)))
print('    /// What a compact font has no need to say: names by their numbers.\n    static let strings = "%s".split(separator: " ").map(String.init)' % " ".join(strings.split()))
print('    private static let all = """')
for l in lines:
    print("        " + l + "\\")
print('        """\n}')
