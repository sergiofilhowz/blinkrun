// What a file of a program begins with on Apple's systems. None is in memory here: what asks for one is told so.
@_exported import Darwin
import Native

@_foreign public struct mach_header_64: Sendable {
    public var magic: UInt32 = 0
    public var cputype: Int32 = 0, cpusubtype: Int32 = 0
    public var filetype: UInt32 = 0, ncmds: UInt32 = 0, sizeofcmds: UInt32 = 0, flags: UInt32 = 0, reserved: UInt32 = 0
    public init() {}
    public init(magic: UInt32, cputype: Int32, cpusubtype: Int32, filetype: UInt32, ncmds: UInt32, sizeofcmds: UInt32, flags: UInt32, reserved: UInt32) { (self.magic, self.cputype, self.cpusubtype, self.filetype, self.ncmds, self.sizeofcmds, self.flags, self.reserved) = (magic, cputype, cpusubtype, filetype, ncmds, sizeofcmds, flags, reserved) }
}
@_foreign public struct load_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32) { (self.cmd, self.cmdsize) = (cmd, cmdsize) }
}
@_foreign public struct segment_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0
    public var segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public var vmaddr: UInt32 = 0, vmsize: UInt32 = 0, fileoff: UInt32 = 0, filesize: UInt32 = 0
    public var maxprot: Int32 = 0, initprot: Int32 = 0
    public var nsects: UInt32 = 0, flags: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), vmaddr: UInt32, vmsize: UInt32, fileoff: UInt32, filesize: UInt32, maxprot: Int32, initprot: Int32, nsects: UInt32, flags: UInt32) { (self.cmd, self.cmdsize, self.segname, self.vmaddr, self.vmsize, self.fileoff, self.filesize, self.maxprot, self.initprot, self.nsects, self.flags) = (cmd, cmdsize, segname, vmaddr, vmsize, fileoff, filesize, maxprot, initprot, nsects, flags) }
}
@_foreign public struct segment_command_64: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0
    public var segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public var vmaddr: UInt64 = 0, vmsize: UInt64 = 0, fileoff: UInt64 = 0, filesize: UInt64 = 0
    public var maxprot: Int32 = 0, initprot: Int32 = 0
    public var nsects: UInt32 = 0, flags: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), vmaddr: UInt64, vmsize: UInt64, fileoff: UInt64, filesize: UInt64, maxprot: Int32, initprot: Int32, nsects: UInt32, flags: UInt32) { (self.cmd, self.cmdsize, self.segname, self.vmaddr, self.vmsize, self.fileoff, self.filesize, self.maxprot, self.initprot, self.nsects, self.flags) = (cmd, cmdsize, segname, vmaddr, vmsize, fileoff, filesize, maxprot, initprot, nsects, flags) }
}
@_foreign public struct section: Sendable {
    public var sectname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public var addr: UInt32 = 0, size: UInt32 = 0, offset: UInt32 = 0, align: UInt32 = 0, reloff: UInt32 = 0, nreloc: UInt32 = 0, flags: UInt32 = 0, reserved1: UInt32 = 0, reserved2: UInt32 = 0
    public init() {}
    public init(sectname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), addr: UInt32, size: UInt32, offset: UInt32, align: UInt32, reloff: UInt32, nreloc: UInt32, flags: UInt32, reserved1: UInt32, reserved2: UInt32) { (self.sectname, self.segname, self.addr, self.size, self.offset, self.align, self.reloff, self.nreloc, self.flags, self.reserved1, self.reserved2) = (sectname, segname, addr, size, offset, align, reloff, nreloc, flags, reserved1, reserved2) }
}
@_foreign public struct section_64: Sendable {
    public var sectname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public var addr: UInt64 = 0, size: UInt64 = 0
    public var offset: UInt32 = 0, align: UInt32 = 0, reloff: UInt32 = 0, nreloc: UInt32 = 0, flags: UInt32 = 0, reserved1: UInt32 = 0, reserved2: UInt32 = 0, reserved3: UInt32 = 0
    public init() {}
    public init(sectname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), segname: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8), addr: UInt64, size: UInt64, offset: UInt32, align: UInt32, reloff: UInt32, nreloc: UInt32, flags: UInt32, reserved1: UInt32, reserved2: UInt32, reserved3: UInt32) { (self.sectname, self.segname, self.addr, self.size, self.offset, self.align, self.reloff, self.nreloc, self.flags, self.reserved1, self.reserved2, self.reserved3) = (sectname, segname, addr, size, offset, align, reloff, nreloc, flags, reserved1, reserved2, reserved3) }
}
@_foreign public struct symtab_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, symoff: UInt32 = 0, nsyms: UInt32 = 0, stroff: UInt32 = 0, strsize: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, symoff: UInt32, nsyms: UInt32, stroff: UInt32, strsize: UInt32) { (self.cmd, self.cmdsize, self.symoff, self.nsyms, self.stroff, self.strsize) = (cmd, cmdsize, symoff, nsyms, stroff, strsize) }
}
@_foreign public struct dysymtab_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, ilocalsym: UInt32 = 0, nlocalsym: UInt32 = 0, iextdefsym: UInt32 = 0, nextdefsym: UInt32 = 0, iundefsym: UInt32 = 0, nundefsym: UInt32 = 0, tocoff: UInt32 = 0, ntoc: UInt32 = 0, modtaboff: UInt32 = 0, nmodtab: UInt32 = 0, extrefsymoff: UInt32 = 0, nextrefsyms: UInt32 = 0, indirectsymoff: UInt32 = 0, nindirectsyms: UInt32 = 0, extreloff: UInt32 = 0, nextrel: UInt32 = 0, locreloff: UInt32 = 0, nlocrel: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, ilocalsym: UInt32, nlocalsym: UInt32, iextdefsym: UInt32, nextdefsym: UInt32, iundefsym: UInt32, nundefsym: UInt32, tocoff: UInt32, ntoc: UInt32, modtaboff: UInt32, nmodtab: UInt32, extrefsymoff: UInt32, nextrefsyms: UInt32, indirectsymoff: UInt32, nindirectsyms: UInt32, extreloff: UInt32, nextrel: UInt32, locreloff: UInt32, nlocrel: UInt32) { (self.cmd, self.cmdsize, self.ilocalsym, self.nlocalsym, self.iextdefsym, self.nextdefsym, self.iundefsym, self.nundefsym, self.tocoff, self.ntoc, self.modtaboff, self.nmodtab, self.extrefsymoff, self.nextrefsyms, self.indirectsymoff, self.nindirectsyms, self.extreloff, self.nextrel, self.locreloff, self.nlocrel) = (cmd, cmdsize, ilocalsym, nlocalsym, iextdefsym, nextdefsym, iundefsym, nundefsym, tocoff, ntoc, modtaboff, nmodtab, extrefsymoff, nextrefsyms, indirectsymoff, nindirectsyms, extreloff, nextrel, locreloff, nlocrel) }
}
@_foreign public struct uuid_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0
    public var uuid: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, uuid: (Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8, Int8)) { (self.cmd, self.cmdsize, self.uuid) = (cmd, cmdsize, uuid) }
}
@_foreign public struct linkedit_data_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, dataoff: UInt32 = 0, datasize: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, dataoff: UInt32, datasize: UInt32) { (self.cmd, self.cmdsize, self.dataoff, self.datasize) = (cmd, cmdsize, dataoff, datasize) }
}
@_foreign public struct encryption_info_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, cryptoff: UInt32, cryptsize: UInt32, cryptid: UInt32) { (self.cmd, self.cmdsize, self.cryptoff, self.cryptsize, self.cryptid) = (cmd, cmdsize, cryptoff, cryptsize, cryptid) }
}
@_foreign public struct encryption_info_command_64: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0, pad: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, cryptoff: UInt32, cryptsize: UInt32, cryptid: UInt32, pad: UInt32) { (self.cmd, self.cmdsize, self.cryptoff, self.cryptsize, self.cryptid, self.pad) = (cmd, cmdsize, cryptoff, cryptsize, cryptid, pad) }
}
@_foreign public struct build_version_command: Sendable {
    public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, platform: UInt32 = 0, minos: UInt32 = 0, sdk: UInt32 = 0, ntools: UInt32 = 0
    public init() {}
    public init(cmd: UInt32, cmdsize: UInt32, platform: UInt32, minos: UInt32, sdk: UInt32, ntools: UInt32) { (self.cmd, self.cmdsize, self.platform, self.minos, self.sdk, self.ntools) = (cmd, cmdsize, platform, minos, sdk, ntools) }
}

public let MH_MAGIC: UInt32 = 0xfeedface, MH_CIGAM: UInt32 = 0xcefaedfe, MH_MAGIC_64: UInt32 = 0xfeedfacf, MH_CIGAM_64: UInt32 = 0xcffaedfe, MH_OBJECT: Int32 = 0x1, MH_EXECUTE: Int32 = 0x2, MH_CORE: Int32 = 0x4, MH_DYLIB: Int32 = 0x6, MH_DYLINKER: Int32 = 0x7, MH_BUNDLE: Int32 = 0x8, MH_DSYM: Int32 = 0xa, MH_NOUNDEFS: Int32 = 0x1, MH_DYLDLINK: Int32 = 0x4, MH_TWOLEVEL: Int32 = 0x80, MH_PIE: Int32 = 0x200000, LC_REQ_DYLD: UInt32 = 0x80000000, LC_SEGMENT: Int32 = 0x1, LC_SYMTAB: Int32 = 0x2, LC_UNIXTHREAD: Int32 = 0x5, LC_DYSYMTAB: Int32 = 0xb, LC_LOAD_DYLIB: Int32 = 0xc, LC_ID_DYLIB: Int32 = 0xd, LC_LOAD_DYLINKER: Int32 = 0xe, LC_LOAD_WEAK_DYLIB: UInt32 = (0x18 | LC_REQ_DYLD), LC_SEGMENT_64: Int32 = 0x19, LC_UUID: Int32 = 0x1b, LC_RPATH: UInt32 = (0x1c | LC_REQ_DYLD), LC_CODE_SIGNATURE: Int32 = 0x1d, LC_REEXPORT_DYLIB: UInt32 = (0x1f | LC_REQ_DYLD), LC_ENCRYPTION_INFO: Int32 = 0x21, LC_DYLD_INFO: Int32 = 0x22, LC_DYLD_INFO_ONLY: UInt32 = (0x22 | LC_REQ_DYLD), LC_VERSION_MIN_IPHONEOS: Int32 = 0x25, LC_FUNCTION_STARTS: Int32 = 0x26, LC_MAIN: UInt32 = (0x28 | LC_REQ_DYLD), LC_DATA_IN_CODE: Int32 = 0x29, LC_SOURCE_VERSION: Int32 = 0x2a, LC_ENCRYPTION_INFO_64: Int32 = 0x2c, LC_BUILD_VERSION: Int32 = 0x32, SECTION_TYPE: Int32 = 0x000000ff, SECTION_ATTRIBUTES: UInt32 = 0xffffff00, S_REGULAR: Int32 = 0x0, S_ZEROFILL: Int32 = 0x1, S_CSTRING_LITERALS: Int32 = 0x2, S_NON_LAZY_SYMBOL_POINTERS: Int32 = 0x6, S_LAZY_SYMBOL_POINTERS: Int32 = 0x7, S_SYMBOL_STUBS: Int32 = 0x8, SEG_PAGEZERO: String = "__PAGEZERO", SEG_TEXT: String = "__TEXT", SECT_TEXT: String = "__text", SEG_DATA: String = "__DATA", SECT_DATA: String = "__data", SECT_BSS: String = "__bss", SEG_LINKEDIT: String = "__LINKEDIT", PLATFORM_MACOS: Int32 = 1, PLATFORM_IOS: Int32 = 2, PLATFORM_MACCATALYST: Int32 = 6, PLATFORM_IOSSIMULATOR: Int32 = 7

public func getsectiondata(_ header: UnsafePointer<mach_header_64>!, _ segment: UnsafePointer<CChar>!, _ section: UnsafePointer<CChar>!, _ size: UnsafeMutablePointer<UInt>!) -> UnsafeMutablePointer<UInt8>! { unready("getsectiondata") }
public func getsegmentdata(_ header: UnsafePointer<mach_header_64>!, _ segment: UnsafePointer<CChar>!, _ size: UnsafeMutablePointer<UInt>!) -> UnsafeMutablePointer<UInt8>! { unready("getsegmentdata") }
public func _dyld_register_func_for_add_image(_ f: (@convention(c) (UnsafePointer<mach_header>?, Int) -> Void)!) { unready("_dyld_register_func_for_add_image") }
