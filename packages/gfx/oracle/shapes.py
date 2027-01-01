#!/usr/bin/env python3
"""Sets the glyphs of `glyphs` beside those of the HarfBuzz of this machine (libharfbuzz.so.0, which only this script loads):
python3 oracle/shapes.py <file.ttf> <file with a word on each line> [how many differences to show].
Needs a build: kova build --release cmd/glyphs."""
import ctypes, os, subprocess, sys
PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
H = ctypes.CDLL('libharfbuzz.so.0')
P, U = ctypes.c_void_p, ctypes.c_uint
for name, back, *args in [('blob_create_from_file', P, ctypes.c_char_p), ('face_create', P, P, U), ('font_create', P, P), ('face_get_upem', U, P), ('font_set_scale', None, P, ctypes.c_int, ctypes.c_int),
                          ('buffer_create', P), ('buffer_clear_contents', None, P), ('buffer_add_utf32', None, P, P, ctypes.c_int, U, ctypes.c_int), ('buffer_guess_segment_properties', None, P), ('buffer_get_direction', ctypes.c_int, P),
                          ('buffer_set_language', None, P, P), ('language_from_string', P, ctypes.c_char_p, ctypes.c_int), ('shape', None, P, P, P, U),
                          ('buffer_get_glyph_infos', P, P, ctypes.POINTER(U)), ('buffer_get_glyph_positions', P, P, ctypes.POINTER(U))]:
    f = getattr(H, 'hb_' + name); f.restype = back; f.argtypes = args

def harfbuzz(font, words):
    face = H.hb_face_create(H.hb_blob_create_from_file(font.encode()), 0)
    f, em, buf = H.hb_font_create(face), H.hb_face_get_upem(face), H.hb_buffer_create()
    H.hb_font_set_scale(f, em, em)
    for w in words:
        H.hb_buffer_clear_contents(buf)
        letters = (ctypes.c_uint32 * len(w))(*map(ord, w))
        H.hb_buffer_add_utf32(buf, letters, len(w), 0, len(w))
        H.hb_buffer_set_language(buf, H.hb_language_from_string(b'und', -1))
        H.hb_buffer_guess_segment_properties(buf)
        H.hb_shape(f, buf, None, 0)
        n = U()
        a = ctypes.cast(H.hb_buffer_get_glyph_infos(buf, n), ctypes.POINTER(ctypes.c_uint32 * 5))
        b = ctypes.cast(H.hb_buffer_get_glyph_positions(buf, n), ctypes.POINTER(ctypes.c_int32 * 5))
        glyphs = [(a[i][0], a[i][2], b[i][0], b[i][2], b[i][3]) for i in range(n.value)]
        # Ours come in the order they are read in.
        yield glyphs[::-1] if H.hb_buffer_get_direction(buf) == 5 else glyphs

def ours(font, words):
    p = subprocess.run([PACKAGE + '/kova-out/release/glyphs', font], input='\n'.join(words) + '\n', capture_output=True, text=True, check=True)
    for line in p.stdout.split('\n')[:len(words)]:
        yield [tuple(map(int, g.split(','))) for g in line.split()]

if __name__ == '__main__':
    font, words = sys.argv[1], [w for w in open(sys.argv[2], encoding='utf-8').read().split('\n') if w]
    show = int(sys.argv[3]) if len(sys.argv) > 3 else 5
    same = glyphs = 0
    for w, a, b in zip(words, harfbuzz(font, words), ours(font, words)):
        glyphs += [g[0] for g in a] == [g[0] for g in b]
        if a == b: same += 1
        elif show:
            show -= 1
            print(w, ' '.join(f'{ord(c):04X}' for c in w)); print('   HarfBuzz', a); print('   ours    ', b)
    print(f'{os.path.basename(font)}: {len(words)} words, {same} equal, {glyphs} with the same glyphs')
