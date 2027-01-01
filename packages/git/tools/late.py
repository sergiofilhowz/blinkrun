#!/usr/bin/env python3
"""A pack whose first object is made from the last one, by name: git's server makes none such, but may."""
import hashlib
import struct
import sys
import zlib


def head(kind, size):
    out = []
    byte = (kind << 4) | (size & 15)
    size >>= 4
    while size:
        out.append(byte | 128)
        byte = size & 127
        size >>= 7
    return bytes(out + [byte])


def name(kind, text):
    return hashlib.sha1(b"%s %d\0" % (kind, len(text)) + text).digest()


base = b"".join(b"line %d\n" % i for i in range(100))
# Its first 300 bytes, a word, and the 200 bytes from 400 on
made = base[:255] + base[255:300] + b"WORD\n" + base[400:600]


def size(n):
    return bytes([n & 127 | 128, n >> 7])


steps = size(len(base)) + size(len(made)) + b"\x90\xff" + b"\x91\xff\x2d" + b"\x05WORD\n" + b"\x93\x90\x01\xc8"
pack = b"PACK" + struct.pack(">II", 2, 2)
pack += head(7, len(steps)) + name(b"blob", base) + zlib.compress(steps)
pack += head(3, len(base)) + zlib.compress(base)
pack += hashlib.sha1(pack).digest()
open(sys.argv[1], "wb").write(pack + name(b"blob", made))
