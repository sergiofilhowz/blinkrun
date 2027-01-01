import XCTest

/// Time zones by the newest of IANA's tables, and what each is called.
final class ZoneTests: XCTestCase {
    func said(_ pattern: String, _ zone: String, _ date: String, _ locale: String = "en_US") -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: locale); f.timeZone = TimeZone(identifier: zone); f.dateFormat = pattern
        return f.string(from: ISO8601DateFormatter().date(from: date)!)
    }

    func testListed() {
        let all = TimeZone.knownTimeZoneIdentifiers
        XCTAssertEqual(all.count, 443)
        XCTAssertTrue(all.contains("America/Coyhaique") && all.contains("Europe/Kyiv"))
        // Old names are zones, though nobody lists them.
        XCTAssertFalse(all.contains("US/Pacific"))
        XCTAssertEqual(TimeZone(identifier: "US/Pacific")?.identifier, "US/Pacific")
        XCTAssertNil(TimeZone(identifier: "Europe/Nowhere"))
        XCTAssertEqual(TimeZone(identifier: "GMT+0530")?.secondsFromGMT(), 19800)
        XCTAssertEqual(TimeZone(identifier: "UTC+3")?.secondsFromGMT(), 10800)
    }

    func testClocks() {
        func at(_ zone: String, _ date: String) -> Int { TimeZone(identifier: zone)!.secondsFromGMT(for: ISO8601DateFormatter().date(from: date)!) }
        XCTAssertEqual(at("America/Sao_Paulo", "2018-12-01T12:00:00Z"), -7200)
        XCTAssertEqual(at("America/Sao_Paulo", "2030-12-01T12:00:00Z"), -10800)
        XCTAssertEqual(at("Europe/Lisbon", "1995-01-01T12:00:00Z"), 3600)
        XCTAssertEqual(at("Africa/Monrovia", "1960-01-01T12:00:00Z"), -2670)
        XCTAssertEqual(at("Australia/Lord_Howe", "2040-01-01T12:00:00Z"), 39600)
        // Ireland's winter is the time it goes by, and its summer is the one that is called so.
        let dublin = TimeZone(identifier: "Europe/Dublin")!, july = ISO8601DateFormatter().date(from: "2030-07-01T12:00:00Z")!
        XCTAssertTrue(dublin.isDaylightSavingTime(for: july))
        XCTAssertEqual(dublin.daylightSavingTimeOffset(for: july), 3600)
    }

    func testNames() {
        XCTAssertEqual(said("zzzz|z|vvvv|v|VVVV|VVV", "America/Phoenix", "2026-07-01T12:00:00Z"), "Mountain Standard Time|MST|Mountain Standard Time|MST|Phoenix Time|Phoenix")
        XCTAssertEqual(said("zzzz|z|vvvv|v|VVVV|VVV", "Asia/Kolkata", "2026-07-01T12:00:00Z"), "India Standard Time|GMT+5:30|India Standard Time|India Time|India Time|Kolkata")
        XCTAssertEqual(said("zzzz|z|vvvv|v|VVVV|VVV", "Europe/London", "2026-07-01T12:00:00Z", "pt_BR"), "Horário de Verão Britânico|GMT+1|Horário Reino Unido|Horário Reino Unido|Horário Reino Unido|Londres")
        XCTAssertEqual(said("zzzz|z|vvvv|v|VVVV|VVV", "America/Sao_Paulo", "2026-07-01T12:00:00Z", "pt_BR"), "Horário Padrão de Brasília|BRT|Horário Padrão de Brasília|BRT|Horário São Paulo|São Paulo")
        XCTAssertEqual(said("zzzz|z|vvvv|v|VVVV|VVV", "GMT", "2026-07-01T12:00:00Z"), "Greenwich Mean Time|GMT|Greenwich Mean Time|GMT|GMT+00:00|Unknown Location")
    }
}
