func look(_ text: String) {
    let span = text.utf8Span
    print(span.count, span.isKnownASCII, span.isEmpty)
    var scalars = span.makeUnicodeScalarIterator()
    while let one = scalars.next() { print(one.value, scalars.currentCodeUnitOffset, terminator: " ") }
    print()
    print(scalars.previous()!, scalars.skipBack(by: 2), scalars.currentCodeUnitOffset)
    var characters = span.makeCharacterIterator()
    while let one = characters.next() { print(one.unicodeScalars.count, characters.currentCodeUnitOffset, terminator: " ") }
    print()
    print(characters.skipBack(by: 2), characters.currentCodeUnitOffset)
    characters.reset(roundingForwardsFrom: 5)
    print(characters.currentCodeUnitOffset)
    print(span.charactersEqual(to: "ne\u{301}🇨🇦\r\n!"), span.unicodeScalarsEqual(to: "ne\u{301}".unicodeScalars), span.bytesEqual(to: Array(text.utf8)))
    print(String(copying: span) == text)
}
look("né🇨🇦\r\n!")

for bytes in [[0x61, 0x80], [0xC0, 0xAF], [0xED, 0xA0, 0x80], [0xF4, 0x90, 0x80, 0x80], [0x61, 0xE2, 0x82], [0xFF]] as [[UInt8]] {
    do throws(UTF8.ValidationError) {
        let good = try UTF8Span(validating: bytes.span)
        print(good.count)
    } catch {
        print(error.kind, error.byteOffsets)
    }
}

var breaks = Unicode._CharacterRecognizer()
print("a\u{301}🇨🇦🇺\r\nb".unicodeScalars.map { breaks.hasBreak(before: $0) })

// Where an iterator begins again is between scalars, and may be within a character.
func round(_ text: String) {
    let span = text.utf8Span
    for i in 0...span.count {
        var iterator = span.makeCharacterIterator()
        iterator.reset(roundingForwardsFrom: i)
        let forwards = iterator.currentCodeUnitOffset, next = iterator.next()
        iterator.reset(roundingBackwardsFrom: i)
        let backwards = iterator.currentCodeUnitOffset, before = iterator.previous()
        print("\(i):\(forwards),\(next?.unicodeScalars.count ?? 0),\(backwards),\(before?.unicodeScalars.count ?? 0)", terminator: " ")
    }
    print()
}
round("né🇨🇦\r\n!")
round("e\u{301}x\u{301}\u{302}y")
round("👩‍👩‍👧 a")
