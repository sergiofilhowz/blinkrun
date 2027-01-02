import AVFAudio

// What comes out of files: whole entities, and sounds.

extension Entity {
    /// Nothing here reads a scene of Pixar's (USD) yet; whether there is such a file is known.
    private static func read(_ n: String, _ b: Bundle?) throws -> Entity {
        let b = b ?? .main, (stem, e) = (n as NSString).pathExtension.isEmpty ? (n, "") : ((n as NSString).deletingPathExtension, (n as NSString).pathExtension)
        for e in e.isEmpty ? ["usdz", "usd", "usda", "usdc", "reality", "rcproject"] : [e] { if let u = b.url(forResource: stem, withExtension: e) { return try read(u) } }
        throw ResourceError.missing(n)
    }
    private static func read(_ u: URL) throws -> Entity {
        guard FileManager.default.fileExists(atPath: u.path) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: u.path]) }
        unready("an entity out of a .\(u.pathExtension) file (\(u.lastPathComponent))")
    }
    private static func model(_ e: Entity) -> ModelEntity { if let m = e as? ModelEntity { return m }; let m = ModelEntity(); for k in e.kids { m.addChild(k) }; return m }
    public convenience init(named n: String, in b: Bundle? = nil) async throws { let e = try Self.read(n, b); self.init(); addChild(e) }
    public convenience init(contentsOf u: URL, withName n: String? = nil) async throws { let e = try Self.read(u); self.init(); addChild(e) }
    public static func load(named n: String, in b: Bundle? = nil) throws -> Entity { try read(n, b) }
    public static func load(contentsOf u: URL, withName n: String? = nil) throws -> Entity { try read(u) }
    public static func loadAnchor(named n: String, in b: Bundle? = nil) throws -> AnchorEntity { let a = AnchorEntity(); a.addChild(try read(n, b)); return a }
    public static func loadAnchor(contentsOf u: URL, withName n: String? = nil) throws -> AnchorEntity { let a = AnchorEntity(); a.addChild(try read(u)); return a }
    public static func loadModel(named n: String, in b: Bundle? = nil) throws -> ModelEntity { model(try read(n, b)) }
    public static func loadModel(contentsOf u: URL, withName n: String? = nil) throws -> ModelEntity { model(try read(u)) }
    public static func loadAsync(named n: String, in b: Bundle? = nil) -> LoadRequest<Entity> { LoadRequest { try load(named: n, in: b) } }
    public static func loadAsync(contentsOf u: URL, withName n: String? = nil) -> LoadRequest<Entity> { LoadRequest { try load(contentsOf: u, withName: n) } }
    public static func loadAnchorAsync(named n: String, in b: Bundle? = nil) -> LoadRequest<AnchorEntity> { LoadRequest { try loadAnchor(named: n, in: b) } }
    public static func loadModelAsync(named n: String, in b: Bundle? = nil) -> LoadRequest<ModelEntity> { LoadRequest { try loadModel(named: n, in: b) } }
    public static func loadModelAsync(contentsOf u: URL, withName n: String? = nil) -> LoadRequest<ModelEntity> { LoadRequest { try loadModel(contentsOf: u, withName: n) } }
}

// MARK: Sounds

@MainActor @preconcurrency open class AudioResource: Resource {
    public enum InputMode: Hashable, Sendable { case nonSpatial, spatial, ambient }
    let u: URL, inputMode: InputMode, loops: Bool
    init(_ u: URL, _ m: InputMode, _ l: Bool) { (self.u, inputMode, loops) = (u, m, l) }
}
public typealias AudioPlaybackCompletion = () -> Void
@MainActor @preconcurrency public final class AudioFileResource: AudioResource {
    public enum LoadingStrategy: Hashable, Sendable { case preload, stream }
    public struct Configuration: Sendable { public var loadingStrategy: LoadingStrategy, shouldLoop: Bool, shouldRandomizeStartTime: Bool; public init(loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false, shouldRandomizeStartTime: Bool = false) { (self.loadingStrategy, self.shouldLoop, self.shouldRandomizeStartTime) = (loadingStrategy, shouldLoop, shouldRandomizeStartTime) } }
    private static func find(_ n: String, _ b: Bundle?) throws -> URL {
        let b = b ?? .main
        for e in [nil, "wav", "mp3", "m4a", "aiff", "caf", "aif"] { if let u = b.url(forResource: n, withExtension: e) { return u } }
        throw ResourceError.missing(n)
    }
    public static func load(named n: String, in b: Bundle? = nil, inputMode m: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop l: Bool = false) throws -> AudioFileResource { AudioFileResource(try find(n, b), m, l) }
    public static func load(contentsOf u: URL, withName n: String? = nil, inputMode m: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop l: Bool = false) throws -> AudioFileResource { AudioFileResource(u, m, l) }
    public static func loadAsync(named n: String, in b: Bundle? = nil, inputMode m: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop l: Bool = false) -> LoadRequest<AudioFileResource> { LoadRequest { try load(named: n, in: b, inputMode: m, shouldLoop: l) } }
    public convenience init(named n: String, in b: Bundle? = nil, configuration c: Configuration = Configuration()) async throws { self.init(try Self.find(n, b), .spatial, c.shouldLoop) }
    public convenience init(contentsOf u: URL, withName n: String? = nil, configuration c: Configuration = Configuration()) async throws { self.init(u, .spatial, c.shouldLoop) }
}
@MainActor @preconcurrency public final class AudioPlaybackController {
    public typealias Decibel = Double
    private let player: AVAudioPlayer?, ears: Ears
    public private(set) weak var entity: Entity?
    public let resource: AudioResource
    public var completionHandler: (() -> Void)? { get { ears.end } set { ears.end = newValue } }
    private final class Ears: NSObject, AVAudioPlayerDelegate { var end: (() -> Void)?; func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool) { end?() } }
    init(_ r: AudioResource, _ e: Entity) {
        (resource, entity, ears, player) = (r, e, Ears(), try? AVAudioPlayer(contentsOf: r.u))
        player?.delegate = ears
        player?.numberOfLoops = r.loops ? -1 : 0
        player?.enableRate = true
        player?.prepareToPlay()
    }
    public var isPlaying: Bool { player?.isPlaying ?? false }
    public func play() { player?.play() }
    public func pause() { player?.pause() }
    public func stop() { player?.stop(); player?.currentTime = 0 }
    public func seek(to t: Duration) { player?.currentTime = Double(t.components.seconds) + Double(t.components.attoseconds) / 1e18 }
    /// In decibels: 0 is as it is in the file.
    public var gain: Decibel = 0 { didSet { player?.volume = Float(pow(10, gain / 20)) } }
    public var speed: Double = 1 { didSet { player?.rate = Float(speed) } }
    public func fade(to g: Decibel, duration d: TimeInterval) { gain = g }
}
extension Entity {
    public func prepareAudio(_ r: AudioResource) -> AudioPlaybackController { AudioPlaybackController(r, self) }
    @discardableResult public func playAudio(_ r: AudioResource) -> AudioPlaybackController { let c = prepareAudio(r); sounds.append(c); c.play(); return c }
    public func stopAllAudio() { sounds.forEach { $0.stop() }; sounds = [] }
}
public struct SpatialAudioComponent: Component { public var gain: Double, directLevel: Double, reverbLevel: Double, directivity: Directivity; public enum Directivity: Hashable, Sendable { case beam(focus: Double) }; public init(gain: Double = 0, directLevel: Double = 0, reverbLevel: Double = 0, directivity: Directivity = .beam(focus: 0)) { (self.gain, self.directLevel, self.reverbLevel, self.directivity) = (gain, directLevel, reverbLevel, directivity) } }
public struct AmbientAudioComponent: Component { public var gain: Double; public init(gain: Double = 0) { self.gain = gain } }
public struct ChannelAudioComponent: Component { public var gain: Double; public init(gain: Double = 0) { self.gain = gain } }
public struct AudioLibraryComponent: Component { public var resources: [String: AudioResource]; public init(resources: [String: AudioResource] = [:]) { self.resources = resources } }
public struct ReverbComponent: Component { public init(reverb: Reverb) {} }
public enum Reverb: Sendable { case preset(Preset), automatic; public enum Preset: Hashable, Sendable { case smallRoom, mediumRoomTreated, mediumRoom, largeRoom, mediumHall, largeHall, smallRoomBright, smallRoomDry, mediumRoomDry, largeRoomTreated, outside, veryLargeRoom, concertHall, cathedral } }

/// Small things that fly about
public struct ParticleEmitterComponent: Component {
    public enum BirthDirection: Hashable, Sendable { case normal, local, world }
    public enum EmitterShape: Hashable, Sendable { case point, box, sphere, plane, cone, cylinder, torus }
    public init() { unready("particles of RealityKit") }
}
