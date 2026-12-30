# charset

The encodings of the Encoding Standard: labels, names, byte order marks and decoders, whole or in pieces, forgiving or fatal.
`TextDecoder`, documents, styles and scripts in legacy encodings use it. Encoding is UTF-8 only, as the web's is.

    let encoding = charset::find("Shift_JIS")   // a number, null for an unknown label
    charset::decode(encoding, bytes)            // UTF-8, without a byte order mark
    charset::sniff(bytes)                       // what a byte order mark says
    var d = charset::Decoder.new(encoding, fatal, ignore_bom)
    try d->decode(piece, more_comes)

The tables are what Chromium 145 decodes, asked pair by pair (`tools/tables.py`); so are 1,800 random byte sequences of
twelve encodings that the tests decode at once, in pieces and strictly (`tools/random_vectors.py`). Where Chromium differs from
the standard in how many U+FFFD broken bytes give, this follows Chromium.
