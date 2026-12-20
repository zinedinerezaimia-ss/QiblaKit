import Foundation

/// The convention used to compute Fajr and Isha.
public struct CalculationMethod: Hashable, Sendable {
    public enum Isha: Hashable, Sendable {
        /// Isha starts when the sun reaches this angle below the horizon.
        case angle(Double)
        /// Isha starts a fixed number of minutes after Maghrib.
        case minutesAfterMaghrib(Double)
    }

    public let name: String
    /// Sun angle below the horizon for Fajr, in degrees.
    public let fajrAngle: Double
    public let isha: Isha

    public init(name: String, fajrAngle: Double, isha: Isha) {
        self.name = name
        self.fajrAngle = fajrAngle
        self.isha = isha
    }

    /// Muslim World League — Fajr 18°, Isha 17°. Europe, Far East, parts of America.
    public static let muslimWorldLeague = CalculationMethod(name: "Muslim World League", fajrAngle: 18, isha: .angle(17))
    /// Islamic Society of North America — Fajr 15°, Isha 15°.
    public static let isna = CalculationMethod(name: "ISNA (North America)", fajrAngle: 15, isha: .angle(15))
    /// Egyptian General Authority of Survey — Fajr 19.5°, Isha 17.5°.
    public static let egypt = CalculationMethod(name: "Egyptian General Authority", fajrAngle: 19.5, isha: .angle(17.5))
    /// Umm al-Qura University, Makkah — Fajr 18.5°, Isha 90 minutes after Maghrib.
    public static let ummAlQura = CalculationMethod(name: "Umm al-Qura (Makkah)", fajrAngle: 18.5, isha: .minutesAfterMaghrib(90))
    /// University of Islamic Sciences, Karachi — Fajr 18°, Isha 18°.
    public static let karachi = CalculationMethod(name: "University of Islamic Sciences, Karachi", fajrAngle: 18, isha: .angle(18))
    /// Union des Organisations Islamiques de France — Fajr 12°, Isha 12°. Common in France.
    public static let france = CalculationMethod(name: "UOIF (France)", fajrAngle: 12, isha: .angle(12))
    /// Gulf region — Fajr 19.5°, Isha 90 minutes after Maghrib.
    public static let gulf = CalculationMethod(name: "Gulf Region", fajrAngle: 19.5, isha: .minutesAfterMaghrib(90))
    /// Diyanet (Türkiye) — Fajr 18°, Isha 17°.
    public static let turkey = CalculationMethod(name: "Diyanet (Türkiye)", fajrAngle: 18, isha: .angle(17))

    public static let allCases: [CalculationMethod] = [
        .muslimWorldLeague, .isna, .egypt, .ummAlQura, .karachi, .france, .gulf, .turkey
    ]
}

/// School of jurisprudence used for the Asr shadow length.
public enum Madhab: String, CaseIterable, Codable, Sendable {
    /// Shafi'i, Maliki, Hanbali — shadow equals object length.
    case shafi
    /// Hanafi — shadow equals twice the object length.
    case hanafi

    var shadowFactor: Double { self == .shafi ? 1 : 2 }
}

/// What to do where the sun never gets low enough for Fajr/Isha (high latitudes in summer),
/// or where those angles give unreasonably long twilights.
public enum HighLatitudeRule: String, CaseIterable, Codable, Sendable {
    /// Fajr no earlier than half the night before sunrise; Isha no later than half the night after sunset.
    case middleOfTheNight
    /// Same, with one seventh of the night.
    case seventhOfTheNight
    /// A portion of the night proportional to the angle (angle / 60).
    case angleBased
}

/// Manual offsets in minutes, added after calculation (e.g. to match a local mosque).
public struct PrayerAdjustments: Hashable, Codable, Sendable {
    public var fajr: Double
    public var sunrise: Double
    public var dhuhr: Double
    public var asr: Double
    public var maghrib: Double
    public var isha: Double

    public init(fajr: Double = 0, sunrise: Double = 0, dhuhr: Double = 0,
                asr: Double = 0, maghrib: Double = 0, isha: Double = 0) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
    }
}
