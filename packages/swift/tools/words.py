"""Writes src/lang/words.kova. A name that the compiler is to know goes into PLAIN, never into that file."""
import os

PLAIN = """
associatedtype class deinit enum extension fileprivate func import init inout internal let operator private precedencegroup protocol public
rethrows static struct subscript typealias var break case catch continue default defer do else fallthrough for guard if in repeat return throw
switch where while Any as await false is nil self Self super throws true try
_ open actor any some async macro nonisolated isolated lazy weak unowned final override mutating nonmutating consuming borrowing __consuming __owned
__shared convenience required indirect dynamic optional prefix postfix infix left right none precedence associativity higherThan lowerThan
assignment get set willSet didSet _modify _read unsafeAddress unsafeMutableAddress yield unsafe safe package each then Type Protocol escaping
autoclosure convention Sendable MainActor available unavailable sending consume copy discard reasync distributed preconcurrency testable _exported type
elseif endif selector keyPath file fileID filePath line column function dsohandle sourceLocation error warning isolation
os arch canImport targetEnvironment swift compiler hasFeature hasAttribute _runtime _endian _pointerBitWidth _compiler_version
iOS Linux macOS simulator x86_64 DEBUG setter getter obj_c objc Observable ObservationIgnored ObservationTracked resultBuilder propertyWrapper
dynamicMemberLookup dynamicCallable main globalActor frozen inlinable discardableResult wrappedValue projectedValue buildBlock buildExpression
newValue oldValue unknown of count result rawValue allCases callAsFunction dynamicallyCall withArguments withKeywordArguments shared borrow mutate objectFormat _disfavoredOverload _spi Swift Sendable BitwiseCopyable Copyable Escapable SendableMetatype AnyObject AnyActor Void Error Never Optional Array Dictionary Set Int Double String Bool Character Float CGFloat AnyHashable Substring UInt8 UInt Int32 CChar Int8 StaticBigInt UnsafePointer UnsafeMutablePointer UnsafeRawPointer UnsafeMutableRawPointer AutoreleasingUnsafeMutablePointer AnyKeyPath PartialKeyPath KeyPath WritableKeyPath ReferenceWritableKeyPath ExpressibleByIntegerLiteral ExpressibleByFloatLiteral ExpressibleByStringLiteral ExpressibleByUnicodeScalarLiteral ExpressibleByExtendedGraphemeClusterLiteral ExpressibleByBooleanLiteral ExpressibleByNilLiteral ExpressibleByArrayLiteral ExpressibleByDictionaryLiteral ExpressibleByStringInterpolation ArrayLiteralElement Key Value Element Sequence IteratorProtocol Iterator AsyncSequence AsyncIteratorProtocol AsyncIterator Failure Equatable Hashable Comparable Codable Encodable Decodable CodingKey CodingKeys RawRepresentable RawValue CaseIterable AllCases Identifiable ID Actor hash into combine hashValue encode decoder encoder makeIterator makeAsyncIterator next id a b lhs rhs hasher bitPattern some none integerLiteral floatLiteral stringLiteral booleanLiteral nilLiteral arrayLiteral dictionaryLiteral stringInterpolation unicodeScalarLiteral extendedGraphemeClusterLiteral dynamicMember expect require Test Suite Issue buildOptional buildEither buildArray buildLimitedAvailability buildFinalResult buildPartialBlock first accumulated second component description debugDescription localizedDescription _observationRegistrar _$observationRegistrar access withMutation Observation Foundation transparent inline _transparent _native _layout _inheritActorContext _implicitSelfCapture UIApplicationDelegateAdaptor Main body print type stringValue intValue _tag _c
AssignmentPrecedence TernaryPrecedence CastingPrecedence DefaultPrecedence ComparisonPrecedence Regex ArraySlice Result Task Hasher UUID Date Data URL StringInterpolation DefaultStringInterpolation appendLiteral appendInterpolation from to container forKey keyedBy value key values keys index indices storage registrar success failure buildIf wrapping initialValue
Range ClosedRange PartialRangeFrom PartialRangeThrough PartialRangeUpTo
IntegerLiteralType FloatLiteralType BooleanLiteralType StringLiteralType ExtendedGraphemeClusterLiteralType UnicodeScalarLiteralType StringInterpolationProtocol _Buffer _read _write _put _parts _PathPart _castArray _castSet _castDictionary _mapArray _wideTruncated _wideConverted _wideClamped _wideReal _toObject _boxObject _fromObject _heldIn __SwiftValue _ObjectiveCBridgeable _ObjectiveCType NSError Foundation _convertErrorToNSError _convertNSErrorToError _originOfNSError _cText UInt32 UInt16 Int64 UInt64 Int128 UInt128 _text base _unshare _base main _readAny _readPart append Selector _dynamicSet _observed _changing _changes _moves _enclosingInstance _later _mayTurn _enterActor _backTo _Placed _classObject NSObjectProtocol _onceBegin _onceEnd _foreign _BridgedStoredNSError _nsError Float16 _alwaysThere RangeExpression _openExistential Int16 _dynamicWill _dynamicDid _keyed _unkeyed implementation _objcImplementation _dynamicReplacement _noescape
nonsending concurrent _serveMain _enterMain _leaveMain asyncAfter DispatchQueue _AsyncLet end Test Suite XCTestCase XCTest Testing UIApplicationMain arguments _sourceText expect require _macro_expect _macro_require _regexLiteral testable Builtin _vector InlineArray _Slots Iterable makeBorrowingIterator BorrowingIteratorProtocol nextSpan _sourceNotes _sourceLocation SourceLocation _expectedTold _expectedPart _expectedType _expectedGap
objcMembers nonobjc IBOutlet IBInspectable NSManaged Entry projected wrapped
assert assertionFailure precondition
Predicate Expression Model PersistentModel Transient Attribute Relationship ModelActor Unique Index _$object
Animatable AnimatableIgnored
Generable Guide
SwiftUI EnvironmentValues ContainerValues Transaction FocusedValues defaultValue
IBAction IBSegueAction IBDesignable
StrictConcurrency DisableOutwardActorInference IsolatedDefaultValues GlobalConcurrency InferSendableFromCaptures RegionBasedIsolation DynamicActorIsolation GlobalActorIsolatedTypesUsability InferIsolatedConformances NonisolatedNonsendingByDefault ImmutableWeakCaptures ExistentialAny MemberImportVisibility StrictMemorySafety
unchecked GlobalActor AnyIsolated _unsafeInheritExecutor _allowFeatureSuppression sharedUnownedExecutor unownedExecutor _always _nullObject NSNull _nonoverride _forwardedTo _respondsTo forwardingTarget responds _silgen_name _across OpaquePointer
""".split()
MARKS = [('ASSIGN', '='), ('ARROW', '->'), ('LESS', '<'), ('GREATER', '>'), ('AMP', '&'), ('QUESTION', '?'), ('BANG', '!'), ('DOT', '.'), ('STAR', '*'), ('MINUS', '-'),
         ('PLUS', '+'), ('TILDE', '~'), ('ELLIPSIS', '...'), ('HALF_OPEN', '..<'), ('AND', '&&'), ('OR', '||'), ('COALESCE', '??'), ('EQUAL', '=='), ('MATCH', '~='), ('SLASH', '/'),
         ('SHIFT_LEFT', '<<'), ('SHIFT_RIGHT', '>>'), ('MASK_LEFT', '&<<'), ('MASK_RIGHT', '&>>')]


def screaming(w):
    if w == '_':
        return 'WILD'
    lead = 'X' * (len(w) - len(w.lstrip('_')))
    out = ''
    for i, c in enumerate(w.strip('_')):
        if c.isupper() and i and not w.strip('_')[i - 1].isupper():
            out += '_'
        out += c
    up = out.upper().replace('$', 'S_')
    if w[:1].isupper():
        up = 'BIG_' + up
    return (lead + '_' if lead else '') + up


words, names = [], []
for w in dict.fromkeys(PLAIN):
    words.append(w)
    names.append(screaming(w))
for n, m in MARKS:
    words.append(m)
    names.append('OP_' + n)
assert len(set(names)) == len(names), [n for n in names if names.count(n) > 1]
out = ['// Written by tools/words.py: what the compiler knows by number.', '']
for i, (w, n) in enumerate(zip(words, names)):
    out += [f'// `{w}`', f'pub const W_{n}: u32 = {i + 1}', '']
out += [f'pub const WORD_COUNT: usize = {len(words)}', '', '// Up to this one a word is reserved: it is a name only between backticks.', f'pub const LAST_RESERVED: u32 = {words.index("_") + 1}', '',
        'const WORDS: [WORD_COUNT]String = [']
for w in words:
    out.append(f'    "{w}",')
out += [']', '']
open(os.path.join(os.path.dirname(__file__), '..', 'src/lang/words.kova'), 'w').write('\n'.join(out))
