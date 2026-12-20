import Foundation

public enum Prayer: String, CaseIterable, Codable, Sendable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha
}

/// The five daily prayer times (plus sunrise) for one place and one day.
///
/// Times are absolute `Date` values: format them with any `TimeZone` you like.
public struct PrayerTimes: Hashable, Sendable {
    public let fajr: Date
    public let sunrise: Date
    public let dhuhr: Date
    public let asr: Date
    public let maghrib: Date
    public let isha: Date

    public let coordinates: Coordinates
    public let method: CalculationMethod
    public let madhab: Madhab

    /// Computes the times for the calendar day containing `date`, as seen in `timeZone`.
    ///
    /// Returns `nil` only where the sun does not rise or set that day (polar day or night).
    public init?(coordinates: Coordinates,
                 date: Date = Date(),
                 method: CalculationMethod = .muslimWorldLeague,
                 madhab: Madhab = .shafi,
                 highLatitudeRule: HighLatitudeRule = .middleOfTheNight,
                 adjustments: PrayerAdjustments = PrayerAdjustments(),
                 timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = day.year, let month = day.month, let dayOfMonth = day.day else { return nil }

        let solar = SolarCalculator(coordinates: coordinates, year: year, month: month, day: dayOfMonth)
        guard var hours = solar.hours(method: method, madhab: madhab, rule: highLatitudeRule) else { return nil }

        hours.fajr += adjustments.fajr / 60
        hours.sunrise += adjustments.sunrise / 60
        hours.dhuhr += adjustments.dhuhr / 60
        hours.asr += adjustments.asr / 60
        hours.maghrib += adjustments.maghrib / 60
        hours.isha += adjustments.isha / 60

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        guard let midnightUTC = utc.date(from: DateComponents(year: year, month: month, day: dayOfMonth)) else { return nil }

        func makeDate(_ utcHours: Double) -> Date {
            let seconds = (utcHours * 3600 / 60).rounded() * 60 // nearest minute
            return midnightUTC.addingTimeInterval(seconds)
        }

        self.fajr = makeDate(hours.fajr)
        self.sunrise = makeDate(hours.sunrise)
        self.dhuhr = makeDate(hours.dhuhr)
        self.asr = makeDate(hours.asr)
        self.maghrib = makeDate(hours.maghrib)
        self.isha = makeDate(hours.isha)
        self.coordinates = coordinates
        self.method = method
        self.madhab = madhab
    }

    public func time(for prayer: Prayer) -> Date {
        switch prayer {
        case .fajr: return fajr
        case .sunrise: return sunrise
        case .dhuhr: return dhuhr
        case .asr: return asr
        case .maghrib: return maghrib
        case .isha: return isha
        }
    }

    /// The prayer whose time has most recently started, or `nil` before Fajr.
    public func currentPrayer(at date: Date = Date()) -> Prayer? {
        Prayer.allCases.last { time(for: $0) <= date }
    }

    /// The next prayer still to come today, or `nil` after Isha.
    public func nextPrayer(after date: Date = Date()) -> Prayer? {
        Prayer.allCases.first { time(for: $0) > date }
    }
}

// MARK: - Astronomy

/// Times in decimal hours, UTC.
struct SolarHours {
    var fajr, sunrise, dhuhr, asr, maghrib, isha: Double
}

/// Classic solar-position algorithm (same approach as PrayTimes.org), accurate to about a minute.
struct SolarCalculator {
    let latitude: Double
    let longitude: Double
    let elevation: Double
    let julianDate: Double

    init(coordinates: Coordinates, year: Int, month: Int, day: Int) {
        latitude = coordinates.latitude
        longitude = coordinates.longitude
        elevation = coordinates.elevation
        julianDate = SolarCalculator.julian(year: year, month: month, day: day) - coordinates.longitude / (15 * 24)
    }

    static func julian(year: Int, month: Int, day: Int) -> Double {
        var y = Double(year)
        var m = Double(month)
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(y / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + Double(day) + b - 1524.5
    }

    /// Sun declination (degrees) and equation of time (hours) at a fraction of the day.
    func sunPosition(_ dayFraction: Double) -> (declination: Double, equation: Double) {
        let d = julianDate + dayFraction - 2451545.0
        let g = wrap(357.529 + 0.98560028 * d, 360)
        let q = wrap(280.459 + 0.98564736 * d, 360)
        let l = wrap(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g), 360)
        let e = 23.439 - 0.00000036 * d
        let ra = wrap(darctan2(dcos(e) * dsin(l), dcos(l)) / 15, 24)
        var eqt = q / 15 - ra
        eqt -= 24 * (eqt / 24).rounded() // keep within ±12 h
        return (darcsin(dsin(e) * dsin(l)), eqt)
    }

    /// Local mean solar time of solar noon, in hours.
    func midDay(_ hourGuess: Double) -> Double {
        wrap(12 - sunPosition(hourGuess / 24).equation, 24)
    }

    /// Time (local mean solar, hours) when the sun is `angle` degrees below the horizon.
    /// `NaN` if it never gets there that day.
    func sunAngleTime(_ angle: Double, _ hourGuess: Double, beforeNoon: Bool) -> Double {
        let decl = sunPosition(hourGuess / 24).declination
        let noon = midDay(hourGuess)
        let cosH = (-dsin(angle) - dsin(decl) * dsin(latitude)) / (dcos(decl) * dcos(latitude))
        guard cosH >= -1, cosH <= 1 else { return .nan }
        let t = darccos(cosH) / 15
        return noon + (beforeNoon ? -t : t)
    }

    func asrTime(_ factor: Double, _ hourGuess: Double) -> Double {
        let decl = sunPosition(hourGuess / 24).declination
        let angle = -darccot(factor + dtan(abs(latitude - decl)))
        return sunAngleTime(angle, hourGuess, beforeNoon: false)
    }

    func hours(method: CalculationMethod, madhab: Madhab, rule: HighLatitudeRule) -> SolarHours? {
        let riseSetAngle = 0.833 + 0.0347 * sqrt(max(0, elevation))
        let defaults: [Double] = [5, 6, 12, 13, 18, 18] // fajr, sunrise, dhuhr, asr, sunset, isha
        var guess = defaults
        var t = defaults

        for _ in 0..<2 {
            let sunset = sunAngleTime(riseSetAngle, guess[4], beforeNoon: false)
            let isha: Double
            switch method.isha {
            case .angle(let a): isha = sunAngleTime(a, guess[5], beforeNoon: false)
            case .minutesAfterMaghrib(let m): isha = sunset + m / 60
            }
            t = [
                sunAngleTime(method.fajrAngle, guess[0], beforeNoon: true),
                sunAngleTime(riseSetAngle, guess[1], beforeNoon: true),
                midDay(guess[2]),
                asrTime(madhab.shadowFactor, guess[3]),
                sunset,
                isha
            ]
            guess = zip(t, defaults).map { $0.isNaN ? $1 : $0 }
        }

        var fajr = t[0]
        let sunrise = t[1], dhuhr = t[2], asr = t[3], sunset = t[4]
        var isha = t[5]
        guard !sunrise.isNaN, !sunset.isNaN, !asr.isNaN else { return nil }

        // High-latitude correction.
        let night = 24 - (sunset - sunrise)
        func portion(_ angle: Double) -> Double {
            switch rule {
            case .middleOfTheNight: return night / 2
            case .seventhOfTheNight: return night / 7
            case .angleBased: return angle / 60 * night
            }
        }
        let fajrPortion = portion(method.fajrAngle)
        if fajr.isNaN || sunrise - fajr > fajrPortion { fajr = sunrise - fajrPortion }
        if case .angle(let a) = method.isha {
            let ishaPortion = portion(a)
            if isha.isNaN || isha - sunset > ishaPortion { isha = sunset + ishaPortion }
        }

        // Local mean solar time -> UTC.
        let shift = -longitude / 15
        return SolarHours(fajr: fajr + shift, sunrise: sunrise + shift, dhuhr: dhuhr + shift,
                          asr: asr + shift, maghrib: sunset + shift, isha: isha + shift)
    }
}
