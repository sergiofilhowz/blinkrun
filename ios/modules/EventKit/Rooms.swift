import Foundation

// What an extension offers for meetings by video. Only the Calendar app asks it; a test can too.

public typealias EKVirtualConferenceRoomTypeIdentifier = String
public final class EKVirtualConferenceURLDescriptor: NSObject, @unchecked Sendable {
    public let title: String?, url: URL
    public init(title t: String?, url u: URL) { (title, url) = (t, u) }
    public convenience init(title: String?, URL u: URL) { self.init(title: title, url: u) }
}
public final class EKVirtualConferenceDescriptor: NSObject, @unchecked Sendable {
    public let title: String?, urlDescriptors: [EKVirtualConferenceURLDescriptor], conferenceDetails: String?
    public init(title t: String?, urlDescriptors u: [EKVirtualConferenceURLDescriptor], conferenceDetails d: String?) { (title, urlDescriptors, conferenceDetails) = (t, u, d) }
    public convenience init(title: String?, URLDescriptors u: [EKVirtualConferenceURLDescriptor], conferenceDetails: String?) { self.init(title: title, urlDescriptors: u, conferenceDetails: conferenceDetails) }
}
public final class EKVirtualConferenceRoomTypeDescriptor: NSObject, @unchecked Sendable {
    public let title: String, identifier: EKVirtualConferenceRoomTypeIdentifier
    public init(title t: String, identifier i: EKVirtualConferenceRoomTypeIdentifier) { (title, identifier) = (t, i) }
}
open class EKVirtualConferenceProvider: NSObject {
    public override init() {}
    open func fetchAvailableRoomTypes(completionHandler: @escaping @Sendable ([EKVirtualConferenceRoomTypeDescriptor]?, (any Error)?) -> Void) { completionHandler(nil, nil) }
    open func fetchVirtualConference(identifier: EKVirtualConferenceRoomTypeIdentifier, completionHandler: @escaping @Sendable (EKVirtualConferenceDescriptor?, (any Error)?) -> Void) { completionHandler(nil, nil) }
    open func fetchAvailableRoomTypes() async throws -> [EKVirtualConferenceRoomTypeDescriptor] { try await withCheckedThrowingContinuation { c in fetchAvailableRoomTypes { all, e in if let e { c.resume(throwing: e) } else { c.resume(returning: all ?? []) } } } }
    open func fetchVirtualConference(identifier i: EKVirtualConferenceRoomTypeIdentifier) async throws -> EKVirtualConferenceDescriptor { try await withCheckedThrowingContinuation { c in fetchVirtualConference(identifier: i) { d, e in if let d { c.resume(returning: d) } else { c.resume(throwing: e ?? EKError(.internalFailure)) } } } }
}
