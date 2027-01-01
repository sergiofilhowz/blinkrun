// The products and targets of a package, and how each target is compiled.

public class Product {
    public let name: String
    init(name: String) { self.name = name }
    var told: Said { .all([("name", .text(name))]) }

    public final class Library: Product {
        public enum LibraryType: String { case `static`, dynamic }
        public let targets: [String], type: LibraryType?
        init(name: String, type: LibraryType?, targets: [String]) { (self.targets, self.type) = (targets, type); super.init(name: name) }
        override var told: Said { .all([("name", .text(name)), ("kind", .text("library")), ("targets", .texts(targets))]) }
    }
    public final class Executable: Product {
        public let targets: [String]
        init(name: String, targets: [String]) { self.targets = targets; super.init(name: name) }
        override var told: Said { .all([("name", .text(name)), ("kind", .text("executable")), ("targets", .texts(targets))]) }
    }
    public final class Plugin: Product {
        public let targets: [String]
        init(name: String, targets: [String]) { self.targets = targets; super.init(name: name) }
        override var told: Said { .all([("name", .text(name)), ("kind", .text("plugin")), ("targets", .texts(targets))]) }
    }
    public static func library(name: String, type: Library.LibraryType? = nil, targets: [String]) -> Product { Library(name: name, type: type, targets: targets) }
    public static func executable(name: String, targets: [String]) -> Product { Executable(name: name, targets: targets) }
    public static func plugin(name: String, targets: [String]) -> Product { Plugin(name: name, targets: targets) }
}

public final class Target {
    public enum TargetType: String { case regular, executable, test, system, binary, plugin, macro }
    public enum PluginCapability {
        case buildToolItem, commandItem
        public static func buildTool() -> PluginCapability { .buildToolItem }
        public static func command(intent: PluginCommandIntent, permissions: [PluginPermission] = []) -> PluginCapability { .commandItem }
    }
    public enum PluginUsage: ExpressibleByStringLiteral {
        case pluginItem(name: String, package: String?)
        public static func plugin(name: String) -> PluginUsage { .pluginItem(name: name, package: nil) }
        public static func plugin(name: String, package: String) -> PluginUsage { .pluginItem(name: name, package: package) }
        public init(stringLiteral s: String) { self = .pluginItem(name: s, package: nil) }
    }
    public enum Dependency: ExpressibleByStringLiteral {
        case targetItem(name: String, condition: TargetDependencyCondition?)
        case productItem(name: String, package: String?, moduleAliases: [String: String]?, condition: TargetDependencyCondition?)
        case byNameItem(name: String, condition: TargetDependencyCondition?)
        public static func target(name: String, condition: TargetDependencyCondition? = nil) -> Dependency { .targetItem(name: name, condition: condition) }
        public static func product(name: String, package: String? = nil, moduleAliases: [String: String]? = nil, condition: TargetDependencyCondition? = nil) -> Dependency { .productItem(name: name, package: package, moduleAliases: moduleAliases, condition: condition) }
        public static func byName(name: String, condition: TargetDependencyCondition? = nil) -> Dependency { .byNameItem(name: name, condition: condition) }
        public init(stringLiteral s: String) { self = .byNameItem(name: s, condition: nil) }
        var told: Said {
            switch self {
            case .targetItem(let n, let c): return .all([("target", .text(n)), ("platforms", .texts(c?.platforms)), ("traits", .texts(c?.traits))])
            case .productItem(let n, let p, _, let c): return .all([("product", .text(n)), ("package", .maybe(p)), ("platforms", .texts(c?.platforms)), ("traits", .texts(c?.traits))])
            case .byNameItem(let n, let c): return .all([("name", .text(n)), ("platforms", .texts(c?.platforms)), ("traits", .texts(c?.traits))])
            }
        }
    }

    public var name: String, type: TargetType, path: String?, url: String?, sources: [String]?, resources: [Resource]?, exclude: [String], dependencies: [Dependency], publicHeadersPath: String?
    public var isTest: Bool { type == .test }
    public var packageAccess: Bool, cSettings: [CSetting]?, cxxSettings: [CXXSetting]?, swiftSettings: [SwiftSetting]?, linkerSettings: [LinkerSetting]?, plugins: [PluginUsage]?

    init(_ type: TargetType, _ name: String, _ dependencies: [Dependency] = [], path: String? = nil, url: String? = nil, exclude: [String] = [], sources: [String]? = nil, resources: [Resource]? = nil, headers: String? = nil, packageAccess: Bool = true, _ c: [CSetting]? = nil, _ cxx: [CXXSetting]? = nil, _ swift: [SwiftSetting]? = nil, _ linker: [LinkerSetting]? = nil, _ plugins: [PluginUsage]? = nil) {
        (self.name, self.type, self.path, self.url, self.sources, self.resources, self.exclude, self.dependencies, publicHeadersPath) = (name, type, path, url, sources, resources, exclude, dependencies, headers)
        (self.packageAccess, cSettings, cxxSettings, swiftSettings, linkerSettings, self.plugins) = (packageAccess, c, cxx, swift, linker, plugins)
    }
    var told: Said {
        .all([
            ("name", .text(name)), ("type", .text(type.rawValue)), ("path", .maybe(path)), ("sources", .texts(sources)), ("exclude", .texts(exclude)),
            ("resources", resources.map { .list($0.map { $0.told }) } ?? .none), ("headers", .maybe(publicHeadersPath)),
            ("dependencies", .list(dependencies.map { $0.told })),
            ("swift", .list((swiftSettings ?? []).map { $0.told })), ("c", .list((cSettings ?? []).map { $0.told })), ("cxx", .list((cxxSettings ?? []).map { $0.told })),
            ("plugins", .texts(plugins?.map { if case .pluginItem(let n, _) = $0 { return n }; return "" })),
        ])
    }

    public static func target(name: String, dependencies: [Dependency] = [], path: String? = nil, exclude: [String] = [], sources: [String]? = nil, resources: [Resource]? = nil, publicHeadersPath: String? = nil, packageAccess: Bool = true, cSettings: [CSetting]? = nil, cxxSettings: [CXXSetting]? = nil, swiftSettings: [SwiftSetting]? = nil, linkerSettings: [LinkerSetting]? = nil, plugins: [PluginUsage]? = nil) -> Target {
        Target(.regular, name, dependencies, path: path, exclude: exclude, sources: sources, resources: resources, headers: publicHeadersPath, packageAccess: packageAccess, cSettings, cxxSettings, swiftSettings, linkerSettings, plugins)
    }
    public static func executableTarget(name: String, dependencies: [Dependency] = [], path: String? = nil, exclude: [String] = [], sources: [String]? = nil, resources: [Resource]? = nil, publicHeadersPath: String? = nil, packageAccess: Bool = true, cSettings: [CSetting]? = nil, cxxSettings: [CXXSetting]? = nil, swiftSettings: [SwiftSetting]? = nil, linkerSettings: [LinkerSetting]? = nil, plugins: [PluginUsage]? = nil) -> Target {
        Target(.executable, name, dependencies, path: path, exclude: exclude, sources: sources, resources: resources, headers: publicHeadersPath, packageAccess: packageAccess, cSettings, cxxSettings, swiftSettings, linkerSettings, plugins)
    }
    public static func testTarget(name: String, dependencies: [Dependency] = [], path: String? = nil, exclude: [String] = [], sources: [String]? = nil, resources: [Resource]? = nil, packageAccess: Bool = true, cSettings: [CSetting]? = nil, cxxSettings: [CXXSetting]? = nil, swiftSettings: [SwiftSetting]? = nil, linkerSettings: [LinkerSetting]? = nil, plugins: [PluginUsage]? = nil) -> Target {
        Target(.test, name, dependencies, path: path, exclude: exclude, sources: sources, resources: resources, packageAccess: packageAccess, cSettings, cxxSettings, swiftSettings, linkerSettings, plugins)
    }
    public static func macro(name: String, dependencies: [Dependency] = [], path: String? = nil, exclude: [String] = [], sources: [String]? = nil, packageAccess: Bool = true, swiftSettings: [SwiftSetting]? = nil, linkerSettings: [LinkerSetting]? = nil, plugins: [PluginUsage]? = nil) -> Target {
        Target(.macro, name, dependencies, path: path, exclude: exclude, sources: sources, packageAccess: packageAccess, nil, nil, swiftSettings, linkerSettings, plugins)
    }
    public static func systemLibrary(name: String, path: String? = nil, pkgConfig: String? = nil, providers: [SystemPackageProvider]? = nil) -> Target { Target(.system, name, path: path) }
    public static func binaryTarget(name: String, url: String, checksum: String) -> Target { Target(.binary, name, url: url) }
    public static func binaryTarget(name: String, path: String) -> Target { Target(.binary, name, path: path) }
    public static func plugin(name: String, capability: PluginCapability, dependencies: [Dependency] = [], path: String? = nil, exclude: [String] = [], sources: [String]? = nil, packageAccess: Bool = true) -> Target { Target(.plugin, name, dependencies, path: path, exclude: exclude, sources: sources, packageAccess: packageAccess) }
}
public enum PluginCommandIntent {
    case documentationItem, formattingItem, customItem
    public static func documentationGeneration() -> PluginCommandIntent { .documentationItem }
    public static func sourceCodeFormatting() -> PluginCommandIntent { .formattingItem }
    public static func custom(verb: String, description: String) -> PluginCommandIntent { .customItem }
}
public enum PluginNetworkPermissionScope {
    case noneItem, localItem, allItem, dockerItem, unixItem
    public static var none: PluginNetworkPermissionScope { .noneItem }
    public static func local(ports: [Int] = []) -> PluginNetworkPermissionScope { .localItem }
    public static func all(ports: [Int] = []) -> PluginNetworkPermissionScope { .allItem }
    public static var docker: PluginNetworkPermissionScope { .dockerItem }
    public static var unixDomainSocket: PluginNetworkPermissionScope { .unixItem }
}
public enum PluginPermission {
    case writeItem, networkItem
    public static func writeToPackageDirectory(reason: String) -> PluginPermission { .writeItem }
    public static func allowNetworkConnections(scope: PluginNetworkPermissionScope, reason: String) -> PluginPermission { .networkItem }
}

public struct TargetDependencyCondition {
    let platforms: [String]?, traits: [String]?
    public static func when(platforms: [Platform]? = nil, traits: Set<String>? = nil) -> TargetDependencyCondition { TargetDependencyCondition(platforms: platforms?.map { $0.name }, traits: traits?.sorted()) }
    public static func when(platforms: [Platform]) -> TargetDependencyCondition? { TargetDependencyCondition(platforms: platforms.map { $0.name }, traits: nil) }
}
public enum BuildConfiguration: String { case debug, release }
public struct BuildSettingCondition {
    let platforms: [String]?, configuration: String?, traits: [String]?
    public static func when(platforms: [Platform]? = nil, configuration: BuildConfiguration? = nil, traits: Set<String>? = nil) -> BuildSettingCondition { BuildSettingCondition(platforms: platforms?.map { $0.name }, configuration: configuration?.rawValue, traits: traits?.sorted()) }
}

/// One thing that a compiler is told: a word for what it is, and what goes with it.
struct Setting {
    let kind: String, words: [String], condition: BuildSettingCondition?
    var told: Said { .all([("kind", .text(kind)), ("words", .texts(words)), ("platforms", .texts(condition?.platforms)), ("configuration", .maybe(condition?.configuration)), ("traits", .texts(condition?.traits))]) }
}
public struct CSetting {
    let one: Setting
    var told: Said { one.told }
    public static func headerSearchPath(_ path: String, _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "headers", words: [path], condition: c)) }
    public static func define(_ name: String, to value: String? = nil, _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "define", words: [name] + (value.map { [$0] } ?? []), condition: c)) }
    public static func unsafeFlags(_ flags: [String], _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "flags", words: flags, condition: c)) }
    public static func enableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "warning", words: [name], condition: c)) }
    public static func disableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CSetting { enableWarning(name, c) }
    public static func treatWarning(_ name: String, as level: SwiftSetting.WarningTreatment, _ c: BuildSettingCondition? = nil) -> CSetting { enableWarning(name, c) }
    public static func treatAllWarnings(as level: SwiftSetting.WarningTreatment, _ c: BuildSettingCondition? = nil) -> CSetting { enableWarning("all", c) }
    public static func enableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "warning", words: [name], condition: c)) }
    public static func disableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CSetting { CSetting(one: Setting(kind: "warning", words: [name], condition: c)) }
}
public struct CXXSetting {
    let one: Setting
    var told: Said { one.told }
    public static func headerSearchPath(_ path: String, _ c: BuildSettingCondition? = nil) -> CXXSetting { CXXSetting(one: Setting(kind: "headers", words: [path], condition: c)) }
    public static func define(_ name: String, to value: String? = nil, _ c: BuildSettingCondition? = nil) -> CXXSetting { CXXSetting(one: Setting(kind: "define", words: [name] + (value.map { [$0] } ?? []), condition: c)) }
    public static func unsafeFlags(_ flags: [String], _ c: BuildSettingCondition? = nil) -> CXXSetting { CXXSetting(one: Setting(kind: "flags", words: flags, condition: c)) }
    public static func enableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CXXSetting { CXXSetting(one: Setting(kind: "warning", words: [name], condition: c)) }
    public static func disableWarning(_ name: String, _ c: BuildSettingCondition? = nil) -> CXXSetting { enableWarning(name, c) }
    public static func treatWarning(_ name: String, as level: SwiftSetting.WarningTreatment, _ c: BuildSettingCondition? = nil) -> CXXSetting { enableWarning(name, c) }
    public static func treatAllWarnings(as level: SwiftSetting.WarningTreatment, _ c: BuildSettingCondition? = nil) -> CXXSetting { enableWarning("all", c) }
}
public struct SwiftSetting {
    let one: Setting
    var told: Said { one.told }
    public enum InteroperabilityMode: String { case C, Cxx }
    public enum WarningTreatment { case warning, error }
    private init(_ kind: String, _ words: [String], _ c: BuildSettingCondition?) { one = Setting(kind: kind, words: words, condition: c) }
    public static func define(_ name: String, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("define", [name], c) }
    public static func unsafeFlags(_ flags: [String], _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("flags", flags, c) }
    public static func enableUpcomingFeature(_ name: String, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("feature", [name], c) }
    public static func enableExperimentalFeature(_ name: String, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("feature", [name], c) }
    public static func interoperabilityMode(_ mode: InteroperabilityMode, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("interoperability", [mode.rawValue], c) }
    public static func swiftLanguageMode(_ mode: SwiftLanguageMode, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("language", [mode.text], c) }
    public static func swiftLanguageVersion(_ mode: SwiftLanguageMode, _ c: BuildSettingCondition? = nil) -> SwiftSetting { swiftLanguageMode(mode, c) }
    public static func defaultIsolation(_ isolation: MainActor.Type?, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("isolation", [isolation == nil ? "nonisolated" : "MainActor"], c) }
    public static func strictMemorySafety(_ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("warning", ["StrictMemorySafety"], c) }
    public static func treatAllWarnings(as level: WarningTreatment, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("warning", ["all"], c) }
    public static func treatWarning(_ name: String, as level: WarningTreatment, _ c: BuildSettingCondition? = nil) -> SwiftSetting { SwiftSetting("warning", [name], c) }
}
public struct LinkerSetting {
    let one: Setting
    public static func linkedLibrary(_ name: String, _ c: BuildSettingCondition? = nil) -> LinkerSetting { LinkerSetting(one: Setting(kind: "library", words: [name], condition: c)) }
    public static func linkedFramework(_ name: String, _ c: BuildSettingCondition? = nil) -> LinkerSetting { LinkerSetting(one: Setting(kind: "framework", words: [name], condition: c)) }
    public static func unsafeFlags(_ flags: [String], _ c: BuildSettingCondition? = nil) -> LinkerSetting { LinkerSetting(one: Setting(kind: "flags", words: flags, condition: c)) }
}

public struct Resource {
    public enum Localization: String { case `default`, base }
    let rule: String, path: String, localization: Localization?
    var told: Said { .all([("rule", .text(rule)), ("path", .text(path)), ("localization", .maybe(localization?.rawValue))]) }
    public static func process(_ path: String, localization: Localization? = nil) -> Resource { Resource(rule: "process", path: path, localization: localization) }
    public static func copy(_ path: String) -> Resource { Resource(rule: "copy", path: path, localization: nil) }
    public static func embedInCode(_ path: String) -> Resource { Resource(rule: "embed", path: path, localization: nil) }
}
