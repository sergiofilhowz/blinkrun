@_exported import Foundation
@_exported import HealthKit
@_exported import SwiftUI

// Plans of workouts that a watch leads through. Plans can be made and written down; there is no watch that would take one.

public enum WorkoutGoal: Hashable, Codable, Sendable {
    case open, distance(Double, UnitLength), time(Double, UnitDuration), energy(Double, UnitEnergy)
    private enum CodingKeys: CodingKey { case kind, amount, unit }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: CodingKeys.self), a = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 0; switch try c.decode(String.self, forKey: .kind) { case "distance": self = .distance(a, .meters); case "time": self = .time(a, .seconds); case "energy": self = .energy(a, .joules); default: self = .open } }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); switch self { case .open: try c.encode("open", forKey: .kind); case .distance(let a, let u): try c.encode("distance", forKey: .kind); try c.encode(Measurement(value: a, unit: u).converted(to: .meters).value, forKey: .amount); case .time(let a, let u): try c.encode("time", forKey: .kind); try c.encode(Measurement(value: a, unit: u).converted(to: .seconds).value, forKey: .amount); case .energy(let a, let u): try c.encode("energy", forKey: .kind); try c.encode(Measurement(value: a, unit: u).converted(to: .joules).value, forKey: .amount) } }
}
public protocol WorkoutAlert: Hashable, Sendable {}
public enum WorkoutAlertMetric: Hashable, Codable, Sendable { case current, average }
public struct HeartRateRangeAlert: WorkoutAlert { public let target: ClosedRange<Measurement<UnitFrequency>>; public init(target t: ClosedRange<Measurement<UnitFrequency>>) { target = t } }
public struct HeartRateZoneAlert: WorkoutAlert { public let zone: Int; public init(zone z: Int) { zone = z } }
public struct SpeedThresholdAlert: WorkoutAlert { public let target: Measurement<UnitSpeed>, metric: WorkoutAlertMetric; public init(target t: Measurement<UnitSpeed>, metric m: WorkoutAlertMetric) { (target, metric) = (t, m) } }
public struct SpeedRangeAlert: WorkoutAlert { public let target: ClosedRange<Measurement<UnitSpeed>>, metric: WorkoutAlertMetric; public init(target t: ClosedRange<Measurement<UnitSpeed>>, metric m: WorkoutAlertMetric) { (target, metric) = (t, m) } }
public struct WorkoutStep: Sendable { public var goal: WorkoutGoal, alert: (any WorkoutAlert)?, displayName: String?; public init(goal g: WorkoutGoal = .open, alert a: (any WorkoutAlert)? = nil, displayName n: String? = nil) { (goal, alert, displayName) = (g, a, n) } }
public struct IntervalStep: Sendable { public enum Purpose: Hashable, Codable, Sendable { case work, recovery }; public var purpose: Purpose, step: WorkoutStep; public init(_ p: Purpose, step s: WorkoutStep = .init()) { (purpose, step) = (p, s) }; public init(_ p: Purpose, goal g: WorkoutGoal = .open, alert a: (any WorkoutAlert)? = nil) { self.init(p, step: WorkoutStep(goal: g, alert: a)) } }
public struct IntervalBlock: Sendable { public var steps: [IntervalStep], iterations: Int; public init(steps s: [IntervalStep] = [], iterations i: Int = 1) { (steps, iterations) = (s, i) } }
public struct CustomWorkout: Sendable { public var activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, displayName: String?, warmup: WorkoutStep?, blocks: [IntervalBlock], cooldown: WorkoutStep?; public init(activity a: HKWorkoutActivityType, location l: HKWorkoutSessionLocationType = .unknown, displayName n: String? = nil, warmup w: WorkoutStep? = nil, blocks b: [IntervalBlock] = [], cooldown c: WorkoutStep? = nil) { (activity, location, displayName, warmup, blocks, cooldown) = (a, l, n, w, b, c) }; public static func supportsActivity(_ a: HKWorkoutActivityType) -> Bool { true } }
public struct SingleGoalWorkout: Sendable { public var activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, goal: WorkoutGoal; public init(activity a: HKWorkoutActivityType, location l: HKWorkoutSessionLocationType = .unknown, goal g: WorkoutGoal) { (activity, location, goal) = (a, l, g) } }
public struct PacerWorkout: Sendable { public var activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, distance: Measurement<UnitLength>, time: Measurement<UnitDuration>; public init(activity a: HKWorkoutActivityType, location l: HKWorkoutSessionLocationType = .unknown, distance d: Measurement<UnitLength>, time t: Measurement<UnitDuration>) { (activity, location, distance, time) = (a, l, d, t) } }
public struct WorkoutPlan: Identifiable, Sendable { public enum Workout: Sendable { case custom(CustomWorkout), goal(SingleGoalWorkout), pacer(PacerWorkout) }; public let workout: Workout, id: UUID; public init(_ w: Workout, id i: UUID = UUID()) { (workout, id) = (w, i) }; public var dataRepresentation: Data { get throws { unready("a plan of a workout as a file") } } }
public struct ScheduledWorkoutPlan: Sendable { public var plan: WorkoutPlan, date: DateComponents; public init(_ p: WorkoutPlan, date d: DateComponents) { (plan, date) = (p, d) }; public var complete: Bool { false } }
public final class WorkoutScheduler: @unchecked Sendable {
    public enum AuthorizationState: Sendable { case notDetermined, restricted, denied, authorized }
    public static let shared = WorkoutScheduler()
    public static var isSupported: Bool { false }
    public static var maxAllowedScheduledWorkoutCount: Int { 50 }
    public var authorizationState: AuthorizationState { get async { .notDetermined } }
    public func requestAuthorization() async -> AuthorizationState { .notDetermined }
    public var scheduledWorkouts: [ScheduledWorkoutPlan] { get async { [] } }
    public func schedule(_ p: WorkoutPlan, at d: DateComponents) async { _noted("a plan of a workout, which no watch takes") }
    public func remove(_ p: WorkoutPlan, at d: DateComponents) async {}
    public func removeAllWorkouts() async {}
}
extension View { public func workoutPreview(_ p: WorkoutPlan, isPresented: Binding<Bool>) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { if isPresented.wrappedValue { unready("the page that shows a plan of a workout") } } } }
