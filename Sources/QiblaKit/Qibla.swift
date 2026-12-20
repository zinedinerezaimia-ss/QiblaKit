import Foundation

/// Qibla direction and distance to the Kaaba.
public enum Qibla {
    /// Coordinates of the Kaaba, Masjid al-Haram, Makkah.
    public static let kaaba = Coordinates(latitude: 21.422487, longitude: 39.826206)

    /// Great-circle bearing to the Kaaba, in degrees clockwise from true north (0..<360).
    public static func direction(from coordinates: Coordinates) -> Double {
        let lat1 = coordinates.latitude
        let lat2 = kaaba.latitude
        let dLng = kaaba.longitude - coordinates.longitude
        let y = dsin(dLng)
        let x = dcos(lat1) * dtan(lat2) - dsin(lat1) * dcos(dLng)
        return wrap(darctan2(y, x), 360)
    }

    /// Great-circle distance to the Kaaba, in kilometers.
    public static func distance(from coordinates: Coordinates) -> Double {
        let earthRadiusKm = 6371.0088
        let dLat = dtr(kaaba.latitude - coordinates.latitude)
        let dLng = dtr(kaaba.longitude - coordinates.longitude)
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(dtr(coordinates.latitude)) * cos(dtr(kaaba.latitude)) * sin(dLng / 2) * sin(dLng / 2)
        return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a))
    }

    /// How far to turn from the current heading to face the Qibla, in degrees (-180...180).
    /// Positive means turn right (clockwise). Feed it `CLHeading.trueHeading` for a compass UI.
    public static func relativeAngle(from coordinates: Coordinates, heading: Double) -> Double {
        let diff = wrap(direction(from: coordinates) - heading, 360)
        return diff > 180 ? diff - 360 : diff
    }
}
