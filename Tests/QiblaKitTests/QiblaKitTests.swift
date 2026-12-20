import XCTest
@testable import QiblaKit

final class QiblaTests: XCTestCase {
    func testDirectionFromKnownCities() {
        XCTAssertEqual(Qibla.direction(from: Coordinates(latitude: 48.8566, longitude: 2.3522)), 119.16, accuracy: 0.05)   // Paris
        XCTAssertEqual(Qibla.direction(from: Coordinates(latitude: 40.7128, longitude: -74.0060)), 58.48, accuracy: 0.05)  // New York
        XCTAssertEqual(Qibla.direction(from: Coordinates(latitude: -6.2088, longitude: 106.8456)), 295.15, accuracy: 0.05) // Jakarta
    }

    func testDistance() {
        XCTAssertEqual(Qibla.distance(from: Coordinates(latitude: 48.8566, longitude: 2.3522)), 4500, accuracy: 30) // Paris ~4 500 km
        XCTAssertEqual(Qibla.distance(from: Qibla.kaaba), 0, accuracy: 0.001)
    }

    func testRelativeAngle() {
        let paris = Coordinates(latitude: 48.8566, longitude: 2.3522)
        XCTAssertEqual(Qibla.relativeAngle(from: paris, heading: 119.16), 0, accuracy: 0.05)
        XCTAssertEqual(Qibla.relativeAngle(from: paris, heading: 0), 119.16, accuracy: 0.05)
        XCTAssertEqual(Qibla.relativeAngle(from: paris, heading: 300), 179.16, accuracy: 0.05)
    }
}

final class PrayerTimesTests: XCTestCase {
    private func date(_ y: Int, _ m: Int, _ d: Int, _ tz: TimeZone) -> Date {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = tz
        return c.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    /// Checks each time (fajr, sunrise, dhuhr, asr, maghrib, isha) against "HH:mm" in `tz`, ±1 minute.
    private func assertTimes(_ t: PrayerTimes?, _ expected: [String], _ tz: TimeZone,
                             file: StaticString = #filePath, line: UInt = #line) {
        guard let t else { return XCTFail("nil times", file: file, line: line) }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        for (prayer, hhmm) in zip(Prayer.allCases, expected) {
            let parts = hhmm.split(separator: ":").compactMap { Int($0) }
            let c = cal.dateComponents([.hour, .minute], from: t.time(for: prayer))
            let got = c.hour! * 60 + c.minute!
            let want = parts[0] * 60 + parts[1]
            let diff = min(abs(got - want), 1440 - abs(got - want))
            XCTAssertLessThanOrEqual(diff, 1, "\(prayer): got \(c.hour!):\(c.minute!), want \(hhmm)", file: file, line: line)
        }
    }

    // Reference values cross-checked against the Adhan library (batoulapps).

    func testParisMWL() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                            date: date(2026, 3, 15, tz), method: .muslimWorldLeague, timeZone: tz)
        assertTimes(t, ["05:18", "07:04", "12:59", "16:14", "18:56", "20:35"], tz)
    }

    func testParisSummerHighLatitude() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                            date: date(2026, 6, 21, tz), method: .muslimWorldLeague, timeZone: tz)
        assertTimes(t, ["01:52", "05:47", "13:52", "18:10", "21:58", "01:07"], tz)
        XCTAssertGreaterThan(t!.isha, t!.maghrib) // Isha after midnight is the next calendar day
    }

    func testParisFranceMethod() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                            date: date(2026, 3, 15, tz), method: .france, timeZone: tz)
        assertTimes(t, ["05:56", "07:04", "12:59", "16:14", "18:56", "20:04"], tz)
    }

    func testHanafiAsr() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                            date: date(2026, 3, 15, tz), madhab: .hanafi, timeZone: tz)
        assertTimes(t, ["05:18", "07:04", "12:59", "17:02", "18:56", "20:35"], tz)
    }

    func testMakkahUmmAlQura() {
        let tz = TimeZone(identifier: "Asia/Riyadh")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 21.4225, longitude: 39.8262),
                            date: date(2026, 1, 10, tz), method: .ummAlQura, timeZone: tz)
        assertTimes(t, ["05:40", "07:01", "12:28", "15:34", "17:56", "19:26"], tz)
    }

    func testNewYork() {
        let tz = TimeZone(identifier: "America/New_York")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 40.7128, longitude: -74.0060),
                            date: date(2026, 9, 1, tz), timeZone: tz)
        assertTimes(t, ["04:46", "06:23", "12:56", "16:36", "19:28", "20:58"], tz)
    }

    func testSydneyAheadOfUTC() {
        let tz = TimeZone(identifier: "Australia/Sydney")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: -33.8688, longitude: 151.2093),
                            date: date(2026, 12, 21, tz), timeZone: tz)
        assertTimes(t, ["03:56", "05:41", "12:53", "16:38", "20:05", "21:43"], tz)
    }

    func testPolarNightReturnsNil() {
        let tz = TimeZone(identifier: "Europe/Oslo")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 78.22, longitude: 15.65), // Longyearbyen
                            date: date(2026, 12, 21, tz), timeZone: tz)
        XCTAssertNil(t)
    }

    func testCurrentAndNextPrayer() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let t = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                            date: date(2026, 3, 15, tz), timeZone: tz)!
        let afterDhuhr = t.dhuhr.addingTimeInterval(60)
        XCTAssertEqual(t.currentPrayer(at: afterDhuhr), .dhuhr)
        XCTAssertEqual(t.nextPrayer(after: afterDhuhr), .asr)
        XCTAssertNil(t.currentPrayer(at: t.fajr.addingTimeInterval(-60)))
        XCTAssertNil(t.nextPrayer(after: t.isha.addingTimeInterval(60)))
    }

    func testAdjustments() {
        let tz = TimeZone(identifier: "Europe/Paris")!
        let base = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                               date: date(2026, 3, 15, tz), timeZone: tz)!
        let adjusted = PrayerTimes(coordinates: Coordinates(latitude: 48.8566, longitude: 2.3522),
                                   date: date(2026, 3, 15, tz),
                                   adjustments: PrayerAdjustments(dhuhr: 5), timeZone: tz)!
        XCTAssertEqual(adjusted.dhuhr.timeIntervalSince(base.dhuhr), 300, accuracy: 60)
    }
}
