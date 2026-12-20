import Foundation

/// A point on Earth, in decimal degrees.
public struct Coordinates: Hashable, Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    /// Height above sea level, in meters. Used to refine sunrise and sunset.
    public let elevation: Double

    public init(latitude: Double, longitude: Double, elevation: Double = 0) {
        self.latitude = latitude
        self.longitude = longitude
        self.elevation = elevation
    }
}

#if canImport(CoreLocation)
import CoreLocation

public extension Coordinates {
    init(_ coordinate: CLLocationCoordinate2D, elevation: Double = 0) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude, elevation: elevation)
    }

    init(_ location: CLLocation) {
        self.init(latitude: location.coordinate.latitude,
                  longitude: location.coordinate.longitude,
                  elevation: max(0, location.altitude))
    }
}
#endif
