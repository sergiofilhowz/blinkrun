import ARKit
import Foundation
import simd
@_spi(Modules) import UIKit

// A room that is measured by a phone with a laser. A simulator has none, as Apple's: it says that it can't, and what was measured elsewhere can still be read and written.

public final class RoomCaptureSession {
    public static var isSupported: Bool { false }
    public struct Configuration: Equatable, Sendable { public var isCoachingEnabled = true; public init() {} }
    public enum CaptureError: Error, Equatable, LocalizedError, Sendable {
        case exceedSceneSizeLimit, worldTrackingFailure, invalidARConfiguration, invalidRoomLocation, deviceTooHot, deviceNotSupported, internalError
        public var errorDescription: String? { self == .deviceNotSupported ? "Device not supported" : "\(self)" }
    }
    public enum Instruction: Hashable, Codable, Sendable { case moveCloseToWall, moveAwayFromWall, slowDown, turnOnLight, normal, lowTexture }
    public weak var delegate: (any RoomCaptureSessionDelegate)?
    public let arSession: ARSession
    public init() { arSession = ARSession() }
    public init(arSession a: ARSession) { arSession = a }
    public func run(configuration: Configuration) { DispatchQueue.main.async { [weak self] in guard let self else { return }; delegate?.captureSession(self, didEndWith: CapturedRoomData(), error: CaptureError.deviceNotSupported) } }
    public func stop(pauseARSession: Bool = true) {}
}
public protocol RoomCaptureSessionDelegate: AnyObject {
    func captureSession(_ session: RoomCaptureSession, didUpdate room: CapturedRoom)
    func captureSession(_ session: RoomCaptureSession, didAdd room: CapturedRoom)
    func captureSession(_ session: RoomCaptureSession, didChange room: CapturedRoom)
    func captureSession(_ session: RoomCaptureSession, didRemove room: CapturedRoom)
    func captureSession(_ session: RoomCaptureSession, didProvide instruction: RoomCaptureSession.Instruction)
    func captureSession(_ session: RoomCaptureSession, didStartWith configuration: RoomCaptureSession.Configuration)
    func captureSession(_ session: RoomCaptureSession, didEndWith data: CapturedRoomData, error: (any Error)?)
}
extension RoomCaptureSessionDelegate {
    public func captureSession(_ session: RoomCaptureSession, didUpdate room: CapturedRoom) {}
    public func captureSession(_ session: RoomCaptureSession, didAdd room: CapturedRoom) {}
    public func captureSession(_ session: RoomCaptureSession, didChange room: CapturedRoom) {}
    public func captureSession(_ session: RoomCaptureSession, didRemove room: CapturedRoom) {}
    public func captureSession(_ session: RoomCaptureSession, didProvide instruction: RoomCaptureSession.Instruction) {}
    public func captureSession(_ session: RoomCaptureSession, didStartWith configuration: RoomCaptureSession.Configuration) {}
    public func captureSession(_ session: RoomCaptureSession, didEndWith data: CapturedRoomData, error: (any Error)?) {}
}

@objc public protocol RoomCaptureViewDelegate: NSObjectProtocol, NSCoding {
    @objc optional func captureView(shouldPresent roomDataForProcessing: Any, error: (any Error)?) -> Bool
    @objc optional func captureView(didPresent processedResult: Any, error: (any Error)?)
}
@MainActor @preconcurrency open class RoomCaptureView: UIView {
    public let captureSession: RoomCaptureSession!
    public weak var delegate: (any RoomCaptureViewDelegate)?
    public var isModelEnabled = true
    public override init(frame: CGRect) { captureSession = RoomCaptureSession(); super.init(frame: frame); backgroundColor = .black }
    public init(frame: CGRect, arSession: ARSession? = nil) { captureSession = arSession.map { RoomCaptureSession(arSession: $0) } ?? RoomCaptureSession(); super.init(frame: frame); backgroundColor = .black }
    public required init?(coder: NSCoder) { captureSession = RoomCaptureSession(); super.init(coder: coder) }
}

public struct CapturedRoomData: Codable, Sendable { var keyframes: [Int] = []; public init() {} }
public final class RoomBuilder: Sendable {
    public struct ConfigurationOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let beautifyObjects = Self(rawValue: 1) }
    public init(options: ConfigurationOptions) {}
    public func capturedRoom(from data: CapturedRoomData) async throws -> CapturedRoom { throw RoomCaptureSession.CaptureError.deviceNotSupported }
}

public struct CapturedRoom: Codable, Sendable {
    public enum Confidence: Hashable, Codable, CaseIterable, Sendable { case low, medium, high }
    public struct Surface: Codable, Identifiable, Sendable {
        public enum Category: Hashable, Codable, Sendable { case wall, opening, window, floor, door(isOpen: Bool) }
        public enum Edge: Hashable, Codable, CaseIterable, Sendable { case top, bottom, left, right }
        public struct Curve: Codable, Sendable { public let startAngle: Measurement<UnitAngle>, endAngle: Measurement<UnitAngle>, center: simd_float2, radius: Float }
        public let identifier: UUID, category: Category, confidence: Confidence, dimensions: simd_float3, transform: simd_float4x4, curve: Curve?, completedEdges: Set<Edge>, polygonCorners: [simd_float3], parentIdentifier: UUID?, story: Int
        public var id: UUID { identifier }
    }
    public struct Object: Codable, Identifiable, Sendable {
        public enum Category: String, Hashable, Codable, CaseIterable, Sendable { case storage, refrigerator, stove, bed, sink, washerDryer, toilet, bathtub, oven, dishwasher, table, sofa, chair, fireplace, television, stairs }
        public let identifier: UUID, category: Category, confidence: Confidence, dimensions: simd_float3, transform: simd_float4x4, parentIdentifier: UUID?, story: Int
        public var id: UUID { identifier }
    }
    public struct Section: Codable, Sendable { public enum Label: String, Hashable, Codable, CaseIterable, Sendable { case livingRoom, bedroom, bathroom, kitchen, diningRoom, unidentified }; public let label: Label, center: simd_float3, story: Int }
    public struct USDExportOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let parametric = Self(rawValue: 1), mesh = Self(rawValue: 2), model = Self(rawValue: 4) }
    public let identifier: UUID, walls: [Surface], doors: [Surface], windows: [Surface], openings: [Surface], floors: [Surface], objects: [Object], sections: [Section], story: Int, version: Int
    public func export(to url: URL, metadataURL: URL? = nil, modelProvider: ModelProvider? = nil, exportOptions: USDExportOptions = .mesh) throws { unready("a measured room as a .usdz file") }
    public struct ModelProvider: Sendable { public init() {} }
}
public struct CapturedStructure: Codable, Sendable {
    public let identifier: UUID, rooms: [CapturedRoom], walls: [CapturedRoom.Surface], doors: [CapturedRoom.Surface], windows: [CapturedRoom.Surface], openings: [CapturedRoom.Surface], floors: [CapturedRoom.Surface], objects: [CapturedRoom.Object], sections: [CapturedRoom.Section], version: Int
    public func export(to url: URL, metadataURL: URL? = nil, modelProvider: CapturedRoom.ModelProvider? = nil, exportOptions: CapturedRoom.USDExportOptions = .mesh) throws { unready("a measured house as a .usdz file") }
}
public final class StructureBuilder: Sendable {
    public typealias ConfigurationOptions = RoomBuilder.ConfigurationOptions
    public enum BuildError: Error, Sendable { case insufficientInput, invalidRoomLocation, exceedSceneSizeLimit, deviceNotSupported }
    public init(options: ConfigurationOptions) {}
    public func capturedStructure(from rooms: [CapturedRoom]) async throws -> CapturedStructure { throw rooms.isEmpty ? BuildError.insufficientInput : .deviceNotSupported }
}
// Matrices of simd aren't Codable by themselves: each of its four columns in turn
extension simd_float4x4: @retroactive Codable {
    public init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); self.init(try c.decode(SIMD4<Float>.self), try c.decode(SIMD4<Float>.self), try c.decode(SIMD4<Float>.self), try c.decode(SIMD4<Float>.self)) }
    public func encode(to e: any Encoder) throws { var c = e.unkeyedContainer(); for v in [columns.0, columns.1, columns.2, columns.3] { try c.encode(v) } }
}
