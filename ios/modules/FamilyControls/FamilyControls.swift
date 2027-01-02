@_exported import Combine
@_exported import Foundation
@_exported import ManagedSettings
@_exported import SwiftUI

// Whether an app may say what a child, or oneself, may use. A simulator has nobody who could allow it.

public enum FamilyControlsError: Int, LocalizedError, Sendable {
    case restricted, unavailable, invalidAccountType, invalidArgument, authorizationConflict, authorizationCanceled, networkError, authenticationMethodUnavailable
    public static var errorDomain: String { "FamilyControls.FamilyControlsError" }
    public var errorCode: Int { rawValue }
}
public enum AuthorizationStatus: Int, Sendable, CustomStringConvertible { case notDetermined, denied, approved; public var description: String { ["Not Determined", "Denied", "Approved"][rawValue] } }
public enum FamilyControlsMember: Int, Sendable { case child, individual }
public final class AuthorizationCenter: ObservableObject, @unchecked Sendable {
    public static let shared = AuthorizationCenter()
    private init() {}
    @Published public private(set) var authorizationStatus = AuthorizationStatus.notDetermined
    public func requestAuthorization(for m: FamilyControlsMember) async throws { throw FamilyControlsError.unavailable }
    public func requestAuthorization(completionHandler f: @escaping (Result<Void, any Error>) -> Void) { f(.failure(FamilyControlsError.unavailable)) }
    public func revokeAuthorization(completionHandler f: @escaping (Result<Void, any Error>) -> Void) { f(.success(())) }
}
public struct FamilyActivitySelection: Codable, Equatable, Sendable {
    public var applicationTokens: Set<ApplicationToken> = [], categoryTokens: Set<ActivityCategoryToken> = [], webDomainTokens: Set<WebDomainToken> = []
    public private(set) var includeEntireCategory = false
    public var applications: Set<Application> { Set(applicationTokens.map { Application(token: $0) }) }
    public var categories: Set<ActivityCategory> { Set(categoryTokens.map { ActivityCategory(token: $0) }) }
    public var webDomains: Set<WebDomain> { Set(webDomainTokens.map { WebDomain(token: $0) }) }
    public init() {}
    public init(includeEntireCategory i: Bool) { includeEntireCategory = i }
}
/// The system's list of all apps, which is empty: there are none
public struct FamilyActivityPicker: View {
    public init(selection: Binding<FamilyActivitySelection>) { _noted("there are no other apps that could be chosen") }
    public init(headerText: String? = nil, footerText: String? = nil, selection: Binding<FamilyActivitySelection>) { self.init(selection: selection) }
    public var body: some View { ContentUnavailableView("No Apps", systemImage: "apps.iphone") }
}
extension View {
    public func familyActivityPicker(isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View { sheet(isPresented: isPresented) { FamilyActivityPicker(selection: selection) } }
    public func familyActivityPicker(headerText: String? = nil, footerText: String? = nil, isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View { sheet(isPresented: isPresented) { FamilyActivityPicker(selection: selection) } }
}
extension Label where Title == Text, Icon == Image {
    public init(_ t: ApplicationToken) { self.init("App", systemImage: "app") }
    public init(_ t: ActivityCategoryToken) { self.init("Category", systemImage: "square.stack.3d.up") }
    public init(_ t: WebDomainToken) { self.init("Website", systemImage: "globe") }
}
