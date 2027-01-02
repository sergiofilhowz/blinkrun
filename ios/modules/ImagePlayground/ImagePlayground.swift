@_exported import CoreGraphics
@_exported import Foundation
@_exported import PencilKit
@_exported import SwiftUI
@_exported import UIKit

// Pictures that Apple's models draw. None of them is here, as on a phone that can't: an app is told that it isn't there before it asks.

public struct ImagePlaygroundConcept: Identifiable, Sendable {
    public let id = UUID(), text: String?
    public static func text(_ s: String) -> Self { Self(text: s) }
    public static func extracted(from s: String, title: String? = nil) -> Self { Self(text: title ?? s) }
    public static func drawing(_ d: PKDrawing) -> Self { Self(text: nil) }
    public static func image(_ i: CGImage) -> Self { Self(text: nil) }
    public static func image(_ u: URL) -> Self? { Self(text: nil) }
}
public struct ImagePlaygroundStyle: Hashable, Codable, Sendable, Identifiable { public let id: String; public static let animation = Self(id: "animation"), illustration = Self(id: "illustration"), sketch = Self(id: "sketch"), externalProvider = Self(id: "externalProvider"); public static let all: [Self] = [.animation, .illustration, .sketch] }
public struct ImagePlaygroundOptions: Sendable { public enum PersonalizationPolicy: Sendable { case automatic, enabled, disabled }; public var personalization = PersonalizationPolicy.automatic; public init() {} }
extension ImagePlaygroundViewController {
    @MainActor public protocol Delegate: AnyObject { func imagePlaygroundViewController(_ c: ImagePlaygroundViewController, didCreateImageAt: URL); func imagePlaygroundViewControllerDidCancel(_ c: ImagePlaygroundViewController) }
}
extension ImagePlaygroundViewController.Delegate { public func imagePlaygroundViewControllerDidCancel(_ c: ImagePlaygroundViewController) {} }
open class ImagePlaygroundViewController: UIViewController {
    public class var isAvailable: Bool { false }
    open weak var delegate: (any Delegate)?
    open var concepts: [ImagePlaygroundConcept] = [], sourceImage: UIImage?, options = ImagePlaygroundOptions(), allowedGenerationStyles = ImagePlaygroundStyle.all, selectedGenerationStyle = ImagePlaygroundStyle.animation
    open override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); unready("Image Playground, which isn't available") }
}
public final class ImageCreator: Sendable {
    public enum Error: LocalizedError, Sendable { case notSupported, unavailable, creationCancelled, faceInImageTooSmall, unsupportedLanguage, unsupportedInputImage, backgroundCreationForbidden, creationFailed, conceptsRequirePersonIdentity }
    public struct CreatedImage: @unchecked Sendable { public let cgImage: CGImage }
    public init() async throws { throw Error.notSupported }
    public var availableStyles: [ImagePlaygroundStyle] { [] }
    public func images(for c: [ImagePlaygroundConcept], style: ImagePlaygroundStyle, limit: Int) -> AsyncThrowingStream<CreatedImage, any Swift.Error> { AsyncThrowingStream { $0.finish(throwing: Error.notSupported) } }
}
extension EnvironmentValues { public var supportsImagePlayground: Bool { false } }
private struct Sheet: ViewModifier {
    @Binding var isShown: Bool
    func body(content: Content) -> some View { content.onChange(of: isShown, initial: true) { if isShown { unready("Image Playground, which isn't available") } } }
}
extension View {
    public func imagePlaygroundSheet(isPresented: Binding<Bool>, concepts: [ImagePlaygroundConcept] = [], sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { modifier(Sheet(isShown: isPresented)) }
    public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { modifier(Sheet(isShown: isPresented)) }
    public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImageURL: URL, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { modifier(Sheet(isShown: isPresented)) }
    public func imagePlaygroundGenerationStyle(_ s: ImagePlaygroundStyle, in all: [ImagePlaygroundStyle] = ImagePlaygroundStyle.all) -> some View { self }
    public func imagePlaygroundPersonalizationPolicy(_ p: ImagePlaygroundOptions.PersonalizationPolicy) -> some View { self }
}
