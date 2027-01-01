import CoreLocation
import Foundation

// Weather comes from Apple's servers, and only to an app that Apple knows. One that it doesn't, as every app on a simulator whose team hasn't
// signed up for it, is told an error, and so is every app here; the console says why. What a forecast is made of is all here.

public enum WeatherError: Error, LocalizedError, Hashable, Sendable {
    case permissionDenied, unknown
    public var errorDescription: String? { self == .permissionDenied ? "The app doesn’t have permission to access the weather." : "An unknown error occurred." }
}
public enum WeatherCondition: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible {
    case blizzard, blowingDust, blowingSnow, breezy, clear, cloudy, drizzle, flurries, foggy, freezingDrizzle, freezingRain, frigid, hail, haze, heavyRain, heavySnow, hot, hurricane, isolatedThunderstorms, mostlyClear, mostlyCloudy, partlyCloudy, rain, scatteredThunderstorms, sleet, smoky, snow, strongStorms, sunFlurries, sunShowers, thunderstorms, tropicalStorm, windy, wintryMix
    public var description: String {
        switch self {
        case .foggy: "Fog"
        case .smoky: "Smoke"
        default: rawValue.reduce(into: "") { s, c in if s.isEmpty { s = c.uppercased() } else { if c.isUppercase { s += " " }; s.append(c) } }
        }
    }
    public var accessibilityDescription: String { description }
}
public enum MoonPhase: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible {
    case new, waxingCrescent, firstQuarter, waxingGibbous, full, waningGibbous, lastQuarter, waningCrescent
    public var symbolName: String { switch self { case .new: "moonphase.new.moon"; case .waxingCrescent: "moonphase.waxing.crescent"; case .firstQuarter: "moonphase.first.quarter"; case .waxingGibbous: "moonphase.waxing.gibbous"; case .full: "moonphase.full.moon"; case .waningGibbous: "moonphase.waning.gibbous"; case .lastQuarter: "moonphase.last.quarter"; case .waningCrescent: "moonphase.waning.crescent" } }
    public var description: String { switch self { case .new: "New"; case .waxingCrescent: "Waxing Crescent"; case .firstQuarter: "First Quarter"; case .waxingGibbous: "Waxing Gibbous"; case .full: "Full"; case .waningGibbous: "Waning Gibbous"; case .lastQuarter: "Last Quarter"; case .waningCrescent: "Waning Crescent" } }
    public var accessibilityDescription: String { description }
}
public enum PressureTrend: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible { case rising, falling, steady; public var description: String { rawValue.capitalized }; public var accessibilityDescription: String { description } }
public enum Precipitation: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible { case none, hail, mixed, rain, sleet, snow; public var description: String { self == .mixed ? "Mixed Precipitation" : rawValue.capitalized }; public var accessibilityDescription: String { description } }
public enum WeatherSeverity: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible { case minor, moderate, severe, extreme, unknown; public var description: String { rawValue.capitalized }; public var accessibilityDescription: String { description } }
public struct UVIndex: Codable, Hashable, Sendable {
    public enum ExposureCategory: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible, Comparable {
        case low, moderate, high, veryHigh, extreme
        public var rangeValue: ClosedRange<Int> { switch self { case .low: 0...2; case .moderate: 3...5; case .high: 6...7; case .veryHigh: 8...10; case .extreme: 11...Int.max } }
        public static func < (a: Self, b: Self) -> Bool { a.rangeValue.lowerBound < b.rangeValue.lowerBound }
        public var description: String { self == .veryHigh ? "Very High" : rawValue.capitalized }
        public var accessibilityDescription: String { description }
    }
    public var value: Int, category: ExposureCategory
}
public struct Wind: Codable, Hashable, Sendable {
    public enum CompassDirection: String, CaseIterable, Codable, Hashable, Sendable, CustomStringConvertible {
        case north, northNortheast, northeast, eastNortheast, east, eastSoutheast, southeast, southSoutheast, south, southSouthwest, southwest, westSouthwest, west, westNorthwest, northwest, northNorthwest
        public var abbreviation: String { ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"][Self.allCases.firstIndex(of: self)!] }
        public var description: String { ["North", "North Northeast", "Northeast", "East Northeast", "East", "East Southeast", "Southeast", "South Southeast", "South", "South Southwest", "Southwest", "West Southwest", "West", "West Northwest", "Northwest", "North Northwest"][Self.allCases.firstIndex(of: self)!] }
        public var accessibilityDescription: String { description }
    }
    public var compassDirection: CompassDirection, direction: Measurement<UnitAngle>, speed: Measurement<UnitSpeed>, gust: Measurement<UnitSpeed>?
}
public struct WeatherMetadata: Codable, Hashable, Sendable { public var date: Date, expirationDate: Date, latitude: Double, longitude: Double; public var location: CLLocation { CLLocation(latitude: latitude, longitude: longitude) } }
public struct SnowfallAmount: Codable, Hashable, Sendable { public var amount: Measurement<UnitLength>, amountLiquidEquivalent: Measurement<UnitLength>, minimum: Measurement<UnitLength>, maximum: Measurement<UnitLength> }
public struct PrecipitationAmountByType: Codable, Hashable, Sendable { public var hail: Measurement<UnitLength>, mixed: Measurement<UnitLength>, rainfall: Measurement<UnitLength>, sleet: Measurement<UnitLength>, precipitation: Measurement<UnitLength>, snowfallAmount: SnowfallAmount }
public struct CloudCoverByAltitude: Codable, Hashable, Sendable { public var low: Double, medium: Double, high: Double }
public struct CurrentWeather: Codable, Hashable, Sendable {
    public var date: Date, cloudCover: Double, cloudCoverByAltitude: CloudCoverByAltitude, condition: WeatherCondition, symbolName: String, dewPoint: Measurement<UnitTemperature>, humidity: Double, pressure: Measurement<UnitPressure>, pressureTrend: PressureTrend, isDaylight: Bool
    public var temperature: Measurement<UnitTemperature>, apparentTemperature: Measurement<UnitTemperature>, precipitationIntensity: Measurement<UnitSpeed>, uvIndex: UVIndex, visibility: Measurement<UnitLength>, wind: Wind, metadata: WeatherMetadata
}
public struct HourWeather: Codable, Hashable, Sendable {
    public var date: Date, cloudCover: Double, cloudCoverByAltitude: CloudCoverByAltitude, condition: WeatherCondition, symbolName: String, dewPoint: Measurement<UnitTemperature>, humidity: Double, isDaylight: Bool, precipitation: Precipitation, precipitationChance: Double, precipitationAmount: Measurement<UnitLength>, snowfallAmount: Measurement<UnitLength>
    public var pressure: Measurement<UnitPressure>, pressureTrend: PressureTrend, temperature: Measurement<UnitTemperature>, apparentTemperature: Measurement<UnitTemperature>, uvIndex: UVIndex, visibility: Measurement<UnitLength>, wind: Wind
}
public struct SunEvents: Codable, Hashable, Sendable { public var astronomicalDawn: Date?, nauticalDawn: Date?, civilDawn: Date?, sunrise: Date?, solarNoon: Date?, sunset: Date?, civilDusk: Date?, nauticalDusk: Date?, astronomicalDusk: Date?, solarMidnight: Date? }
public struct MoonEvents: Codable, Hashable, Sendable { public var phase: MoonPhase, moonrise: Date?, moonset: Date? }
public struct DayPartForecast: Codable, Hashable, Sendable { public var cloudCover: Double, condition: WeatherCondition, highTemperature: Measurement<UnitTemperature>, lowTemperature: Measurement<UnitTemperature>, precipitation: Precipitation, precipitationChance: Double, precipitationAmountByType: PrecipitationAmountByType, maximumHumidity: Double, minimumHumidity: Double, wind: Wind }
public struct DayWeather: Codable, Hashable, Sendable {
    public var date: Date, condition: WeatherCondition, symbolName: String, highTemperature: Measurement<UnitTemperature>, highTemperatureTime: Date?, lowTemperature: Measurement<UnitTemperature>, lowTemperatureTime: Date?, maximumHumidity: Double, minimumHumidity: Double
    public var precipitation: Precipitation, precipitationChance: Double, precipitationAmount: Measurement<UnitLength>, rainfallAmount: Measurement<UnitLength>, snowfallAmount: Measurement<UnitLength>, precipitationAmountByType: PrecipitationAmountByType, sun: SunEvents, moon: MoonEvents, uvIndex: UVIndex, wind: Wind, highWindSpeed: Measurement<UnitSpeed>?, daytimeForecast: DayPartForecast, overnightForecast: DayPartForecast, restOfDayForecast: DayPartForecast?
}
public struct MinuteWeather: Codable, Hashable, Sendable { public var date: Date, precipitation: Precipitation, precipitationChance: Double, precipitationIntensity: Measurement<UnitSpeed> }
public struct Forecast<Element: Decodable & Encodable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable {
    public var forecast: [Element], metadata: WeatherMetadata
    public var startIndex: Int { forecast.startIndex }
    public var endIndex: Int { forecast.endIndex }
    public subscript(_ i: Int) -> Element { forecast[i] }
}
extension Forecast where Element == MinuteWeather { public var summary: String { "" } }
public struct WeatherAlert: Codable, Hashable, Sendable { public var detailsURL: URL, source: String, summary: String, region: String?, severity: WeatherSeverity, metadata: WeatherMetadata }
public struct WeatherAvailability: Codable, Hashable, Sendable { public enum AvailabilityKind: String, Codable, Hashable, Sendable { case available, temporarilyUnavailable, unsupported, unknown }; public var minuteAvailability: AvailabilityKind, alertAvailability: AvailabilityKind }
public struct Weather: Codable, Equatable, Sendable { public var currentWeather: CurrentWeather, minuteForecast: Forecast<MinuteWeather>?, hourlyForecast: Forecast<HourWeather>, dailyForecast: Forecast<DayWeather>, weatherAlerts: [WeatherAlert]?, availability: WeatherAvailability }
public struct WeatherAttribution: Codable, Hashable, Sendable { public var serviceName: String, legalPageURL: URL, squareMarkURL: URL, combinedMarkDarkURL: URL, combinedMarkLightURL: URL, legalAttributionText: String }
/// One part of what can be asked for
public struct WeatherQuery<T: Sendable>: Sendable {
    public static var current: WeatherQuery<CurrentWeather> { WeatherQuery<CurrentWeather>() }
    public static var minute: WeatherQuery<Forecast<MinuteWeather>?> { WeatherQuery<Forecast<MinuteWeather>?>() }
    public static var hourly: WeatherQuery<Forecast<HourWeather>> { WeatherQuery<Forecast<HourWeather>>() }
    public static func hourly(startDate: Date, endDate: Date) -> WeatherQuery<Forecast<HourWeather>> { WeatherQuery<Forecast<HourWeather>>() }
    public static var daily: WeatherQuery<Forecast<DayWeather>> { WeatherQuery<Forecast<DayWeather>>() }
    public static func daily(startDate: Date, endDate: Date) -> WeatherQuery<Forecast<DayWeather>> { WeatherQuery<Forecast<DayWeather>>() }
    public static var alerts: WeatherQuery<[WeatherAlert]?> { WeatherQuery<[WeatherAlert]?>() }
    public static var availability: WeatherQuery<WeatherAvailability> { WeatherQuery<WeatherAvailability>() }
}
public final class WeatherService: Sendable {
    public static let shared = WeatherService()
    public convenience init() { self.init(own: ()) }
    private init(own: Void) {}
    private func none<T>() async throws -> T {
        _noted("weather comes from Apple's servers, and only to apps that Apple knows: WeatherKit answers with an error, as to an app that it doesn't")
        await Task.yield()
        throw WeatherError.permissionDenied
    }
    public var attribution: WeatherAttribution { get async throws { try await none() } }
    public func weather(for l: CLLocation) async throws -> Weather { try await none() }
    public func weather<A>(for l: CLLocation, including a: WeatherQuery<A>) async throws -> A { try await none() }
    public func weather<A, B>(for l: CLLocation, including a: WeatherQuery<A>, _ b: WeatherQuery<B>) async throws -> (A, B) { try await none() }
    public func weather<A, B, C>(for l: CLLocation, including a: WeatherQuery<A>, _ b: WeatherQuery<B>, _ c: WeatherQuery<C>) async throws -> (A, B, C) { try await none() }
    public func weather<A, B, C, D>(for l: CLLocation, including a: WeatherQuery<A>, _ b: WeatherQuery<B>, _ c: WeatherQuery<C>, _ d: WeatherQuery<D>) async throws -> (A, B, C, D) { try await none() }
    public func weather<A, B, C, D, E>(for l: CLLocation, including a: WeatherQuery<A>, _ b: WeatherQuery<B>, _ c: WeatherQuery<C>, _ d: WeatherQuery<D>, _ e: WeatherQuery<E>) async throws -> (A, B, C, D, E) { try await none() }
}
