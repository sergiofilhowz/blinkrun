import Foundation

// Files of notes: how long they are, and where one that is played is, by the clock. No note is heard.

public typealias AVMusicTimeStamp = Double
public let AVMusicTimeStampEndOfTrack = Double.greatestFiniteMagnitude
@_foreign public struct _AVBeatRange: Sendable, Equatable { public var start: AVMusicTimeStamp = 0, length: AVMusicTimeStamp = 0; public init() {}; public init(start: AVMusicTimeStamp, length: AVMusicTimeStamp) { (self.start, self.length) = (start, length) } }
public typealias AVBeatRange = _AVBeatRange
public func AVMakeBeatRange(_ s: AVMusicTimeStamp, _ l: AVMusicTimeStamp) -> AVBeatRange { AVBeatRange(start: s, length: l) }
@_foreign public struct AVMusicSequenceLoadOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let smf_ChannelsToTracks = Self(rawValue: 1) }

open class AVMusicEvent: NSObject, @unchecked Sendable {}
open class AVMIDINoteEvent: AVMusicEvent, @unchecked Sendable { open var channel: UInt32, key: UInt32, velocity: UInt32, duration: AVMusicTimeStamp; public init(channel: UInt32, key: UInt32, velocity: UInt32, duration: AVMusicTimeStamp) { (self.channel, self.key, self.velocity, self.duration) = (channel, key, velocity, duration) } }
open class AVMIDIChannelEvent: AVMusicEvent, @unchecked Sendable { open var channel: UInt32 = 0 }
open class AVMIDIProgramChangeEvent: AVMIDIChannelEvent, @unchecked Sendable { open var programNumber: UInt32; public init(channel: UInt32, programNumber: UInt32) { self.programNumber = programNumber; super.init(); self.channel = channel } }
open class AVExtendedTempoEvent: AVMusicEvent, @unchecked Sendable { open var tempo: Double; public init(tempo: Double) { self.tempo = tempo } }

open class AVMusicTrack: NSObject, @unchecked Sendable {
    weak var of: AVAudioSequencer?
    var all: [(at: Double, event: AVMusicEvent)] = []
    open var destinationAudioUnit: AVAudioUnit?, loopRange = AVBeatRange(start: 0, length: 0), isLoopingEnabled = false, numberOfLoops = 0, offsetTime: AVMusicTimeStamp = 0, isMuted = false, isSoloed = false, usesAutomatedParameters = false
    private var said: Double?
    open var lengthInBeats: AVMusicTimeStamp { get { said ?? all.map { $0.at + (($0.event as? AVMIDINoteEvent)?.duration ?? 0) }.max() ?? 0 } set { said = newValue } }
    open var lengthInSeconds: TimeInterval { get { of?.seconds(forBeats: lengthInBeats) ?? lengthInBeats / 2 } set { said = of?.beats(forSeconds: newValue) ?? newValue * 2 } }
    open internal(set) var timeResolution = 480
    open func addEvent(_ e: AVMusicEvent, at t: AVMusicTimeStamp) { all.insert((t, e), at: all.firstIndex { $0.at > t } ?? all.count) }
    open func clearEvents(in r: AVBeatRange) { all.removeAll { $0.at >= r.start && $0.at < r.start + r.length } }
    open func enumerateEvents(in r: AVBeatRange, using f: (AVMusicEvent, UnsafeMutablePointer<AVMusicTimeStamp>, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var kept: [(at: Double, event: AVMusicEvent)] = []
        for (at, e) in all {
            guard at >= r.start, at < r.start + r.length else { kept.append((at, e)); continue }
            var t = at, gone = ObjCBool(false)
            f(e, &t, &gone)
            if !gone.boolValue { kept.append((t, e)) }
        }
        all = kept.sorted { $0.at < $1.at }
    }
}
/// A standard file of MIDI
struct NoteFile {
    var tracks: [AVMusicTrack] = [], tempo = AVMusicTrack()
    init?(_ d: Data) {
        let b = [UInt8](d)
        func number(_ at: Int, _ n: Int) -> Int { (0..<n).reduce(0) { at + $1 < b.count ? $0 << 8 | Int(b[at + $1]) : 0 } }
        guard b.count > 14, Array(b[0..<4]) == Array("MThd".utf8) else { return nil }
        let pace = number(12, 2)
        guard pace & 0x8000 == 0, pace > 0 else { unready("a file of notes whose time is counted in pictures of a film") }
        var at = 8 + number(4, 4)
        while at + 8 <= b.count {
            let end = min(b.count, at + 8 + number(at + 4, 4)), isTrack = Array(b[at..<at + 4]) == Array("MTrk".utf8)
            at += 8
            guard isTrack else { at = end; continue }
            let t = AVMusicTrack()
            t.timeResolution = pace
            var ticks = 0, last: UInt8 = 0, open: [Int: (Int, UInt32)] = [:]
            func long() -> Int { var v = 0; while at < end { let c = b[at]; at += 1; v = v << 7 | Int(c & 0x7F); if c & 0x80 == 0 { break } }; return v }
            while at < end {
                ticks += long()
                guard at < end else { break }
                if b[at] & 0x80 != 0 { last = b[at]; at += 1 }
                let beat = Double(ticks) / Double(pace), channel = UInt32(last & 15)
                switch last & 0xF0 {
                case 0x80, 0x90:
                    let key = number(at, 1), v = last & 0xF0 == 0x90 ? number(at + 1, 1) : 0
                    at += 2
                    if let (from, loud) = open.removeValue(forKey: key << 4 | Int(channel)) { t.addEvent(AVMIDINoteEvent(channel: channel, key: UInt32(key), velocity: loud, duration: Double(ticks - from) / Double(pace)), at: Double(from) / Double(pace)) }
                    if v > 0 { open[key << 4 | Int(channel)] = (ticks, UInt32(v)) }
                case 0xA0, 0xB0, 0xE0: at += 2
                case 0xC0: t.addEvent(AVMIDIProgramChangeEvent(channel: channel, programNumber: UInt32(number(at, 1))), at: beat); at += 1
                case 0xD0: at += 1
                default:
                    if last == 0xFF {
                        let kind = number(at, 1)
                        at += 1
                        let n = long()
                        if kind == 0x51, n == 3 { tempo.addEvent(AVExtendedTempoEvent(tempo: 60_000_000 / Double(max(1, number(at, 3)))), at: beat) }
                        if kind == 0x2F { t.lengthInBeats = max(t.lengthInBeats, beat) }
                        at += n
                    } else { at += long() }
                }
            }
            at = end
            if !t.all.isEmpty { tracks.append(t) }
        }
    }
    /// How many seconds so many beats last, or the other way
    static func seconds(_ tempo: AVMusicTrack, _ beats: Double) -> Double { walk(tempo, { b, _ in beats < b }) { at, s, pace in s + (beats - at) * 60 / pace } }
    static func beats(_ tempo: AVMusicTrack, _ seconds: Double) -> Double { walk(tempo, { _, s in seconds < s }) { at, s, pace in at + (seconds - s) * pace / 60 } }
    private static func walk(_ t: AVMusicTrack, _ isPast: (Double, Double) -> Bool, _ f: (Double, Double, Double) -> Double) -> Double {
        var at = 0.0, s = 0.0, pace = 120.0
        for (b, e) in t.all { guard let e = e as? AVExtendedTempoEvent else { continue }; let n = s + (b - at) * 60 / pace; if isPast(b, n) { break }; (at, s, pace) = (b, n, e.tempo) }
        return f(at, s, pace)
    }
}

open class AVAudioSequencer: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    public init(audioEngine: AVAudioEngine) { super.init() }
    open private(set) var tracks: [AVMusicTrack] = [], tempoTrack = AVMusicTrack()
    private var clock = Going()
    open func load(from u: URL, options: AVMusicSequenceLoadOptions = []) throws { guard let d = try? Data(contentsOf: u) else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) }; try load(from: d, options: options) }
    open func load(from d: Data, options: AVMusicSequenceLoadOptions = []) throws {
        guard let f = NoteFile(d) else { throw NSError(domain: NSOSStatusErrorDomain, code: -10871) }
        (tracks, tempoTrack) = (f.tracks, f.tempo)
        for t in tracks + [tempoTrack] { t.of = self }
    }
    open func createAndAppendTrack() -> AVMusicTrack { let t = AVMusicTrack(); t.of = self; tracks.append(t); return t }
    open func removeTrack(_ t: AVMusicTrack) -> Bool { let n = tracks.count; tracks.removeAll { $0 === t }; return tracks.count < n }
    open func seconds(forBeats b: AVMusicTimeStamp) -> TimeInterval { NoteFile.seconds(tempoTrack, b) }
    open func beats(forSeconds s: TimeInterval) -> AVMusicTimeStamp { NoteFile.beats(tempoTrack, s) }
    open var rate: Float = 1 { didSet { if clock.goes { clock.go(Double(rate)) } } }
    open var isPlaying: Bool { clock.goes }
    open var currentPositionInSeconds: TimeInterval { get { clock.at } set { clock.set(newValue) } }
    open var currentPositionInBeats: TimeInterval { get { beats(forSeconds: clock.at) } set { clock.set(seconds(forBeats: newValue)) } }
    open func prepareToPlay() {}
    open func start() throws { guard !clock.goes else { return }; _noted("no note is heard: a sequencer goes by the clock"); clock.go(Double(rate)) }
    open func stop() { clock.stop() }
}
open class AVMIDIPlayer: NSObject, @unchecked Sendable {
    private let file: NoteFile
    private var clock = Going(), ending: Timer?, done: (() -> Void)?
    public convenience init(contentsOf u: URL, soundBankURL: URL?) throws { guard let d = try? Data(contentsOf: u) else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) }; try self.init(data: d, soundBankURL: soundBankURL) }
    public init(data d: Data, soundBankURL: URL?) throws { guard let f = NoteFile(d) else { throw NSError(domain: NSOSStatusErrorDomain, code: -10871) }; file = f; super.init() }
    open var duration: TimeInterval { NoteFile.seconds(file.tempo, file.tracks.map(\.lengthInBeats).max() ?? 0) }
    open var isPlaying: Bool { clock.goes }
    open var rate: Float = 1 { didSet { if clock.goes { clock.go(Double(rate)); wait() } } }
    open var currentPosition: TimeInterval { get { Swift.min(clock.at, duration) } set { clock.set(newValue); if clock.goes { wait() } } }
    open func prepareToPlay() {}
    open func play(_ f: (() -> Void)? = nil) { _noted("no note is heard: a player of notes goes by the clock"); done = f; clock.go(Double(rate)); wait() }
    private func wait() { ending?.invalidate(); ending = later((duration - clock.at) / Double(rate)) { [weak self] in self?.stop() } }
    open func stop() { guard clock.goes else { return }; clock.stop(); ending?.invalidate(); let f = done; done = nil; f?() }
}
