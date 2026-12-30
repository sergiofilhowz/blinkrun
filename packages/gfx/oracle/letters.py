#!/usr/bin/env python3
"""Has Chromium draw the lines of src/text.test.kova, each hinted in a way of its own, and upright ones: python3 oracle/letters.py"""
import base64, json, os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(PACKAGE))
os.environ.setdefault('ORACLE_DIR', '/var/tmp/gfxwork')
FILES = {'page': PACKAGE + '/src/testdata/page.woff2', 'free': ROOT + '/fonts/truetype/freefont/FreeSans.ttf',
         'mono': ROOT + '/fonts/truetype/liberation/LiberationMono-Regular.ttf', 'loma': ROOT + '/fonts/opentype/tlwg/Loma.otf',
         'ipa': ROOT + '/fonts/opentype/ipafont-gothic/ipag.ttf'}
# Font, colour and text of lines 32 px apart, as in the test.
LINES = [("16px Arial", "#000", "Hamburg fjord 123"), ("italic 700 18px serif", "#a02040", "Vow of Quartz"), ("14px monospace", "#111827", "let x = 漢字;"),
         ("650 17px page", "#000", "Two AVATAR, 1,23"), ("15px free", "#345", "Hinted by FreeType"), ("13px mono", "#000", "Run by its program"),
         ("19px loma", "#000", "Adobe stems"), ("20px Arial", "rgba(20,90,200,.6)", "a😀b 👍🏽")]
# These run down and up the right side: where they start, and the matrix.
TURNED = [("16px Arial", "Turned (after) fitting", 224, 4, "0,1,-1,0,0,0"), ("15px free", "Mirrors, quarters 90", 226, 252, "0,-1,1,0,0,0")]
css = ''.join(f"@font-face{{font-family:{n};font-weight:{'100 900' if n == 'page' else '400'};src:url(data:font/ttf;base64,{base64.b64encode(open(p, 'rb').read()).decode()})}}" for n, p in FILES.items())
html = f"<!doctype html><html lang=en><style>{css}div{{position:absolute;left:4px;white-space:pre}}</style><body style='margin:0;background:#fff'>"
for i, (font, color, text) in enumerate(LINES):
    html += f"<div style='top:{i * 32 + 2}px;font:{font};line-height:28px;color:{color}'>{text}</div>"
for font, text, x, y, matrix in TURNED:
    html += f"<div style='left:{x}px;top:{y}px;transform-origin:0 0;transform:matrix({matrix});font:{font};line-height:28px'>{text}</div>"
# Vertical lines 32 px apart whose letters stand upright.
UPRIGHT = [("16px Arial", "Hg 漢字a"), ("16px IPAGothic", "縦「あ」ゃ。"), ("19px ipa", "縦書き—ー"), ("14px 'WenQuanYi Zen Hei'", "字、「水」…"),
           ("17px page", "Agy 12"), ("15px loma", "Stems"), ("20px serif", "a😀b"), ("13px mono;letter-spacing:3px", "far out")]
upright = html[:html.index('<div')]
for i, (font, text) in enumerate(UPRIGHT):
    upright += f"<div lang=en style=\"left:{i * 32 + 2}px;top:3px;writing-mode:vertical-rl;text-orientation:upright;font:{font.replace(';', ';line-height:28px;', 1) if ';' in font else font + ';line-height:28px'}\">{text}</div>"
for name, page, high in [('letters', html, 256), ('upright', upright, 128)]:
    png, made = f'{PACKAGE}/src/testdata/{name}.png', f"{os.environ['ORACLE_DIR']}/{name}.png"
    subprocess.run([ROOT + '/tools/oracle/oracle.sh'], input=json.dumps({'html': page, 'width': 256, 'height': high, 'png': made}) + '\n', text=True, capture_output=True, check=True)
    open(png, 'wb').write(open(made, 'rb').read())
    print(name, os.path.getsize(png), 'bytes')
