import Foundation

// What UIKit tells of VoiceOver and its like, as messages that have a type. How they are made is in Messages.swift.

extension UIAccessibility {
    public struct SwitchControlStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { switchControlStatusDidChangeNotification } }
    public struct ElementFocusedMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIAccessibility
        public var element: AnyObject?
        public init(element: AnyObject?) { self.element = element }
        public static var name: Foundation.Notification.Name { elementFocusedNotification }
        public static func makeMessage(_ n: Foundation.Notification) -> Self? { Self(element: n.userInfo?[focusedElementUserInfoKey].map { $0 as AnyObject }) }
        public static func makeNotification(_ m: Self) -> Foundation.Notification { Foundation.Notification(name: name, userInfo: m.element.map { [focusedElementUserInfoKey: $0] }) }
    }
    public struct ReduceTransparencyStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { reduceTransparencyStatusDidChangeNotification } }
    public struct AnnouncementDidFinishMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UIAccessibility
        public var announcement: String, wasSuccessful: Bool
        public init(announcement: String, wasSuccessful: Bool) { (self.announcement, self.wasSuccessful) = (announcement, wasSuccessful) }
        public static var name: Foundation.Notification.Name { announcementDidFinishNotification }
        public static func makeMessage(_ n: Foundation.Notification) -> Self? {
            guard let s = n.userInfo?[announcementStringValueUserInfoKey] as? String, let done = n.userInfo?[announcementWasSuccessfulUserInfoKey] as? Bool else { return nil }
            return Self(announcement: s, wasSuccessful: done)
        }
        public static func makeNotification(_ m: Self) -> Foundation.Notification { Foundation.Notification(name: name, userInfo: [announcementStringValueUserInfoKey: m.announcement, announcementWasSuccessfulUserInfoKey: m.wasSuccessful]) }
    }
    public struct BoldTextStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { boldTextStatusDidChangeNotification } }
    public struct ClosedCaptioningStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { closedCaptioningStatusDidChangeNotification } }
    public struct DarkerSystemColorsStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { darkerSystemColorsStatusDidChangeNotification } }
    public struct GrayscaleStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { grayscaleStatusDidChangeNotification } }
    public struct InvertColorsStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { invertColorsStatusDidChangeNotification } }
    public struct AssistiveTouchStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { assistiveTouchStatusDidChangeNotification } }
    public struct GuidedAccessStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { guidedAccessStatusDidChangeNotification } }
    public struct MonoAudioStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { monoAudioStatusDidChangeNotification } }
    public struct SpeakScreenStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { speakScreenStatusDidChangeNotification } }
    public struct SpeakSelectionStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { speakSelectionStatusDidChangeNotification } }
    public struct HearingDevicePairedEarDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { hearingDevicePairedEarDidChangeNotification } }
    public struct ReduceMotionStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { reduceMotionStatusDidChangeNotification } }
    public struct ShakeToUndoDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { shakeToUndoDidChangeNotification } }
    public struct VoiceOverStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { voiceOverStatusDidChangeNotification } }
    public struct ButtonShapesEnabledStatusDidChangeMessage: Bare { public typealias Subject = UIAccessibility; public init() {}; public static var name: Foundation.Notification.Name { buttonShapesEnabledStatusDidChangeNotification } }
}

extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SwitchControlStatusDidChangeMessage> { public static var switchControlStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ElementFocusedMessage> { public static var elementFocused: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ReduceTransparencyStatusDidChangeMessage> { public static var reduceTransparencyStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.AnnouncementDidFinishMessage> { public static var announcementDidFinish: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.BoldTextStatusDidChangeMessage> { public static var boldTextStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ClosedCaptioningStatusDidChangeMessage> { public static var closedCaptioningStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.DarkerSystemColorsStatusDidChangeMessage> { public static var darkerSystemColorsStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.GrayscaleStatusDidChangeMessage> { public static var grayscaleStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.InvertColorsStatusDidChangeMessage> { public static var invertColorsStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.AssistiveTouchStatusDidChangeMessage> { public static var assistiveTouchStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.GuidedAccessStatusDidChangeMessage> { public static var guidedAccessStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.MonoAudioStatusDidChangeMessage> { public static var monoAudioStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SpeakScreenStatusDidChangeMessage> { public static var speakScreenStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.SpeakSelectionStatusDidChangeMessage> { public static var speakSelectionStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.HearingDevicePairedEarDidChangeMessage> { public static var hearingDevicePairedEarDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ReduceMotionStatusDidChangeMessage> { public static var reduceMotionStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ShakeToUndoDidChangeMessage> { public static var shakeToUndoDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.VoiceOverStatusDidChangeMessage> { public static var voiceOverStatusDidChange: Self { Self() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIAccessibility.ButtonShapesEnabledStatusDidChangeMessage> { public static var buttonShapesEnabledStatusDidChange: Self { Self() } }
