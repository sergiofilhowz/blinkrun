#!/usr/bin/env python3
"""Checks the decompressors against the reference encoders: `tools/check_codecs.py [gzip] [zstd] [br]`.

Needs `kova build --release`, Python 3.14 (compression.zstd) and libbrotlienc."""
import ctypes, glob, gzip, os, random, subprocess, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, '../kova-out/release/unpack')
SUITES = os.path.join(HERE, '../../../.suites')
rng = random.Random(1)

def corpus():
    yield 'empty', b''
    yield 'one', b'a'
    yield 'zeros', bytes(300_000)
    yield 'random', rng.randbytes(200_000)
    yield 'letters', bytes(rng.choice(b'abcd') for _ in range(100_000))
    yield 'far', (lambda a: a + rng.randbytes(3_000_000) + a)(rng.randbytes(5000))
    yield 'period', b'abcdefghijklm' * 20_000
    for path in ['wpt/url/resources/urltestdata.json', 'ucd16/UnicodeData.txt', 'playwright-core/lib/server/browserContext.js']:
        yield os.path.basename(path), open(os.path.join(SUITES, path), 'rb').read()
    yield 'binary', open(TOOL, 'rb').read()[:3_000_000]

def zstd(data, level):
    from compression import zstd as z
    return z.compress(data, options={z.CompressionParameter.compression_level: level, z.CompressionParameter.window_log: min(23, 27)})

def brotli(data, quality, window=22):
    lib = ctypes.CDLL('libbrotlienc.so.1')
    size = ctypes.c_size_t(len(data) * 2 + 1024)
    out = ctypes.create_string_buffer(size.value)
    assert lib.BrotliEncoderCompress(quality, window, 0, ctypes.c_size_t(len(data)), data, ctypes.byref(size), out)
    return out.raw[:size.value]

def flushed(data):
    c = zlib.compressobj(6, zlib.DEFLATED, -15)
    parts = [c.compress(data[i:i + 5000]) + c.flush(zlib.Z_SYNC_FLUSH) for i in range(0, min(len(data), 100_000), 5000)]
    return b''.join(parts) + c.compress(data[100_000:]) + c.flush()

def run(format, packed, piece):
    return subprocess.run([TOOL, format, str(piece)], input=packed, capture_output=True)

def variants(kinds):
    for name, data in corpus():
        if 'gzip' in kinds:
            for level in (0, 1, 6, 9):
                yield name, f'gzip -{level}', 'gzip', data, gzip.compress(data, level)
            fixed = zlib.compressobj(9, zlib.DEFLATED, -15, 9, zlib.Z_FIXED)
            yield name, 'raw fixed', 'raw', data, fixed.compress(data) + fixed.flush()
            yield name, 'raw flushed', 'raw', data, flushed(data)
            for tail in (b'', b'\x00', rng.randbytes(8), rng.randbytes(9000)):
                raw = [zlib.compressobj(level, zlib.DEFLATED, -15) for level in (0, 6)]
                for packed in [c.compress(data) + c.flush() for c in raw] + [flushed(data)]:
                    judge = zlib.decompressobj(-15)
                    judge.decompress(packed + tail)
                    yield name, f'rest of {len(tail)}', 'rest', judge.unused_data, packed + tail
            yield name, 'zlib', 'deflate', data, zlib.compress(data)
        if 'zstd' in kinds:
            for level in (-5, 1, 3, 9, 19):
                yield name, f'zstd {level}', 'zstd', data, zstd(data, level)
            yield name, 'zstd frames', 'zstd', data + data, zstd(data, 3) + zstd(data, 1)
        if 'br' in kinds:
            for quality in (0, 1, 5, 9, 11):
                if quality > 9 and len(data) > 1_500_000:
                    continue
                yield name, f'br {quality}', 'br', data, brotli(data, quality)
            yield name, 'br window 10', 'br', data, brotli(data, 7, 10)

kinds = sys.argv[1:] or ['gzip', 'zstd', 'br']
good = bad = 0
for name, how, format, data, packed in variants(kinds):
    for piece in ([1, 7] if len(packed) < 100_000 else []) + [1000, 65536]:
        r = run(format, packed, piece)
        if r.returncode == 0 and r.stdout == data:
            good += 1
        else:
            bad += 1
            print('FAILED', name, how, 'pieces of', piece, r.returncode, r.stderr[-300:], len(r.stdout), len(data))
# Broken input is refused or misread, never a crash.
crashes = 0
for format, packed in [('gzip', gzip.compress(open(__file__, 'rb').read())), ('zstd', zstd(open(__file__, 'rb').read(), 19) if 'zstd' in kinds else b''),
                       ('br', brotli(open(__file__, 'rb').read(), 11) if 'br' in kinds else b'')]:
    if format not in kinds:
        continue
    for i in range(400):
        broken = bytearray(packed)
        for _ in range(rng.randint(1, 4)):
            broken[rng.randrange(len(broken))] = rng.randrange(256)
        r = run(format, bytes(broken), 100)
        if r.returncode not in (0, 1):
            crashes += 1
            print('CRASH', format, i, r.returncode, r.stderr[-300:])
print(f'{good} right, {bad} wrong, {crashes} crashes on broken input')
sys.exit(1 if bad or crashes else 0)
