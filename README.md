# QiblaKit

Qibla direction and Islamic prayer times for Swift. Zero dependencies, works offline, tested against the Adhan reference library.

- Qibla bearing, distance to the Kaaba, and a "how far to turn" angle for compass UIs
- Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha for any place and day
- 8 calculation methods (MWL, ISNA, Egypt, Umm al-Qura, Karachi, France/UOIF, Gulf, Diyanet) or your own angles
- Shafi / Hanafi Asr, high-latitude rules, per-prayer minute adjustments
- iOS 16+, macOS 13+, watchOS 9+, tvOS 16+

Extracted from Iqra, an iOS app for daily Islamic practice.

## Installation

Swift Package Manager: in Xcode, **File > Add Package Dependencies…** and paste

```
https://github.com/zinedinerezaimia-ss/QiblaKit
```

or in `Package.swift`:

```swift
.package(url: "https://github.com/zinedinerezaimia-ss/QiblaKit", from: "1.0.0")
```

## Qibla

```swift
import QiblaKit

let paris = Coordinates(latitude: 48.8566, longitude: 2.3522)

Qibla.direction(from: paris)   // 119.16  (degrees from true north)
Qibla.distance(from: paris)    // 4496    (km)

// With CoreLocation: CLHeading.trueHeading
Qibla.relativeAngle(from: paris, heading: heading.trueHeading) // turn right if positive
```

A minimal SwiftUI compass:

```swift
Image(systemName: "location.north.fill")
    .rotationEffect(.degrees(Qibla.relativeAngle(from: coords, heading: heading)))
```

## Prayer times

```swift
let times = PrayerTimes(coordinates: paris,
                        date: Date(),
                        method: .france,      // UOIF 12°
                        madhab: .shafi)

times?.fajr     // Date
times?.isha     // Date
times?.nextPrayer()        // .asr
times?.currentPrayer()     // .dhuhr

let formatter = DateFormatter()
formatter.timeStyle = .short
formatter.string(from: times!.maghrib)
```

`PrayerTimes` returns `nil` only where the sun does not rise or set that day (polar night or day).

### Options

| Parameter | Values |
|---|---|
| `method` | `.muslimWorldLeague`, `.isna`, `.egypt`, `.ummAlQura`, `.karachi`, `.france`, `.gulf`, `.turkey`, or `CalculationMethod(name:fajrAngle:isha:)` |
| `madhab` | `.shafi` (default), `.hanafi` |
| `highLatitudeRule` | `.middleOfTheNight` (default), `.seventhOfTheNight`, `.angleBased` |
| `adjustments` | `PrayerAdjustments(fajr: 0, dhuhr: 2, ...)` in minutes |
| `timeZone` | which calendar day to compute (default `.current`) |

## Accuracy

Times use the classic solar-position algorithm (same approach as PrayTimes.org) and match the [Adhan](https://github.com/batoulapps/adhan-swift) library to within one minute for Paris, Makkah, New York, Jakarta and Sydney. See `Tests/`.

## Contributing

Issues and pull requests are welcome: new calculation methods, localizations, bug reports with a city and a date. Run `swift test` before opening a PR.

## License

MIT
