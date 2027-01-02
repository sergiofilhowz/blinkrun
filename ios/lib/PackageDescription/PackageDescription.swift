// What a Package.swift says, as Swift's own PackageDescription has it. The manifest is a program: Blinkrun runs it, and `_tellPackage`
// prints what it made, as JSON, for packages/ios/src/project/manifest.kova.

import Native

/// What the manifest said last.
nonisolated(unsafe) private var said: Package?

// MARK: JSON

enum Said {
    case text(String), yes(Bool), list([Said]), all([(String, Said)]), none
    func write(_ out: inout String) {
        switch self {
        case .none: out += "null"
        case .yes(let b): out += b ? "true" : "false"
        case .text(let s):
            out += "\""
            for u in s.unicodeScalars {
                switch u {
                case "\"": out += "\\\""
                case "\\": out += "\\\\"
                case "\n": out += "\\n"
                case "\t": out += "\\t"
                case "\r": out += "\\r"
                default: if u.value < 32 { let h = String(u.value, radix: 16); out += "\\u" + String(repeating: "0", count: 4 - h.count) + h } else { out.unicodeScalars.append(u) }
                }
            }
            out += "\""
        case .list(let l):
            out += "["
            for (i, one) in l.enumerated() { if i > 0 { out += "," }; one.write(&out) }
            out += "]"
        case .all(let members):
            out += "{"
            var first = true
            for (name, one) in members {
                if case .none = one { continue }
                if !first { out += "," }
                first = false
                Said.text(name).write(&out)
                out += ":"
                one.write(&out)
            }
            out += "}"
        }
    }
    static func texts(_ l: [String]?) -> Said { l.map { .list($0.map { .text($0) }) } ?? .none }
    static func maybe(_ s: String?) -> Said { s.map { .text($0) } ?? .none }
}

public func _tellPackage() {
    guard let said else { return }
    var out = ""
    said.told.write(&out)
    print(out)
}

// MARK: The package

public final class Package {
    public var name: String, defaultLocalization: LanguageTag?, platforms: [SupportedPlatform]?, pkgConfig: String?, providers: [SystemPackageProvider]?
    public var products: [Product], traits: Set<Trait>, dependencies: [Dependency], targets: [Target]
    public var swiftLanguageModes: [SwiftLanguageMode]?
    public var swiftLanguageVersions: [SwiftLanguageMode]? { get { swiftLanguageModes } set { swiftLanguageModes = newValue } }
    public var cLanguageStandard: CLanguageStandard?, cxxLanguageStandard: CXXLanguageStandard?

    public init(name: String, defaultLocalization: LanguageTag? = nil, platforms: [SupportedPlatform]? = nil, pkgConfig: String? = nil, providers: [SystemPackageProvider]? = nil, products: [Product] = [], traits: Set<Trait> = [], dependencies: [Dependency] = [], targets: [Target] = [], swiftLanguageModes: [SwiftLanguageMode]? = nil, cLanguageStandard: CLanguageStandard? = nil, cxxLanguageStandard: CXXLanguageStandard? = nil) {
        (self.name, self.defaultLocalization, self.platforms, self.pkgConfig, self.providers) = (name, defaultLocalization, platforms, pkgConfig, providers)
        (self.products, self.traits, self.dependencies, self.targets) = (products, traits, dependencies, targets)
        (self.swiftLanguageModes, self.cLanguageStandard, self.cxxLanguageStandard) = (swiftLanguageModes, cLanguageStandard, cxxLanguageStandard)
        said = self
    }
    public convenience init(name: String, defaultLocalization: LanguageTag? = nil, platforms: [SupportedPlatform]? = nil, pkgConfig: String? = nil, providers: [SystemPackageProvider]? = nil, products: [Product] = [], dependencies: [Dependency] = [], targets: [Target] = [], swiftLanguageVersions: [SwiftLanguageMode]?, cLanguageStandard: CLanguageStandard? = nil, cxxLanguageStandard: CXXLanguageStandard? = nil) {
        self.init(name: name, defaultLocalization: defaultLocalization, platforms: platforms, pkgConfig: pkgConfig, providers: providers, products: products, traits: [], dependencies: dependencies, targets: targets, swiftLanguageModes: swiftLanguageVersions, cLanguageStandard: cLanguageStandard, cxxLanguageStandard: cxxLanguageStandard)
    }
    var told: Said {
        .all([
            ("name", .text(name)),
            ("defaultLocalization", .maybe(defaultLocalization?.tag)),
            ("products", .list(products.map { $0.told })),
            ("traits", .list(traits.sorted { $0.name < $1.name }.map { .all([("name", .text($0.name)), ("on", .texts($0.enabledTraits.sorted()))]) })),
            ("dependencies", .list(dependencies.map { $0.told })),
            ("targets", .list(targets.map { $0.told })),
            ("languages", .texts(swiftLanguageModes?.map { $0.text })),
            ("oldest", .maybe(platforms?.last { $0.platform == .iOS }?.version)),
            ("c", .maybe(cLanguageStandard?.rawValue)),
            ("cxx", .maybe(cxxLanguageStandard?.rawValue)),
        ])
    }

    public final class Dependency {
        public enum Kind { case fileSystem(name: String?, path: String), sourceControl(name: String?, location: String, requirement: SourceControlRequirement), registry(id: String, requirement: RegistryRequirement) }
        public enum SourceControlRequirement { case exact(Version), range(Range<Version>), revision(String), branch(String) }
        public enum RegistryRequirement { case exact(Version), range(Range<Version>) }
        /// What older manifests call the requirement.
        public enum Requirement {
            case exactItem(Version), rangeItem(Range<Version>), revisionItem(String), branchItem(String)
            public static func exact(_ v: Version) -> Requirement { .exactItem(v) }
            public static func revision(_ r: String) -> Requirement { .revisionItem(r) }
            public static func branch(_ b: String) -> Requirement { .branchItem(b) }
            public static func upToNextMajor(from v: Version) -> Requirement { .rangeItem(v..<Version(v.major + 1, 0, 0)) }
            public static func upToNextMinor(from v: Version) -> Requirement { .rangeItem(v..<Version(v.major, v.minor + 1, 0)) }
        }
        public struct Trait: Hashable, ExpressibleByStringLiteral {
            public let name: String, condition: Condition?
            public init(name: String, condition: Condition? = nil) { (self.name, self.condition) = (name, condition) }
            public init(stringLiteral s: String) { self.init(name: s) }
            public static func trait(name: String, condition: Condition? = nil) -> Trait { Trait(name: name, condition: condition) }
            public static let defaults = Trait(name: "default")
            public struct Condition: Hashable { let traits: Set<String>; public static func when(traits: Set<String>) -> Condition? { Condition(traits: traits) } }
        }
        public let kind: Kind, traits: Set<Trait>
        init(_ kind: Kind, _ traits: Set<Trait> = [.defaults]) { (self.kind, self.traits) = (kind, traits) }

        var told: Said {
            switch kind {
            case .fileSystem(let name, let path): return .all([("name", .maybe(name)), ("path", .text(path)), asked])
            case .registry(let id, _): return .all([("registry", .text(id))])
            case .sourceControl(let name, let location, let requirement):
                var how: [(String, Said)] = [("name", .maybe(name)), ("url", .text(location))]
                switch requirement {
                case .exact(let v): how += [("from", .text(v.description)), ("exact", .yes(true))]
                case .range(let r): how += [("from", .text(r.lowerBound.description)), ("to", .text(r.upperBound.description))]
                case .revision(let r): how.append(("revision", .text(r)))
                case .branch(let b): how.append(("branch", .text(b)))
                }
                return .all(how + [asked])
            }
        }
        // What is asked for of the package, each with the traits of ours that it takes
        private var asked: (String, Said) {
            ("traits", .list(traits.sorted { $0.name < $1.name }.map { .all([("name", .text($0.name)), ("when", .texts($0.condition?.traits.sorted()))]) }))
        }

        private static func control(_ url: String, _ r: SourceControlRequirement, _ traits: Set<Trait> = [.defaults], name: String? = nil) -> Dependency { Dependency(.sourceControl(name: name, location: url, requirement: r), traits) }
        public static func package(path: String) -> Dependency { Dependency(.fileSystem(name: nil, path: path)) }
        public static func package(name: String, path: String) -> Dependency { Dependency(.fileSystem(name: name, path: path)) }
        public static func package(path: String, traits: Set<Trait>) -> Dependency { Dependency(.fileSystem(name: nil, path: path), traits) }
        public static func package(name: String, path: String, traits: Set<Trait>) -> Dependency { Dependency(.fileSystem(name: name, path: path), traits) }
        public static func package(url: String, from v: Version) -> Dependency { control(url, .range(v..<Version(v.major + 1, 0, 0))) }
        public static func package(url: String, from v: Version, traits: Set<Trait>) -> Dependency { control(url, .range(v..<Version(v.major + 1, 0, 0)), traits) }
        public static func package(name: String, url: String, from v: Version) -> Dependency { control(url, .range(v..<Version(v.major + 1, 0, 0)), name: name) }
        public static func package(url: String, _ r: Range<Version>) -> Dependency { control(url, .range(r)) }
        public static func package(url: String, _ r: Range<Version>, traits: Set<Trait>) -> Dependency { control(url, .range(r), traits) }
        public static func package(name: String, url: String, _ r: Range<Version>) -> Dependency { control(url, .range(r), name: name) }
        public static func package(url: String, _ r: ClosedRange<Version>) -> Dependency { control(url, .range(after(r))) }
        public static func package(url: String, _ r: ClosedRange<Version>, traits: Set<Trait>) -> Dependency { control(url, .range(after(r)), traits) }
        public static func package(name: String, url: String, _ r: ClosedRange<Version>) -> Dependency { control(url, .range(after(r)), name: name) }
        private static func after(_ r: ClosedRange<Version>) -> Range<Version> { r.lowerBound..<Version(r.upperBound.major, r.upperBound.minor, r.upperBound.patch + 1) }
        public static func package(url: String, exact v: Version) -> Dependency { control(url, .exact(v)) }
        public static func package(url: String, exact v: Version, traits: Set<Trait>) -> Dependency { control(url, .exact(v), traits) }
        public static func package(url: String, branch: String) -> Dependency { control(url, .branch(branch)) }
        public static func package(url: String, branch: String, traits: Set<Trait>) -> Dependency { control(url, .branch(branch), traits) }
        public static func package(name: String, url: String, branch: String) -> Dependency { control(url, .branch(branch), name: name) }
        public static func package(url: String, revision: String) -> Dependency { control(url, .revision(revision)) }
        public static func package(url: String, revision: String, traits: Set<Trait>) -> Dependency { control(url, .revision(revision), traits) }
        public static func package(name: String, url: String, revision: String) -> Dependency { control(url, .revision(revision), name: name) }
        public static func package(url: String, _ r: Requirement) -> Dependency { control(url, new(r)) }
        public static func package(name: String?, url: String, _ r: Requirement) -> Dependency { control(url, new(r), name: name) }
        private static func new(_ r: Requirement) -> SourceControlRequirement {
            switch r {
            case .exactItem(let v): return .exact(v)
            case .rangeItem(let v): return .range(v)
            case .revisionItem(let t): return .revision(t)
            case .branchItem(let t): return .branch(t)
            }
        }
        public static func package(id: String, from v: Version) -> Dependency { Dependency(.registry(id: id, requirement: .range(v..<Version(v.major + 1, 0, 0)))) }
        public static func package(id: String, exact v: Version) -> Dependency { Dependency(.registry(id: id, requirement: .exact(v))) }
        public static func package(id: String, _ r: Range<Version>) -> Dependency { Dependency(.registry(id: id, requirement: .range(r))) }
    }
}

public struct Version: Hashable, Comparable, Sendable, ExpressibleByStringLiteral, LosslessStringConvertible {
    public let major: Int, minor: Int, patch: Int, prereleaseIdentifiers: [String], buildMetadataIdentifiers: [String]
    public init(_ major: Int, _ minor: Int, _ patch: Int, prereleaseIdentifiers: [String] = [], buildMetadataIdentifiers: [String] = []) {
        (self.major, self.minor, self.patch, self.prereleaseIdentifiers, self.buildMetadataIdentifiers) = (major, minor, patch, prereleaseIdentifiers, buildMetadataIdentifiers)
    }
    public init?(_ text: String) {
        let build = text.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false), whole = build[0].split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let parts = whole[0].split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard parts.count == 3, let a = parts[0], let b = parts[1], let c = parts[2] else { return nil }
        self.init(a, b, c, prereleaseIdentifiers: whole.count > 1 ? whole[1].split(separator: ".").map { String($0) } : [], buildMetadataIdentifiers: build.count > 1 ? build[1].split(separator: ".").map { String($0) } : [])
    }
    public init(stringLiteral s: String) { self = Version(s) ?? Version(0, 0, 0) }
    public var description: String { "\(major).\(minor).\(patch)" + (prereleaseIdentifiers.isEmpty ? "" : "-" + prereleaseIdentifiers.joined(separator: ".")) + (buildMetadataIdentifiers.isEmpty ? "" : "+" + buildMetadataIdentifiers.joined(separator: ".")) }
    public static func < (a: Version, b: Version) -> Bool {
        if a.major != b.major { return a.major < b.major }
        if a.minor != b.minor { return a.minor < b.minor }
        if a.patch != b.patch { return a.patch < b.patch }
        if a.prereleaseIdentifiers.isEmpty || b.prereleaseIdentifiers.isEmpty { return !a.prereleaseIdentifiers.isEmpty && b.prereleaseIdentifiers.isEmpty }
        for (x, y) in zip(a.prereleaseIdentifiers, b.prereleaseIdentifiers) where x != y {
            if let m = Int(x), let n = Int(y) { return m < n }
            return Int(x) != nil || (Int(y) == nil && x < y)
        }
        return a.prereleaseIdentifiers.count < b.prereleaseIdentifiers.count
    }
}

public struct LanguageTag: Hashable, RawRepresentable, ExpressibleByStringLiteral, CustomStringConvertible {
    let tag: String
    public var rawValue: String { tag }
    public init(rawValue: String) { tag = rawValue }
    public init(_ s: String) { tag = s }
    public init(stringLiteral s: String) { tag = s }
    public var description: String { tag }
}

public enum SwiftLanguageMode: Hashable {
    case v3, v4, v4_2, v5, v6, version(String)
    var text: String {
        switch self {
        case .v3: return "3"
        case .v4: return "4"
        case .v4_2: return "4.2"
        case .v5: return "5"
        case .v6: return "6"
        case .version(let s): return s
        }
    }
}
public typealias SwiftVersion = SwiftLanguageMode
public enum CLanguageStandard: String { case c89, c90, c99, c11, c17, c18, c2x, gnu89, gnu90, gnu99, gnu11, gnu17, gnu18, gnu2x, iso9899_1990 = "iso9899:1990", iso9899_199409 = "iso9899:199409", iso9899_1999 = "iso9899:1999", iso9899_2011 = "iso9899:2011", iso9899_2017 = "iso9899:2017", iso9899_2018 = "iso9899:2018" }
public enum CXXLanguageStandard: String { case cxx98 = "c++98", cxx03 = "c++03", cxx11 = "c++11", cxx14 = "c++14", cxx17 = "c++17", cxx1z = "c++1z", cxx20 = "c++20", cxx2b = "c++2b", gnucxx98 = "gnu++98", gnucxx03 = "gnu++03", gnucxx11 = "gnu++11", gnucxx14 = "gnu++14", gnucxx17 = "gnu++17", gnucxx1z = "gnu++1z", gnucxx20 = "gnu++20", gnucxx2b = "gnu++2b" }

public struct Trait: Hashable, ExpressibleByStringLiteral {
    public var name: String, description: String?, enabledTraits: Set<String>
    public init(name: String, description: String? = nil, enabledTraits: Set<String> = []) { (self.name, self.description, self.enabledTraits) = (name, description, enabledTraits) }
    public init(stringLiteral s: String) { self.init(name: s) }
    public static func trait(name: String, description: String? = nil, enabledTraits: Set<String> = []) -> Trait { Trait(name: name, description: description, enabledTraits: enabledTraits) }
    public static func `default`(enabledTraits: Set<String>) -> Trait { Trait(name: "default", enabledTraits: enabledTraits) }
}

public struct Platform: Hashable, Sendable {
    let name: String
    public static func custom(_ name: String) -> Platform { Platform(name: name) }
    public static let macOS = Platform(name: "macos"), macCatalyst = Platform(name: "maccatalyst"), iOS = Platform(name: "ios"), tvOS = Platform(name: "tvos"), watchOS = Platform(name: "watchos"), visionOS = Platform(name: "visionos"), driverKit = Platform(name: "driverkit")
    public static let linux = Platform(name: "linux"), windows = Platform(name: "windows"), android = Platform(name: "android"), wasi = Platform(name: "wasi"), openbsd = Platform(name: "openbsd"), freebsd = Platform(name: "freebsd")
}
/// Which systems a package is for, and since when. Only that of an iPhone matters, to `ios check`.
public struct SupportedPlatform: Equatable {
    let platform: Platform, version: String
    public struct Since: Hashable { let text: String }
    public typealias MacOSVersion = Since
    public typealias MacCatalystVersion = Since
    public typealias IOSVersion = Since
    public typealias TVOSVersion = Since
    public typealias WatchOSVersion = Since
    public typealias VisionOSVersion = Since
    public typealias DriverKitVersion = Since
    public static func custom(_ name: String, versionString v: String) -> SupportedPlatform { SupportedPlatform(platform: .custom(name), version: v) }
    public static func macOS(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .macOS, version: v.text) }
    public static func macOS(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .macOS, version: v) }
    public static func macCatalyst(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .macCatalyst, version: v.text) }
    public static func macCatalyst(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .macCatalyst, version: v) }
    public static func iOS(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .iOS, version: v.text) }
    public static func iOS(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .iOS, version: v) }
    public static func tvOS(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .tvOS, version: v.text) }
    public static func tvOS(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .tvOS, version: v) }
    public static func watchOS(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .watchOS, version: v.text) }
    public static func watchOS(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .watchOS, version: v) }
    public static func visionOS(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .visionOS, version: v.text) }
    public static func visionOS(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .visionOS, version: v) }
    public static func driverKit(_ v: Since) -> SupportedPlatform { SupportedPlatform(platform: .driverKit, version: v.text) }
    public static func driverKit(_ v: String) -> SupportedPlatform { SupportedPlatform(platform: .driverKit, version: v) }
}
extension SupportedPlatform.Since {
    public static let v1 = Self(text: "1.0"), v2 = Self(text: "2.0"), v3 = Self(text: "3.0"), v4 = Self(text: "4.0"), v5 = Self(text: "5.0"), v6 = Self(text: "6.0"), v7 = Self(text: "7.0"), v8 = Self(text: "8.0"), v9 = Self(text: "9.0"), v10 = Self(text: "10.0")
    public static let v11 = Self(text: "11.0"), v12 = Self(text: "12.0"), v13 = Self(text: "13.0"), v14 = Self(text: "14.0"), v15 = Self(text: "15.0"), v16 = Self(text: "16.0"), v17 = Self(text: "17.0"), v18 = Self(text: "18.0"), v19 = Self(text: "19.0"), v20 = Self(text: "20.0")
    public static let v21 = Self(text: "21.0"), v22 = Self(text: "22.0"), v23 = Self(text: "23.0"), v24 = Self(text: "24.0"), v25 = Self(text: "25.0"), v26 = Self(text: "26.0"), v27 = Self(text: "27.0")
    public static let v10_10 = Self(text: "10.10"), v10_11 = Self(text: "10.11"), v10_12 = Self(text: "10.12"), v10_13 = Self(text: "10.13"), v10_14 = Self(text: "10.14"), v10_15 = Self(text: "10.15"), v10_16 = Self(text: "10.16")
}
public enum SystemPackageProvider { case brewItem([String]), aptItem([String]), yumItem([String]), nugetItem([String])
    public static func brew(_ p: [String]) -> SystemPackageProvider { .brewItem(p) }
    public static func apt(_ p: [String]) -> SystemPackageProvider { .aptItem(p) }
    public static func yum(_ p: [String]) -> SystemPackageProvider { .yumItem(p) }
    public static func nuget(_ p: [String]) -> SystemPackageProvider { .nugetItem(p) }
}

/// What a manifest may ask of where it is.
public enum Context {
    public static var packageDirectory: String { environment["BLINKRUN_PACKAGE"] ?? "" }
    public static var environment: [String: String] {
        var all: [String: String] = [:]
        for one in _native_environment() { if let i = one.firstIndex(of: "=") { all[String(one[..<i])] = String(one[one.index(after: i)...]) } }
        return all
    }
    public struct GitInformation { public let currentTag: String?, currentCommit: String, hasUncommittedChanges: Bool }
    public static var gitInformation: GitInformation? { nil }
}
