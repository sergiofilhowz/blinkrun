// Properties, case, normal forms: every character.
const PROPERTIES = (`ASCII AHex ASCII_Hex_Digit Alphabetic Alpha Any Assigned Bidi_Control Bidi_C Bidi_Mirrored Bidi_M Case_Ignorable CI
Cased Changes_When_Casefolded CWCF Changes_When_Casemapped CWCM Changes_When_Lowercased CWL
Changes_When_NFKC_Casefolded CWKCF Changes_When_Titlecased CWT Changes_When_Uppercased CWU Dash
Default_Ignorable_Code_Point DI Deprecated Dep Diacritic Dia Emoji Emoji_Component EComp Emoji_Modifier EMod
Emoji_Modifier_Base EBase Emoji_Presentation EPres Extended_Pictographic ExtPict Extender Ext Grapheme_Base Gr_Base
Grapheme_Extend Gr_Ext Hex_Digit Hex IDS_Binary_Operator IDSB IDS_Trinary_Operator IDST ID_Continue IDC ID_Start IDS
Ideographic Ideo Join_Control Join_C Logical_Order_Exception LOE Lowercase Lower Math Noncharacter_Code_Point NChar
Pattern_Syntax Pat_Syn Pattern_White_Space Pat_WS Quotation_Mark QMark Radical Regional_Indicator RI Sentence_Terminal
STerm Soft_Dotted SD Terminal_Punctuation Term Unified_Ideograph UIdeo Uppercase Upper Variation_Selector VS
White_Space space XID_Continue XIDC XID_Start XIDS ascii Other_Math Grapheme_Link Hyphen IDS_Unary_Operator InCB
L LC Lu Ll Lt Lm Lo M Mn Mc Me N Nd Nl No P Pc Pd Ps Pe Pi Pf Po S Sm Sc Sk So Z Zs Zl Zp C Cc Cf Cs Co Cn
Letter Cased_Letter Uppercase_Letter Mark Combining_Mark digit punct cntrl Number Decimal_Number Symbol Separator Other
Unassigned gc=Lu General_Category=Letter gc=Alpha gc=lu Script=Unknown sc=Zzzz scx=Zzzz sc=Zinh sc=Qaai sc=Qaac sc=latin
sc=Hrkt scx=Katakana_Or_Hiragana sc=Common scx=Common sc=Inherited scx=Inherited Latin Latn x=y Script`).split(/\s+/)
const SCRIPTS = `Adlam Aghwan Ahom Hluw Arabic Armenian Avestan Balinese Bamum Bassa_Vah Batak Bengali Bhaiksuki Bopomofo
Brahmi Braille Buginese Buhid Canadian_Aboriginal Carian Chakma Cham Cherokee Chorasmian Coptic Cprt Cuneiform
Cypro_Minoan Cyrillic Deseret Devanagari Dives_Akuru Dogra Duployan Egyptian_Hieroglyphs Elbasan Elymaic Ethiopic
Garay Georgian Glagolitic Gothic Grantha Greek Gujarati Gunjala_Gondi Gurmukhi Gurung_Khema Han Hangul
Hanifi_Rohingya Hanunoo Hatran Hebrew Hiragana Imperial_Aramaic Inscriptional_Pahlavi Inscriptional_Parthian Javanese
Kaithi Kannada Katakana Kawi Kayah_Li Kharoshthi Khitan_Small_Script Khmer Khojki Khudawadi Kirat_Rai Lao Latin Lepcha
Limbu Linear_A Linear_B Lisu Lycian Lydian Mahajani Makasar Malayalam Mandaic Manichaean Marchen Masaram_Gondi
Medefaidrin Meetei_Mayek Mende_Kikakui Meroitic_Cursive Meroitic_Hieroglyphs Miao Modi Mongolian Mro Multani Myanmar
Nabataean Nag_Mundari Nandinagari New_Tai_Lue Newa Nko Nushu Nyiakeng_Puachue_Hmong Ogham Ol_Chiki Ol_Onal
Old_Hungarian Old_Italic Old_North_Arabian Old_Permic Old_Persian Old_Sogdian Old_South_Arabian Old_Turkic Old_Uyghur
Oriya Osage Osmanya Pahawh_Hmong Palmyrene Pau_Cin_Hau Phags_Pa Phoenician Psalter_Pahlavi Rejang Runic Samaritan
Saurashtra Sharada Shavian Siddham SignWriting Sinhala Sogdian Sora_Sompeng Soyombo Sundanese Sunuwar Syloti_Nagri
Syriac Tagalog Tagbanwa Tai_Le Tai_Tham Tai_Viet Takri Tamil Tangsa Tangut Telugu Thaana Thai Tibetan Tifinagh
Tirhuta Todhri Toto Tulu_Tigalari Ugaritic Vai Vithkuqi Wancho Warang_Citi Yezidi Yi Zanabazar_Square`.split(/\s+/)
for (const s of SCRIPTS) PROPERTIES.push('sc=' + s, 'Script_Extensions=' + s)
let all = ''
for (let c = 0; c < 0x110000; c++) if (c < 0xD800 || c > 0xDFFF) all += String.fromCodePoint(c)
for (const property of PROPERTIES) {
  let regexp
  try { regexp = new RegExp(`\\p{${property}}+`, 'gu') } catch { emit('property', property, 'none'); continue }
  const runs = []
  for (const m of all.matchAll(regexp)) {
    let from = m[0].codePointAt(0), to = (m[0].charCodeAt(m[0].length - 1) & 0xFC00) === 0xDC00 ? m[0].codePointAt(m[0].length - 2) + 1 : m[0].charCodeAt(m[0].length - 1) + 1
    runs.push([from, to])
  }
  // Surrogates are left out: cut what runs over them.
  emit('property', property, runs.map(([a, b]) => a.toString(16) + '-' + b.toString(16)).join(' '))
}
for (const c of all) {
  const code = c.codePointAt(0).toString(16)
  const upper = c.toUpperCase(), lower = c.toLowerCase()
  if (upper !== c || lower !== c) emit('case', c, upper, lower)
  const forms = ['NFC', 'NFD', 'NFKC', 'NFKD'].map((f) => c.normalize(f))
  if (forms.some((f) => f !== c)) emit('normal', c, ...forms)
}
const PIECES = [...'aAbIiJjıİΣσς.\u0307\u0300\u0301\u0328\u00ADĮįÌÍĨŁßﬁ 1\u03B1\u{1D400}\u0345\u2019:'].concat(['\uD835', '\uDC00', '\u1100', '\u1161', '\u11A8', '\uAC00', '\u0323', '\u0344', '\u0958'])
for (let i = 0; i < 20000; i++) {
  let text = ''
  for (let n = random(8) + 1; n > 0; n--) text += pick(PIECES)
  emit('text_case', text, text.toUpperCase(), text.toLowerCase(), ...['tr', 'lt'].flatMap((l) => [text.toLocaleUpperCase(l), text.toLocaleLowerCase(l)]))
  emit('text_normal', text, ...['NFC', 'NFD', 'NFKC', 'NFKD'].map((f) => text.normalize(f)))
}
