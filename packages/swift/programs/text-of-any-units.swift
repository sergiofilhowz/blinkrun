print(String(validating: AnySequence([72, 105] as [UInt8]), as: UTF8.self) ?? "nil", String(validating: [0xC3, 0x28].lazy.map { UInt8($0) }, as: UTF8.self) ?? "nil")
print(String(validating: [72, 0xD83D, 0xDE00] as [UInt16], as: UTF16.self) ?? "nil", String(validating: stride(from: UInt8(65), to: 70, by: 1), as: UTF8.self) ?? "nil")
