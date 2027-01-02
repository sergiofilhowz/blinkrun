import Foundation

// A voice that nobody hears. What it says goes along by the clock, word by word, so that what an app shows while it speaks is seen.

@_foreign public enum AVSpeechBoundary: Int, Sendable { case immediate, word }
@_foreign public enum AVSpeechSynthesisVoiceQuality: Int, Sendable { case `default` = 1, enhanced, premium }
@_foreign public enum AVSpeechSynthesisVoiceGender: Int, Sendable { case unspecified, male, female }
public let AVSpeechUtteranceMinimumSpeechRate: Float = 0, AVSpeechUtteranceMaximumSpeechRate: Float = 1, AVSpeechUtteranceDefaultSpeechRate: Float = 0.5
public let AVSpeechSynthesisIPANotationAttribute = "AVSpeechSynthesisIPANotationAttribute", AVSpeechSynthesisVoiceIdentifierAlex = "com.apple.speech.voice.Alex"
open class AVSpeechSynthesisVoice: NSObject, @unchecked Sendable {
    @_foreign public struct Traits: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let isNoveltyVoice = Self(rawValue: 1), isPersonalVoice = Self(rawValue: 2) }
    public let language: String, identifier: String, name: String, quality = AVSpeechSynthesisVoiceQuality.default, gender: AVSpeechSynthesisVoiceGender
    open var audioFileSettings: [String: Any] { [AVFormatIDKey: Int(kAudioFormatLinearPCM), AVSampleRateKey: 22050, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false] }
    open var voiceTraits: Traits { [] }
    private init(_ l: Substring, _ n: Substring, _ isHe: Bool) { (language, name, identifier, gender) = (String(l), String(n), "com.apple.voice.compact.\(l).\(n.folding(options: .diacriticInsensitive, locale: nil))", isHe ? .male : .female) }
    /// Those that a phone has from the beginning, one for each language. Those of men have a mark.
    private static let all: [AVSpeechSynthesisVoice] = "ar-001 Majed* bg-BG Daria ca-ES Montserrat cs-CZ Zuzana da-DK Sara de-DE Anna el-GR Melina en-AU Karen en-GB Daniel* en-IE Moira en-IN Rishi* en-US Samantha en-ZA Tessa es-ES Mónica es-MX Paulina fi-FI Satu fr-CA Amélie fr-FR Thomas* he-IL Carmit hi-IN Lekha hr-HR Lana hu-HU Tünde id-ID Damayanti it-IT Alice ja-JP Kyoko ko-KR Yuna ms-MY Amira nb-NO Nora nl-BE Ellen nl-NL Xander* pl-PL Zosia pt-BR Luciana pt-PT Joana ro-RO Ioana ru-RU Milena sk-SK Laura sv-SE Alva th-TH Kanya tr-TR Yelda uk-UA Lesya vi-VN Linh zh-CN Tingting zh-HK Sinji zh-TW Meijia".split(separator: " ").pairs.map { AVSpeechSynthesisVoice($0, $1.hasSuffix("*") ? $1.dropLast() : $1, $1.hasSuffix("*")) }
    open class func speechVoices() -> [AVSpeechSynthesisVoice] { all }
    private static func find(_ l: String) -> AVSpeechSynthesisVoice? { let l = l.replacingOccurrences(of: "_", with: "-"); return all.first { $0.language == l } ?? (l.contains("-") ? nil : all.first { $0.language.hasPrefix(l + "-") && (l != "en" || $0.language == "en-US") }) }
    public convenience init?(language l: String?) { guard let v = Self.find(l ?? Self.currentLanguageCode()) ?? (l == nil ? Self.find("en-US") : nil) else { return nil }; self.init(Substring(v.language), Substring(v.name), v.gender == .male) }
    public convenience init?(identifier i: String) { guard let v = Self.all.first(where: { $0.identifier == i }) else { return nil }; self.init(Substring(v.language), Substring(v.name), v.gender == .male) }
    open class func currentLanguageCode() -> String { (Locale.preferredLanguages.first ?? "en-US").replacingOccurrences(of: "_", with: "-") }
    open override func isEqual(_ o: Any?) -> Bool { (o as? AVSpeechSynthesisVoice)?.identifier == identifier }
    open override var hash: Int { identifier.hash }
}
extension Array where Element == Substring { fileprivate var pairs: [(Substring, Substring)] { stride(from: 0, to: count - 1, by: 2).map { (self[$0], self[$0 + 1]) } } }

open class AVSpeechUtterance: NSObject, NSCopying, @unchecked Sendable {
    public let speechString: String, attributedSpeechString: NSAttributedString
    open var voice: AVSpeechSynthesisVoice?, rate: Float = AVSpeechUtteranceDefaultSpeechRate, volume: Float = 1, pitchMultiplier: Float = 1, preUtteranceDelay: TimeInterval = 0, postUtteranceDelay: TimeInterval = 0, prefersAssistiveTechnologySettings = false
    public init(string: String) { (speechString, attributedSpeechString) = (string, NSAttributedString(string: string)) }
    public init(attributedString: NSAttributedString) { (speechString, attributedSpeechString) = (attributedString.string, attributedString) }
    /// Out of its marks only the words are taken.
    public init?(ssmlRepresentation s: String) {
        guard s.contains("<speak") else { return nil }
        let t = s.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        (speechString, attributedSpeechString) = (t, NSAttributedString(string: t))
    }
    public func copy(with z: NSZone? = nil) -> Any { let u = AVSpeechUtterance(attributedString: attributedSpeechString); (u.voice, u.rate, u.volume, u.pitchMultiplier, u.preUtteranceDelay, u.postUtteranceDelay) = (voice, rate, volume, pitchMultiplier, preUtteranceDelay, postUtteranceDelay); return u }

    /// Its words, and how long each takes: longer ones longer, and a rest after a sign that ends something
    var words: [(range: NSRange, long: Double)] {
        let s = speechString as NSString, pace = 0.35 + Double(max(0, min(1, rate))) * 1.3 + pow(Double(max(0, rate - 0.5)) * 2, 2) * 2
        var out: [(range: NSRange, long: Double)] = []
        s.enumerateSubstrings(in: NSRange(location: 0, length: s.length), options: .byWords) { _, r, around, _ in
            let rest = s.substring(with: NSRange(location: NSMaxRange(r), length: max(0, NSMaxRange(around) - NSMaxRange(r)))), sign = rest.contains { ".!?;:\n".contains($0) } ? 0.35 : rest.contains(",") ? 0.2 : 0
            out.append((r, (0.1 + 0.055 * Double(r.length) + sign) / pace))
        }
        return out
    }
}
@objc public protocol AVSpeechSynthesizerDelegate: NSObjectProtocol {
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance)
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance)
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance)
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance)
    @objc optional func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance)
}
open class AVSpeechSynthesizer: NSObject, @unchecked Sendable {
    @_foreign public enum PersonalVoiceAuthorizationStatus: UInt, Sendable { case notDetermined, denied, unsupported, authorized }
    public static let availableVoicesDidChangeNotification = NSNotification.Name("AVSpeechSynthesisAvailableVoicesDidChangeNotification")
    public override init() { super.init() }
    open weak var delegate: (any AVSpeechSynthesizerDelegate)?
    open var usesApplicationAudioSession = true, mixToTelephonyUplink = false
    public private(set) var isSpeaking = false, isPaused = false
    open class var personalVoiceAuthorizationStatus: PersonalVoiceAuthorizationStatus { .unsupported }
    open class func requestPersonalVoiceAuthorization(completionHandler f: @escaping (PersonalVoiceAuthorizationStatus) -> Void) { DispatchQueue.main.async { f(.unsupported) } }
    open class func requestPersonalVoiceAuthorization() async -> PersonalVoiceAuthorizationStatus { .unsupported }

    private var queue: [AVSpeechUtterance] = [], left: [(range: NSRange, long: Double)] = [], next: Timer?, waits: (() -> Void)?, due = 0.0
    private func after(_ s: Double, _ f: @escaping () -> Void) {
        due = ProcessInfo.processInfo.systemUptime + s
        next?.invalidate()
        waits = f
        next = later(s) { [weak self] in guard let self else { return }; waits = nil; f() }
    }
    open func speak(_ u: AVSpeechUtterance) {
        if queue.contains(where: { $0 === u }) { _raise(.invalidArgumentException, "An AVSpeechUtterance shall not be enqueued twice") }
        _noted("a voice isn't heard: what it says goes along by the clock")
        queue.append(u)
        if queue.count == 1 { begin() }
    }
    private func begin() {
        guard let u = queue.first else { isSpeaking = false; return }
        isSpeaking = true
        after(0.05 + u.preUtteranceDelay) { [weak self] in
            guard let self else { return }
            left = u.words
            delegate?.speechSynthesizer?(self, didStart: u)
            if queue.first === u { word(u) }
        }
    }
    private func word(_ u: AVSpeechUtterance) {
        guard !left.isEmpty else {
            return after(u.postUtteranceDelay) { [weak self] in
                guard let self else { return }
                queue.removeFirst()
                isSpeaking = !queue.isEmpty
                delegate?.speechSynthesizer?(self, didFinish: u)
                // Whoever was told may have given it more to say, which begins by itself.
                if waits == nil { begin() }
            }
        }
        let w = left.removeFirst()
        delegate?.speechSynthesizer?(self, willSpeakRangeOfSpeechString: w.range, utterance: u)
        guard queue.first === u, !isPaused else { return }
        after(w.long) { [weak self] in self?.word(u) }
    }
    @discardableResult open func stopSpeaking(at b: AVSpeechBoundary) -> Bool {
        guard isSpeaking, let u = queue.first else { return false }
        func halt() {
            next?.invalidate()
            (queue, left, waits, isSpeaking, isPaused) = ([], [], nil, false, false)
            RunLoop.main.perform(inModes: [.common]) { [self] in delegate?.speechSynthesizer?(self, didCancel: u) }
        }
        if b == .immediate || isPaused { halt() } else { after(max(0, due - ProcessInfo.processInfo.systemUptime)) { halt() } }
        return true
    }
    private var rest = 0.0, goesOn: (() -> Void)?
    @discardableResult open func pauseSpeaking(at b: AVSpeechBoundary) -> Bool {
        guard isSpeaking, !isPaused, let u = queue.first, let f = waits else { return false }
        func halt(_ r: Double) {
            next?.invalidate()
            (isPaused, rest, goesOn, waits) = (true, r, f, nil)
            RunLoop.main.perform(inModes: [.common]) { [self] in delegate?.speechSynthesizer?(self, didPause: u) }
        }
        let r = max(0, due - ProcessInfo.processInfo.systemUptime)
        if b == .immediate { halt(r) } else { after(r) { halt(0) } }
        return true
    }
    @discardableResult open func continueSpeaking() -> Bool {
        guard isPaused, let u = queue.first, let f = goesOn else { return false }
        (isPaused, goesOn) = (false, nil)
        RunLoop.main.perform(inModes: [.common]) { [self] in delegate?.speechSynthesizer?(self, didContinue: u) }
        after(rest, f)
        return true
    }
    /// Into buffers instead of the air: as long as it would be, with nothing in them, and an empty one at the end
    open func write(_ u: AVSpeechUtterance, toBufferCallback f: @escaping (AVAudioBuffer) -> Void) {
        _noted("what a voice writes is as long as what it says, and silent")
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 22050, channels: 1, interleaved: false)!, n = Int(u.words.reduce(0) { $0 + $1.long } * 22050)
        DispatchQueue.main.async {
            for at in stride(from: 0, to: n, by: 4096) { let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!; b.frameLength = AVAudioFrameCount(min(4096, n - at)); f(b) }
            f(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 0)!)
        }
    }
    open func write(_ u: AVSpeechUtterance, toBufferCallback f: @escaping (AVAudioBuffer) -> Void, toMarkerCallback: @escaping ([AnyObject]) -> Void) { write(u, toBufferCallback: f) }
}
