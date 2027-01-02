import Darwin

// MARK: The parts of the tables that are in a font's file (SFNTLayoutTypes, SFNTTypes)

// For programs that read them by themselves (CTFontCopyTable): plain numbers in the order of the file, as it has them, the highest byte first.

public typealias ATSFontRef = UInt32
public typealias BslnBaselineClass = UInt32
public typealias BslnBaselineRecord = (Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed, Fixed)
public typealias BslnTableFormat = UInt16
public typealias BslnTablePtr = UnsafeMutablePointer<BslnTable>
public typealias FontLanguageCode = UInt32
public typealias FontNameCode = UInt32
public typealias FontPlatformCode = UInt32
public typealias FontScriptCode = UInt32
public typealias JustPCActionType = UInt16
public typealias JustPCUnconditionalAddAction = UInt16
public typealias JustificationFlags = UInt16
public typealias KernArrayOffset = UInt16
public typealias KernKerningValue = Int16
public typealias KernOffsetTablePtr = UnsafeMutablePointer<KernOffsetTable>
public typealias KernOrderedListEntryPtr = UnsafeMutablePointer<KernOrderedListEntry>
public typealias KernSubtableHeaderPtr = UnsafeMutablePointer<KernSubtableHeader>
public typealias KernSubtableInfo = UInt16
public typealias KernTableFormat = UInt8
public typealias KernTableHeaderHandle = UnsafeMutablePointer<KernTableHeaderPtr?>
public typealias KernTableHeaderPtr = UnsafeMutablePointer<KernTableHeader>
public typealias KerxArrayOffset = UInt32
public typealias KerxOrderedListEntryPtr = UnsafeMutablePointer<KerxOrderedListEntry>
public typealias KerxSubtableCoverage = UInt32
public typealias KerxSubtableHeaderPtr = UnsafeMutablePointer<KerxSubtableHeader>
public typealias KerxTableHeaderHandle = UnsafeMutablePointer<KerxTableHeaderPtr?>
public typealias KerxTableHeaderPtr = UnsafeMutablePointer<KerxTableHeader>
public typealias LcarCaretTablePtr = UnsafeMutablePointer<LcarCaretTable>
public typealias MortLigatureActionEntry = UInt32
public typealias MortSubtableMaskFlags = UInt32
public typealias OpbdTableFormat = UInt16
public typealias PropCharProperties = UInt16
public typealias SFNTLookupKind = UInt32
public typealias SFNTLookupOffset = UInt16
public typealias SFNTLookupTableFormat = UInt16
public typealias SFNTLookupTableHandle = UnsafeMutablePointer<SFNTLookupTablePtr?>
public typealias SFNTLookupTablePtr = UnsafeMutablePointer<SFNTLookupTable>
public typealias SFNTLookupValue = UInt16
public typealias STClass = UInt8
public typealias STEntryIndex = UInt8
public typealias STXClass = UInt16
public typealias STXClassTable = SFNTLookupTable
public typealias STXEntryIndex = UInt16
public typealias STXStateIndex = UInt16
public typealias TrakValue = Int16

@_foreign public struct LtagStringRange { public var offset: UInt16, length: UInt16; public init(offset: UInt16 = 0, length: UInt16 = 0) { (self.offset, self.length) = (offset, length) } }
@_foreign public struct LtagTable { public var version: UInt32, flags: UInt32, numTags: UInt32, tagRange: LtagStringRange; public init(version: UInt32 = 0, flags: UInt32 = 0, numTags: UInt32 = 0, tagRange: LtagStringRange = .init()) { (self.version, self.flags, self.numTags, self.tagRange) = (version, flags, numTags, tagRange) } }
@_foreign public struct SFNTLookupVectorHeader { public var valueSize: UInt16, firstGlyph: UInt16, count: UInt16, values: UInt8; public init(valueSize: UInt16 = 0, firstGlyph: UInt16 = 0, count: UInt16 = 0, values: UInt8 = 0) { (self.valueSize, self.firstGlyph, self.count, self.values) = (valueSize, firstGlyph, count, values) } }
@_foreign public struct AnchorPoint { public var x: Int16, y: Int16; public init(x: Int16 = 0, y: Int16 = 0) { (self.x, self.y) = (x, y) } }
@_foreign public struct AnchorPointTable { public var nPoints: UInt32, points: AnchorPoint; public init(nPoints: UInt32 = 0, points: AnchorPoint = .init()) { (self.nPoints, self.points) = (nPoints, points) } }
@_foreign public struct AnkrTable { public var version: UInt16, flags: UInt16, lookupTableOffset: UInt32, anchorPointTableOffset: UInt32; public init(version: UInt16 = 0, flags: UInt16 = 0, lookupTableOffset: UInt32 = 0, anchorPointTableOffset: UInt32 = 0) { (self.version, self.flags, self.lookupTableOffset, self.anchorPointTableOffset) = (version, flags, lookupTableOffset, anchorPointTableOffset) } }
@_foreign public struct BslnFormat0Part { public var deltas: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16); public init(deltas: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) { self.deltas = deltas } }
@_foreign public struct BslnFormat1Part { public var deltas: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16), mappingData: SFNTLookupTable; public init(deltas: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), mappingData: SFNTLookupTable = .init()) { (self.deltas, self.mappingData) = (deltas, mappingData) } }
@_foreign public struct BslnFormat2Part { public var stdGlyph: UInt16, ctlPoints: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16); public init(stdGlyph: UInt16 = 0, ctlPoints: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) { (self.stdGlyph, self.ctlPoints) = (stdGlyph, ctlPoints) } }
@_foreign public struct BslnFormat3Part { public var stdGlyph: UInt16, ctlPoints: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16), mappingData: SFNTLookupTable; public init(stdGlyph: UInt16 = 0, ctlPoints: (Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16, Int16) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), mappingData: SFNTLookupTable = .init()) { (self.stdGlyph, self.ctlPoints, self.mappingData) = (stdGlyph, ctlPoints, mappingData) } }
/// One of these, which share their room
@_foreign public struct BslnFormatUnion {
    private var room = BslnFormat3Part()
    public init() {}
    public init(fmt0Part: BslnFormat0Part) { self.fmt0Part = fmt0Part }
    public init(fmt1Part: BslnFormat1Part) { self.fmt1Part = fmt1Part }
    public init(fmt2Part: BslnFormat2Part) { self.fmt2Part = fmt2Part }
    public init(fmt3Part: BslnFormat3Part) { self.fmt3Part = fmt3Part }
    public var fmt0Part: BslnFormat0Part { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: BslnFormat0Part.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: BslnFormat0Part.self) } } }
    public var fmt1Part: BslnFormat1Part { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: BslnFormat1Part.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: BslnFormat1Part.self) } } }
    public var fmt2Part: BslnFormat2Part { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: BslnFormat2Part.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: BslnFormat2Part.self) } } }
    public var fmt3Part: BslnFormat3Part { get { room } set { room = newValue } }
}
@_foreign public struct BslnTable { public var version: Fixed, format: BslnTableFormat, defaultBaseline: UInt16, parts: BslnFormatUnion; public init(version: Fixed = 0, format: BslnTableFormat = 0, defaultBaseline: UInt16 = 0, parts: BslnFormatUnion = .init()) { (self.version, self.format, self.defaultBaseline, self.parts) = (version, format, defaultBaseline, parts) } }
@_foreign public struct FontVariation { public var name: FourCharCode, value: Fixed; public init(name: FourCharCode = 0, value: Fixed = 0) { (self.name, self.value) = (name, value) } }
@_foreign public struct JustDirectionTable { public var justClass: UInt16, widthDeltaClusters: UInt16, postcomp: UInt16, lookup: SFNTLookupTable; public init(justClass: UInt16 = 0, widthDeltaClusters: UInt16 = 0, postcomp: UInt16 = 0, lookup: SFNTLookupTable = .init()) { (self.justClass, self.widthDeltaClusters, self.postcomp, self.lookup) = (justClass, widthDeltaClusters, postcomp, lookup) } }
@_foreign public struct JustPCAction { public var actionCount: UInt32, actions: JustPCActionSubrecord; public init(actionCount: UInt32 = 0, actions: JustPCActionSubrecord = .init()) { (self.actionCount, self.actions) = (actionCount, actions) } }
@_foreign public struct JustPCActionSubrecord { public var theClass: UInt16, theType: JustPCActionType, length: UInt32, data: UInt32; public init(theClass: UInt16 = 0, theType: JustPCActionType = 0, length: UInt32 = 0, data: UInt32 = 0) { (self.theClass, self.theType, self.length, self.data) = (theClass, theType, length, data) } }
@_foreign public struct JustPCConditionalAddAction { public var substThreshold: Fixed, addGlyph: UInt16, substGlyph: UInt16; public init(substThreshold: Fixed = 0, addGlyph: UInt16 = 0, substGlyph: UInt16 = 0) { (self.substThreshold, self.addGlyph, self.substGlyph) = (substThreshold, addGlyph, substGlyph) } }
@_foreign public struct JustPCDecompositionAction { public var lowerLimit: Fixed, upperLimit: Fixed, order: UInt16, count: UInt16, glyphs: UInt16; public init(lowerLimit: Fixed = 0, upperLimit: Fixed = 0, order: UInt16 = 0, count: UInt16 = 0, glyphs: UInt16 = 0) { (self.lowerLimit, self.upperLimit, self.order, self.count, self.glyphs) = (lowerLimit, upperLimit, order, count, glyphs) } }
@_foreign public struct JustPCDuctilityAction { public var ductilityAxis: UInt32, minimumLimit: Fixed, noStretchValue: Fixed, maximumLimit: Fixed; public init(ductilityAxis: UInt32 = 0, minimumLimit: Fixed = 0, noStretchValue: Fixed = 0, maximumLimit: Fixed = 0) { (self.ductilityAxis, self.minimumLimit, self.noStretchValue, self.maximumLimit) = (ductilityAxis, minimumLimit, noStretchValue, maximumLimit) } }
@_foreign public struct JustPCGlyphRepeatAddAction { public var flags: UInt16, glyph: UInt16; public init(flags: UInt16 = 0, glyph: UInt16 = 0) { (self.flags, self.glyph) = (flags, glyph) } }
@_foreign public struct JustPostcompTable { public var lookupTable: SFNTLookupTable; public init(lookupTable: SFNTLookupTable = .init()) { self.lookupTable = lookupTable } }
@_foreign public struct JustTable { public var version: Fixed, format: UInt16, horizHeaderOffset: UInt16, vertHeaderOffset: UInt16; public init(version: Fixed = 0, format: UInt16 = 0, horizHeaderOffset: UInt16 = 0, vertHeaderOffset: UInt16 = 0) { (self.version, self.format, self.horizHeaderOffset, self.vertHeaderOffset) = (version, format, horizHeaderOffset, vertHeaderOffset) } }
@_foreign public struct JustWidthDeltaEntry { public var justClass: UInt32, beforeGrowLimit: Fixed, beforeShrinkLimit: Fixed, afterGrowLimit: Fixed, afterShrinkLimit: Fixed, growFlags: JustificationFlags, shrinkFlags: JustificationFlags; public init(justClass: UInt32 = 0, beforeGrowLimit: Fixed = 0, beforeShrinkLimit: Fixed = 0, afterGrowLimit: Fixed = 0, afterShrinkLimit: Fixed = 0, growFlags: JustificationFlags = 0, shrinkFlags: JustificationFlags = 0) { (self.justClass, self.beforeGrowLimit, self.beforeShrinkLimit, self.afterGrowLimit, self.afterShrinkLimit, self.growFlags, self.shrinkFlags) = (justClass, beforeGrowLimit, beforeShrinkLimit, afterGrowLimit, afterShrinkLimit, growFlags, shrinkFlags) } }
@_foreign public struct JustWidthDeltaGroup { public var count: UInt32, entries: JustWidthDeltaEntry; public init(count: UInt32 = 0, entries: JustWidthDeltaEntry = .init()) { (self.count, self.entries) = (count, entries) } }
/// One of these, which share their room
@_foreign public struct KernFormatSpecificHeader {
    private var room = KernIndexArrayHeader()
    public init() {}
    public init(indexArray: KernIndexArrayHeader) { self.indexArray = indexArray }
    public init(orderedList: KernOrderedListHeader) { self.orderedList = orderedList }
    public init(simpleArray: KernSimpleArrayHeader) { self.simpleArray = simpleArray }
    public init(stateTable: KernStateHeader) { self.stateTable = stateTable }
    public var indexArray: KernIndexArrayHeader { get { room } set { room = newValue } }
    public var orderedList: KernOrderedListHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KernOrderedListHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KernOrderedListHeader.self) } } }
    public var simpleArray: KernSimpleArrayHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KernSimpleArrayHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KernSimpleArrayHeader.self) } } }
    public var stateTable: KernStateHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KernStateHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KernStateHeader.self) } } }
}
@_foreign public struct KernIndexArrayHeader { public var glyphCount: UInt16, kernValueCount: UInt8, leftClassCount: UInt8, rightClassCount: UInt8, flags: UInt8, kernValue: Int16, leftClass: UInt8, rightClass: UInt8, kernIndex: UInt8; public init(glyphCount: UInt16 = 0, kernValueCount: UInt8 = 0, leftClassCount: UInt8 = 0, rightClassCount: UInt8 = 0, flags: UInt8 = 0, kernValue: Int16 = 0, leftClass: UInt8 = 0, rightClass: UInt8 = 0, kernIndex: UInt8 = 0) { (self.glyphCount, self.kernValueCount, self.leftClassCount, self.rightClassCount, self.flags, self.kernValue, self.leftClass, self.rightClass, self.kernIndex) = (glyphCount, kernValueCount, leftClassCount, rightClassCount, flags, kernValue, leftClass, rightClass, kernIndex) } }
@_foreign public struct KernKerningPair { public var left: UInt16, right: UInt16; public init(left: UInt16 = 0, right: UInt16 = 0) { (self.left, self.right) = (left, right) } }
@_foreign public struct KernOffsetTable { public var firstGlyph: UInt16, nGlyphs: UInt16, offsetTable: KernArrayOffset; public init(firstGlyph: UInt16 = 0, nGlyphs: UInt16 = 0, offsetTable: KernArrayOffset = 0) { (self.firstGlyph, self.nGlyphs, self.offsetTable) = (firstGlyph, nGlyphs, offsetTable) } }
@_foreign public struct KernOrderedListEntry { public var pair: KernKerningPair, value: KernKerningValue; public init(pair: KernKerningPair = .init(), value: KernKerningValue = 0) { (self.pair, self.value) = (pair, value) } }
@_foreign public struct KernOrderedListHeader { public var nPairs: UInt16, searchRange: UInt16, entrySelector: UInt16, rangeShift: UInt16, table: UInt16; public init(nPairs: UInt16 = 0, searchRange: UInt16 = 0, entrySelector: UInt16 = 0, rangeShift: UInt16 = 0, table: UInt16 = 0) { (self.nPairs, self.searchRange, self.entrySelector, self.rangeShift, self.table) = (nPairs, searchRange, entrySelector, rangeShift, table) } }
@_foreign public struct KernSimpleArrayHeader { public var rowWidth: UInt16, leftOffsetTable: UInt16, rightOffsetTable: UInt16, theArray: KernArrayOffset, firstTable: UInt16; public init(rowWidth: UInt16 = 0, leftOffsetTable: UInt16 = 0, rightOffsetTable: UInt16 = 0, theArray: KernArrayOffset = 0, firstTable: UInt16 = 0) { (self.rowWidth, self.leftOffsetTable, self.rightOffsetTable, self.theArray, self.firstTable) = (rowWidth, leftOffsetTable, rightOffsetTable, theArray, firstTable) } }
@_foreign public struct KernStateEntry { public var newState: UInt16, flags: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0) { (self.newState, self.flags) = (newState, flags) } }
@_foreign public struct KernStateHeader { public var header: STHeader, valueTable: UInt16, firstTable: UInt8; public init(header: STHeader = .init(), valueTable: UInt16 = 0, firstTable: UInt8 = 0) { (self.header, self.valueTable, self.firstTable) = (header, valueTable, firstTable) } }
@_foreign public struct KernSubtableHeader { public var length: Int32, stInfo: KernSubtableInfo, tupleIndex: Int16, fsHeader: KernFormatSpecificHeader; public init(length: Int32 = 0, stInfo: KernSubtableInfo = 0, tupleIndex: Int16 = 0, fsHeader: KernFormatSpecificHeader = .init()) { (self.length, self.stInfo, self.tupleIndex, self.fsHeader) = (length, stInfo, tupleIndex, fsHeader) } }
@_foreign public struct KernTableHeader { public var version: Fixed, nTables: Int32, firstSubtable: UInt16; public init(version: Fixed = 0, nTables: Int32 = 0, firstSubtable: UInt16 = 0) { (self.version, self.nTables, self.firstSubtable) = (version, nTables, firstSubtable) } }
@_foreign public struct KernVersion0Header { public var version: UInt16, nTables: UInt16, firstSubtable: UInt16; public init(version: UInt16 = 0, nTables: UInt16 = 0, firstSubtable: UInt16 = 0) { (self.version, self.nTables, self.firstSubtable) = (version, nTables, firstSubtable) } }
@_foreign public struct KernVersion0SubtableHeader { public var version: UInt16, length: UInt16, stInfo: KernSubtableInfo, fsHeader: KernFormatSpecificHeader; public init(version: UInt16 = 0, length: UInt16 = 0, stInfo: KernSubtableInfo = 0, fsHeader: KernFormatSpecificHeader = .init()) { (self.version, self.length, self.stInfo, self.fsHeader) = (version, length, stInfo, fsHeader) } }
@_foreign public struct KerxAnchorPointAction { public var markAnchorPoint: UInt16, currAnchorPoint: UInt16; public init(markAnchorPoint: UInt16 = 0, currAnchorPoint: UInt16 = 0) { (self.markAnchorPoint, self.currAnchorPoint) = (markAnchorPoint, currAnchorPoint) } }
@_foreign public struct KerxControlPointAction { public var markControlPoint: UInt16, currControlPoint: UInt16; public init(markControlPoint: UInt16 = 0, currControlPoint: UInt16 = 0) { (self.markControlPoint, self.currControlPoint) = (markControlPoint, currControlPoint) } }
@_foreign public struct KerxControlPointEntry { public var newState: UInt16, flags: UInt16, actionIndex: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0, actionIndex: UInt16 = 0) { (self.newState, self.flags, self.actionIndex) = (newState, flags, actionIndex) } }
@_foreign public struct KerxControlPointHeader { public var header: STXHeader, flags: UInt32, firstTable: UInt8; public init(header: STXHeader = .init(), flags: UInt32 = 0, firstTable: UInt8 = 0) { (self.header, self.flags, self.firstTable) = (header, flags, firstTable) } }
@_foreign public struct KerxCoordinateAction { public var markX: UInt16, markY: UInt16, currX: UInt16, currY: UInt16; public init(markX: UInt16 = 0, markY: UInt16 = 0, currX: UInt16 = 0, currY: UInt16 = 0) { (self.markX, self.markY, self.currX, self.currY) = (markX, markY, currX, currY) } }
/// One of these, which share their room
@_foreign public struct KerxFormatSpecificHeader {
    private var room = KerxIndexArrayHeader()
    public init() {}
    public init(controlPoint: KerxControlPointHeader) { self.controlPoint = controlPoint }
    public init(indexArray: KerxIndexArrayHeader) { self.indexArray = indexArray }
    public init(orderedList: KerxOrderedListHeader) { self.orderedList = orderedList }
    public init(simpleArray: KerxSimpleArrayHeader) { self.simpleArray = simpleArray }
    public init(stateTable: KerxStateHeader) { self.stateTable = stateTable }
    public var controlPoint: KerxControlPointHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KerxControlPointHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KerxControlPointHeader.self) } } }
    public var indexArray: KerxIndexArrayHeader { get { room } set { room = newValue } }
    public var orderedList: KerxOrderedListHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KerxOrderedListHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KerxOrderedListHeader.self) } } }
    public var simpleArray: KerxSimpleArrayHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KerxSimpleArrayHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KerxSimpleArrayHeader.self) } } }
    public var stateTable: KerxStateHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: KerxStateHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: KerxStateHeader.self) } } }
}
@_foreign public struct KerxIndexArrayHeader { public var flags: UInt32, rowCount: UInt16, columnCount: UInt16, rowIndexTableOffset: UInt32, columnIndexTableOffset: UInt32, kerningArrayOffset: UInt32, kerningVectorOffset: UInt32; public init(flags: UInt32 = 0, rowCount: UInt16 = 0, columnCount: UInt16 = 0, rowIndexTableOffset: UInt32 = 0, columnIndexTableOffset: UInt32 = 0, kerningArrayOffset: UInt32 = 0, kerningVectorOffset: UInt32 = 0) { (self.flags, self.rowCount, self.columnCount, self.rowIndexTableOffset, self.columnIndexTableOffset, self.kerningArrayOffset, self.kerningVectorOffset) = (flags, rowCount, columnCount, rowIndexTableOffset, columnIndexTableOffset, kerningArrayOffset, kerningVectorOffset) } }
@_foreign public struct KerxKerningPair { public var left: UInt16, right: UInt16; public init(left: UInt16 = 0, right: UInt16 = 0) { (self.left, self.right) = (left, right) } }
@_foreign public struct KerxOrderedListEntry { public var pair: KerxKerningPair, value: KernKerningValue; public init(pair: KerxKerningPair = .init(), value: KernKerningValue = 0) { (self.pair, self.value) = (pair, value) } }
@_foreign public struct KerxOrderedListHeader { public var nPairs: UInt32, searchRange: UInt32, entrySelector: UInt32, rangeShift: UInt32, table: UInt32; public init(nPairs: UInt32 = 0, searchRange: UInt32 = 0, entrySelector: UInt32 = 0, rangeShift: UInt32 = 0, table: UInt32 = 0) { (self.nPairs, self.searchRange, self.entrySelector, self.rangeShift, self.table) = (nPairs, searchRange, entrySelector, rangeShift, table) } }
@_foreign public struct KerxSimpleArrayHeader { public var rowWidth: UInt32, leftOffsetTable: UInt32, rightOffsetTable: UInt32, theArray: KerxArrayOffset, firstTable: UInt32; public init(rowWidth: UInt32 = 0, leftOffsetTable: UInt32 = 0, rightOffsetTable: UInt32 = 0, theArray: KerxArrayOffset = 0, firstTable: UInt32 = 0) { (self.rowWidth, self.leftOffsetTable, self.rightOffsetTable, self.theArray, self.firstTable) = (rowWidth, leftOffsetTable, rightOffsetTable, theArray, firstTable) } }
@_foreign public struct KerxStateEntry { public var newState: UInt16, flags: UInt16, valueIndex: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0, valueIndex: UInt16 = 0) { (self.newState, self.flags, self.valueIndex) = (newState, flags, valueIndex) } }
@_foreign public struct KerxStateHeader { public var header: STXHeader, valueTable: UInt32, firstTable: UInt8; public init(header: STXHeader = .init(), valueTable: UInt32 = 0, firstTable: UInt8 = 0) { (self.header, self.valueTable, self.firstTable) = (header, valueTable, firstTable) } }
@_foreign public struct KerxSubtableHeader { public var length: UInt32, stInfo: KerxSubtableCoverage, tupleCount: UInt32, fsHeader: KerxFormatSpecificHeader; public init(length: UInt32 = 0, stInfo: KerxSubtableCoverage = 0, tupleCount: UInt32 = 0, fsHeader: KerxFormatSpecificHeader = .init()) { (self.length, self.stInfo, self.tupleCount, self.fsHeader) = (length, stInfo, tupleCount, fsHeader) } }
@_foreign public struct KerxTableHeader { public var version: Fixed, nTables: UInt32, firstSubtable: UInt32; public init(version: Fixed = 0, nTables: UInt32 = 0, firstSubtable: UInt32 = 0) { (self.version, self.nTables, self.firstSubtable) = (version, nTables, firstSubtable) } }
@_foreign public struct LcarCaretClassEntry { public var count: UInt16, partials: UInt16; public init(count: UInt16 = 0, partials: UInt16 = 0) { (self.count, self.partials) = (count, partials) } }
@_foreign public struct LcarCaretTable { public var version: Fixed, format: UInt16, lookup: SFNTLookupTable; public init(version: Fixed = 0, format: UInt16 = 0, lookup: SFNTLookupTable = .init()) { (self.version, self.format, self.lookup) = (version, format, lookup) } }
@_foreign public struct MortChain { public var defaultFlags: MortSubtableMaskFlags, length: UInt32, nFeatures: UInt16, nSubtables: UInt16, featureEntries: MortFeatureEntry; public init(defaultFlags: MortSubtableMaskFlags = 0, length: UInt32 = 0, nFeatures: UInt16 = 0, nSubtables: UInt16 = 0, featureEntries: MortFeatureEntry = .init()) { (self.defaultFlags, self.length, self.nFeatures, self.nSubtables, self.featureEntries) = (defaultFlags, length, nFeatures, nSubtables, featureEntries) } }
@_foreign public struct MortContextualSubtable { public var header: STHeader, substitutionTableOffset: UInt16; public init(header: STHeader = .init(), substitutionTableOffset: UInt16 = 0) { (self.header, self.substitutionTableOffset) = (header, substitutionTableOffset) } }
@_foreign public struct MortFeatureEntry { public var featureType: UInt16, featureSelector: UInt16, enableFlags: MortSubtableMaskFlags, disableFlags: MortSubtableMaskFlags; public init(featureType: UInt16 = 0, featureSelector: UInt16 = 0, enableFlags: MortSubtableMaskFlags = 0, disableFlags: MortSubtableMaskFlags = 0) { (self.featureType, self.featureSelector, self.enableFlags, self.disableFlags) = (featureType, featureSelector, enableFlags, disableFlags) } }
@_foreign public struct MortInsertionSubtable { public var header: STHeader; public init(header: STHeader = .init()) { self.header = header } }
@_foreign public struct MortLigatureSubtable { public var header: STHeader, ligatureActionTableOffset: UInt16, componentTableOffset: UInt16, ligatureTableOffset: UInt16; public init(header: STHeader = .init(), ligatureActionTableOffset: UInt16 = 0, componentTableOffset: UInt16 = 0, ligatureTableOffset: UInt16 = 0) { (self.header, self.ligatureActionTableOffset, self.componentTableOffset, self.ligatureTableOffset) = (header, ligatureActionTableOffset, componentTableOffset, ligatureTableOffset) } }
@_foreign public struct MortRearrangementSubtable { public var header: STHeader; public init(header: STHeader = .init()) { self.header = header } }
/// One of these, which share their room
@_foreign public struct MortSpecificSubtable {
    private var room = MortSwashSubtable()
    public init() {}
    public init(contextual: MortContextualSubtable) { self.contextual = contextual }
    public init(insertion: MortInsertionSubtable) { self.insertion = insertion }
    public init(ligature: MortLigatureSubtable) { self.ligature = ligature }
    public init(rearrangement: MortRearrangementSubtable) { self.rearrangement = rearrangement }
    public init(swash: MortSwashSubtable) { self.swash = swash }
    public var contextual: MortContextualSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MortContextualSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MortContextualSubtable.self) } } }
    public var insertion: MortInsertionSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MortInsertionSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MortInsertionSubtable.self) } } }
    public var ligature: MortLigatureSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MortLigatureSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MortLigatureSubtable.self) } } }
    public var rearrangement: MortRearrangementSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MortRearrangementSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MortRearrangementSubtable.self) } } }
    public var swash: MortSwashSubtable { get { room } set { room = newValue } }
}
@_foreign public struct MortSubtable { public var length: UInt16, coverage: UInt16, flags: MortSubtableMaskFlags, u: MortSpecificSubtable; public init(length: UInt16 = 0, coverage: UInt16 = 0, flags: MortSubtableMaskFlags = 0, u: MortSpecificSubtable = .init()) { (self.length, self.coverage, self.flags, self.u) = (length, coverage, flags, u) } }
@_foreign public struct MortSwashSubtable { public var lookup: SFNTLookupTable; public init(lookup: SFNTLookupTable = .init()) { self.lookup = lookup } }
@_foreign public struct MortTable { public var version: Fixed, nChains: UInt32, chains: MortChain; public init(version: Fixed = 0, nChains: UInt32 = 0, chains: MortChain = .init()) { (self.version, self.nChains, self.chains) = (version, nChains, chains) } }
@_foreign public struct MorxChain { public var defaultFlags: MortSubtableMaskFlags, length: UInt32, nFeatures: UInt32, nSubtables: UInt32, featureEntries: MortFeatureEntry; public init(defaultFlags: MortSubtableMaskFlags = 0, length: UInt32 = 0, nFeatures: UInt32 = 0, nSubtables: UInt32 = 0, featureEntries: MortFeatureEntry = .init()) { (self.defaultFlags, self.length, self.nFeatures, self.nSubtables, self.featureEntries) = (defaultFlags, length, nFeatures, nSubtables, featureEntries) } }
@_foreign public struct MorxContextualSubtable { public var header: STXHeader, substitutionTableOffset: UInt32; public init(header: STXHeader = .init(), substitutionTableOffset: UInt32 = 0) { (self.header, self.substitutionTableOffset) = (header, substitutionTableOffset) } }
@_foreign public struct MorxInsertionSubtable { public var header: STXHeader, insertionGlyphTableOffset: UInt32; public init(header: STXHeader = .init(), insertionGlyphTableOffset: UInt32 = 0) { (self.header, self.insertionGlyphTableOffset) = (header, insertionGlyphTableOffset) } }
@_foreign public struct MorxLigatureSubtable { public var header: STXHeader, ligatureActionTableOffset: UInt32, componentTableOffset: UInt32, ligatureTableOffset: UInt32; public init(header: STXHeader = .init(), ligatureActionTableOffset: UInt32 = 0, componentTableOffset: UInt32 = 0, ligatureTableOffset: UInt32 = 0) { (self.header, self.ligatureActionTableOffset, self.componentTableOffset, self.ligatureTableOffset) = (header, ligatureActionTableOffset, componentTableOffset, ligatureTableOffset) } }
@_foreign public struct MorxRearrangementSubtable { public var header: STXHeader; public init(header: STXHeader = .init()) { self.header = header } }
/// One of these, which share their room
@_foreign public struct MorxSpecificSubtable {
    private var room = MorxLigatureSubtable()
    public init() {}
    public init(contextual: MorxContextualSubtable) { self.contextual = contextual }
    public init(insertion: MorxInsertionSubtable) { self.insertion = insertion }
    public init(ligature: MorxLigatureSubtable) { self.ligature = ligature }
    public init(rearrangement: MorxRearrangementSubtable) { self.rearrangement = rearrangement }
    public init(swash: MortSwashSubtable) { self.swash = swash }
    public var contextual: MorxContextualSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MorxContextualSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MorxContextualSubtable.self) } } }
    public var insertion: MorxInsertionSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MorxInsertionSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MorxInsertionSubtable.self) } } }
    public var ligature: MorxLigatureSubtable { get { room } set { room = newValue } }
    public var rearrangement: MorxRearrangementSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MorxRearrangementSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MorxRearrangementSubtable.self) } } }
    public var swash: MortSwashSubtable { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: MortSwashSubtable.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: MortSwashSubtable.self) } } }
}
@_foreign public struct MorxSubtable { public var length: UInt32, coverage: UInt32, flags: MortSubtableMaskFlags, u: MorxSpecificSubtable; public init(length: UInt32 = 0, coverage: UInt32 = 0, flags: MortSubtableMaskFlags = 0, u: MorxSpecificSubtable = .init()) { (self.length, self.coverage, self.flags, self.u) = (length, coverage, flags, u) } }
@_foreign public struct MorxTable { public var version: Fixed, nChains: UInt32, chains: MorxChain; public init(version: Fixed = 0, nChains: UInt32 = 0, chains: MorxChain = .init()) { (self.version, self.nChains, self.chains) = (version, nChains, chains) } }
@_foreign public struct OpbdSideValues { public var leftSideShift: Int16, topSideShift: Int16, rightSideShift: Int16, bottomSideShift: Int16; public init(leftSideShift: Int16 = 0, topSideShift: Int16 = 0, rightSideShift: Int16 = 0, bottomSideShift: Int16 = 0) { (self.leftSideShift, self.topSideShift, self.rightSideShift, self.bottomSideShift) = (leftSideShift, topSideShift, rightSideShift, bottomSideShift) } }
@_foreign public struct OpbdTable { public var version: Fixed, format: OpbdTableFormat, lookupTable: SFNTLookupTable; public init(version: Fixed = 0, format: OpbdTableFormat = 0, lookupTable: SFNTLookupTable = .init()) { (self.version, self.format, self.lookupTable) = (version, format, lookupTable) } }
@_foreign public struct PropLookupSegment { public var lastGlyph: UInt16, firstGlyph: UInt16, value: UInt16; public init(lastGlyph: UInt16 = 0, firstGlyph: UInt16 = 0, value: UInt16 = 0) { (self.lastGlyph, self.firstGlyph, self.value) = (lastGlyph, firstGlyph, value) } }
@_foreign public struct PropLookupSingle { public var glyph: UInt16, props: PropCharProperties; public init(glyph: UInt16 = 0, props: PropCharProperties = 0) { (self.glyph, self.props) = (glyph, props) } }
@_foreign public struct PropTable { public var version: Fixed, format: UInt16, defaultProps: PropCharProperties, lookup: SFNTLookupTable; public init(version: Fixed = 0, format: UInt16 = 0, defaultProps: PropCharProperties = 0, lookup: SFNTLookupTable = .init()) { (self.version, self.format, self.defaultProps, self.lookup) = (version, format, defaultProps, lookup) } }
@_foreign public struct SFNTLookupArrayHeader { public var lookupValues: SFNTLookupValue; public init(lookupValues: SFNTLookupValue = 0) { self.lookupValues = lookupValues } }
@_foreign public struct SFNTLookupBinarySearchHeader { public var unitSize: UInt16, nUnits: UInt16, searchRange: UInt16, entrySelector: UInt16, rangeShift: UInt16; public init(unitSize: UInt16 = 0, nUnits: UInt16 = 0, searchRange: UInt16 = 0, entrySelector: UInt16 = 0, rangeShift: UInt16 = 0) { (self.unitSize, self.nUnits, self.searchRange, self.entrySelector, self.rangeShift) = (unitSize, nUnits, searchRange, entrySelector, rangeShift) } }
/// One of these, which share their room
@_foreign public struct SFNTLookupFormatSpecificHeader {
    private var room = SFNTLookupSegmentHeader()
    public init() {}
    public init(segment: SFNTLookupSegmentHeader) { self.segment = segment }
    public init(single: SFNTLookupSingleHeader) { self.single = single }
    public init(theArray: SFNTLookupArrayHeader) { self.theArray = theArray }
    public init(trimmedArray: SFNTLookupTrimmedArrayHeader) { self.trimmedArray = trimmedArray }
    public init(vector: SFNTLookupVectorHeader) { self.vector = vector }
    public var segment: SFNTLookupSegmentHeader { get { room } set { room = newValue } }
    public var single: SFNTLookupSingleHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: SFNTLookupSingleHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: SFNTLookupSingleHeader.self) } } }
    public var theArray: SFNTLookupArrayHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: SFNTLookupArrayHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: SFNTLookupArrayHeader.self) } } }
    public var trimmedArray: SFNTLookupTrimmedArrayHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: SFNTLookupTrimmedArrayHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: SFNTLookupTrimmedArrayHeader.self) } } }
    public var vector: SFNTLookupVectorHeader { get { withUnsafeBytes(of: room) { $0.loadUnaligned(as: SFNTLookupVectorHeader.self) } } set { withUnsafeMutableBytes(of: &room) { $0.storeBytes(of: newValue, as: SFNTLookupVectorHeader.self) } } }
}
@_foreign public struct SFNTLookupSegment { public var lastGlyph: UInt16, firstGlyph: UInt16, value: UInt16; public init(lastGlyph: UInt16 = 0, firstGlyph: UInt16 = 0, value: UInt16 = 0) { (self.lastGlyph, self.firstGlyph, self.value) = (lastGlyph, firstGlyph, value) } }
@_foreign public struct SFNTLookupSegmentHeader { public var binSearch: SFNTLookupBinarySearchHeader, segments: SFNTLookupSegment; public init(binSearch: SFNTLookupBinarySearchHeader = .init(), segments: SFNTLookupSegment = .init()) { (self.binSearch, self.segments) = (binSearch, segments) } }
@_foreign public struct SFNTLookupSingle { public var glyph: UInt16, value: UInt16; public init(glyph: UInt16 = 0, value: UInt16 = 0) { (self.glyph, self.value) = (glyph, value) } }
@_foreign public struct SFNTLookupSingleHeader { public var binSearch: SFNTLookupBinarySearchHeader, entries: SFNTLookupSingle; public init(binSearch: SFNTLookupBinarySearchHeader = .init(), entries: SFNTLookupSingle = .init()) { (self.binSearch, self.entries) = (binSearch, entries) } }
@_foreign public struct SFNTLookupTable { public var format: SFNTLookupTableFormat, fsHeader: SFNTLookupFormatSpecificHeader; public init(format: SFNTLookupTableFormat = 0, fsHeader: SFNTLookupFormatSpecificHeader = .init()) { (self.format, self.fsHeader) = (format, fsHeader) } }
@_foreign public struct SFNTLookupTrimmedArrayHeader { public var firstGlyph: UInt16, count: UInt16, valueArray: SFNTLookupValue; public init(firstGlyph: UInt16 = 0, count: UInt16 = 0, valueArray: SFNTLookupValue = 0) { (self.firstGlyph, self.count, self.valueArray) = (firstGlyph, count, valueArray) } }
@_foreign public struct STClassTable { public var firstGlyph: UInt16, nGlyphs: UInt16, classes: STClass; public init(firstGlyph: UInt16 = 0, nGlyphs: UInt16 = 0, classes: STClass = 0) { (self.firstGlyph, self.nGlyphs, self.classes) = (firstGlyph, nGlyphs, classes) } }
@_foreign public struct STEntryOne { public var newState: UInt16, flags: UInt16, offset1: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0, offset1: UInt16 = 0) { (self.newState, self.flags, self.offset1) = (newState, flags, offset1) } }
@_foreign public struct STEntryTwo { public var newState: UInt16, flags: UInt16, offset1: UInt16, offset2: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0, offset1: UInt16 = 0, offset2: UInt16 = 0) { (self.newState, self.flags, self.offset1, self.offset2) = (newState, flags, offset1, offset2) } }
@_foreign public struct STEntryZero { public var newState: UInt16, flags: UInt16; public init(newState: UInt16 = 0, flags: UInt16 = 0) { (self.newState, self.flags) = (newState, flags) } }
@_foreign public struct STHeader { public var filler: UInt8, nClasses: STClass, classTableOffset: UInt16, stateArrayOffset: UInt16, entryTableOffset: UInt16; public init(filler: UInt8 = 0, nClasses: STClass = 0, classTableOffset: UInt16 = 0, stateArrayOffset: UInt16 = 0, entryTableOffset: UInt16 = 0) { (self.filler, self.nClasses, self.classTableOffset, self.stateArrayOffset, self.entryTableOffset) = (filler, nClasses, classTableOffset, stateArrayOffset, entryTableOffset) } }
@_foreign public struct STXEntryOne { public var newState: STXStateIndex, flags: UInt16, index1: UInt16; public init(newState: STXStateIndex = 0, flags: UInt16 = 0, index1: UInt16 = 0) { (self.newState, self.flags, self.index1) = (newState, flags, index1) } }
@_foreign public struct STXEntryTwo { public var newState: STXStateIndex, flags: UInt16, index1: UInt16, index2: UInt16; public init(newState: STXStateIndex = 0, flags: UInt16 = 0, index1: UInt16 = 0, index2: UInt16 = 0) { (self.newState, self.flags, self.index1, self.index2) = (newState, flags, index1, index2) } }
@_foreign public struct STXEntryZero { public var newState: STXStateIndex, flags: UInt16; public init(newState: STXStateIndex = 0, flags: UInt16 = 0) { (self.newState, self.flags) = (newState, flags) } }
@_foreign public struct STXHeader { public var nClasses: UInt32, classTableOffset: UInt32, stateArrayOffset: UInt32, entryTableOffset: UInt32; public init(nClasses: UInt32 = 0, classTableOffset: UInt32 = 0, stateArrayOffset: UInt32 = 0, entryTableOffset: UInt32 = 0) { (self.nClasses, self.classTableOffset, self.stateArrayOffset, self.entryTableOffset) = (nClasses, classTableOffset, stateArrayOffset, entryTableOffset) } }
@_foreign public struct TrakTable { public var version: Fixed, format: UInt16, horizOffset: UInt16, vertOffset: UInt16; public init(version: Fixed = 0, format: UInt16 = 0, horizOffset: UInt16 = 0, vertOffset: UInt16 = 0) { (self.version, self.format, self.horizOffset, self.vertOffset) = (version, format, horizOffset, vertOffset) } }
@_foreign public struct TrakTableData { public var nTracks: UInt16, nSizes: UInt16, sizeTableOffset: UInt32, trakTable: TrakTableEntry; public init(nTracks: UInt16 = 0, nSizes: UInt16 = 0, sizeTableOffset: UInt32 = 0, trakTable: TrakTableEntry = .init()) { (self.nTracks, self.nSizes, self.sizeTableOffset, self.trakTable) = (nTracks, nSizes, sizeTableOffset, trakTable) } }
@_foreign public struct TrakTableEntry { public var track: Fixed, nameTableIndex: UInt16, sizesOffset: UInt16; public init(track: Fixed = 0, nameTableIndex: UInt16 = 0, sizesOffset: UInt16 = 0) { (self.track, self.nameTableIndex, self.sizesOffset) = (track, nameTableIndex, sizesOffset) } }
@_foreign public struct sfntCMapEncoding { public var platformID: UInt16, scriptID: UInt16, offset: UInt32; public init(platformID: UInt16 = 0, scriptID: UInt16 = 0, offset: UInt32 = 0) { (self.platformID, self.scriptID, self.offset) = (platformID, scriptID, offset) } }
@_foreign public struct sfntCMapExtendedSubHeader { public var format: UInt16, reserved: UInt16, length: UInt32, language: UInt32; public init(format: UInt16 = 0, reserved: UInt16 = 0, length: UInt32 = 0, language: UInt32 = 0) { (self.format, self.reserved, self.length, self.language) = (format, reserved, length, language) } }
@_foreign public struct sfntCMapHeader { public var version: UInt16, numTables: UInt16, encoding: sfntCMapEncoding; public init(version: UInt16 = 0, numTables: UInt16 = 0, encoding: sfntCMapEncoding = .init()) { (self.version, self.numTables, self.encoding) = (version, numTables, encoding) } }
@_foreign public struct sfntCMapSubHeader { public var format: UInt16, length: UInt16, languageID: UInt16; public init(format: UInt16 = 0, length: UInt16 = 0, languageID: UInt16 = 0) { (self.format, self.length, self.languageID) = (format, length, languageID) } }
@_foreign public struct sfntDescriptorHeader { public var version: Fixed, descriptorCount: Int32, descriptor: sfntFontDescriptor; public init(version: Fixed = 0, descriptorCount: Int32 = 0, descriptor: sfntFontDescriptor = .init()) { (self.version, self.descriptorCount, self.descriptor) = (version, descriptorCount, descriptor) } }
@_foreign public struct sfntDirectory { public var format: FourCharCode, numOffsets: UInt16, searchRange: UInt16, entrySelector: UInt16, rangeShift: UInt16, table: sfntDirectoryEntry; public init(format: FourCharCode = 0, numOffsets: UInt16 = 0, searchRange: UInt16 = 0, entrySelector: UInt16 = 0, rangeShift: UInt16 = 0, table: sfntDirectoryEntry = .init()) { (self.format, self.numOffsets, self.searchRange, self.entrySelector, self.rangeShift, self.table) = (format, numOffsets, searchRange, entrySelector, rangeShift, table) } }
@_foreign public struct sfntDirectoryEntry { public var tableTag: FourCharCode, checkSum: UInt32, offset: UInt32, length: UInt32; public init(tableTag: FourCharCode = 0, checkSum: UInt32 = 0, offset: UInt32 = 0, length: UInt32 = 0) { (self.tableTag, self.checkSum, self.offset, self.length) = (tableTag, checkSum, offset, length) } }
@_foreign public struct sfntFeatureHeader { public var version: Int32, featureNameCount: UInt16, featureSetCount: UInt16, reserved: Int32, names: sfntFeatureName, settings: sfntFontFeatureSetting, runs: sfntFontRunFeature; public init(version: Int32 = 0, featureNameCount: UInt16 = 0, featureSetCount: UInt16 = 0, reserved: Int32 = 0, names: sfntFeatureName = .init(), settings: sfntFontFeatureSetting = .init(), runs: sfntFontRunFeature = .init()) { (self.version, self.featureNameCount, self.featureSetCount, self.reserved, self.names, self.settings, self.runs) = (version, featureNameCount, featureSetCount, reserved, names, settings, runs) } }
@_foreign public struct sfntFeatureName { public var featureType: UInt16, settingCount: UInt16, offsetToSettings: Int32, featureFlags: UInt16, nameID: Int16; public init(featureType: UInt16 = 0, settingCount: UInt16 = 0, offsetToSettings: Int32 = 0, featureFlags: UInt16 = 0, nameID: Int16 = 0) { (self.featureType, self.settingCount, self.offsetToSettings, self.featureFlags, self.nameID) = (featureType, settingCount, offsetToSettings, featureFlags, nameID) } }
@_foreign public struct sfntFontDescriptor { public var name: FourCharCode, value: Fixed; public init(name: FourCharCode = 0, value: Fixed = 0) { (self.name, self.value) = (name, value) } }
@_foreign public struct sfntFontFeatureSetting { public var setting: UInt16, nameID: Int16; public init(setting: UInt16 = 0, nameID: Int16 = 0) { (self.setting, self.nameID) = (setting, nameID) } }
@_foreign public struct sfntFontRunFeature { public var featureType: UInt16, setting: UInt16; public init(featureType: UInt16 = 0, setting: UInt16 = 0) { (self.featureType, self.setting) = (featureType, setting) } }
@_foreign public struct sfntInstance { public var nameID: Int16, flags: Int16, coord: Fixed; public init(nameID: Int16 = 0, flags: Int16 = 0, coord: Fixed = 0) { (self.nameID, self.flags, self.coord) = (nameID, flags, coord) } }
@_foreign public struct sfntNameHeader { public var format: UInt16, count: UInt16, stringOffset: UInt16, rec: sfntNameRecord; public init(format: UInt16 = 0, count: UInt16 = 0, stringOffset: UInt16 = 0, rec: sfntNameRecord = .init()) { (self.format, self.count, self.stringOffset, self.rec) = (format, count, stringOffset, rec) } }
@_foreign public struct sfntNameRecord { public var platformID: UInt16, scriptID: UInt16, languageID: UInt16, nameID: UInt16, length: UInt16, offset: UInt16; public init(platformID: UInt16 = 0, scriptID: UInt16 = 0, languageID: UInt16 = 0, nameID: UInt16 = 0, length: UInt16 = 0, offset: UInt16 = 0) { (self.platformID, self.scriptID, self.languageID, self.nameID, self.length, self.offset) = (platformID, scriptID, languageID, nameID, length, offset) } }
@_foreign public struct sfntVariationAxis { public var axisTag: FourCharCode, minValue: Fixed, defaultValue: Fixed, maxValue: Fixed, flags: Int16, nameID: Int16; public init(axisTag: FourCharCode = 0, minValue: Fixed = 0, defaultValue: Fixed = 0, maxValue: Fixed = 0, flags: Int16 = 0, nameID: Int16 = 0) { (self.axisTag, self.minValue, self.defaultValue, self.maxValue, self.flags, self.nameID) = (axisTag, minValue, defaultValue, maxValue, flags, nameID) } }
@_foreign public struct sfntVariationHeader { public var version: Fixed, offsetToData: UInt16, countSizePairs: UInt16, axisCount: UInt16, axisSize: UInt16, instanceCount: UInt16, instanceSize: UInt16, axis: sfntVariationAxis, instance: sfntInstance; public init(version: Fixed = 0, offsetToData: UInt16 = 0, countSizePairs: UInt16 = 0, axisCount: UInt16 = 0, axisSize: UInt16 = 0, instanceCount: UInt16 = 0, instanceSize: UInt16 = 0, axis: sfntVariationAxis = .init(), instance: sfntInstance = .init()) { (self.version, self.offsetToData, self.countSizePairs, self.axisCount, self.axisSize, self.instanceCount, self.instanceSize, self.axis, self.instance) = (version, offsetToData, countSizePairs, axisCount, axisSize, instanceCount, instanceSize, axis, instance) } }
