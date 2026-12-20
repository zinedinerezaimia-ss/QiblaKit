import Foundation

// Trigonometry in degrees. Free functions with distinct names so they never
// shadow the platform `sin`/`cos` (works the same on Darwin and Linux).
@inline(__always) func dtr(_ d: Double) -> Double { d * .pi / 180 }
@inline(__always) func rtd(_ r: Double) -> Double { r * 180 / .pi }

@inline(__always) func dsin(_ d: Double) -> Double { sin(dtr(d)) }
@inline(__always) func dcos(_ d: Double) -> Double { cos(dtr(d)) }
@inline(__always) func dtan(_ d: Double) -> Double { tan(dtr(d)) }
@inline(__always) func darcsin(_ x: Double) -> Double { rtd(asin(x)) }
@inline(__always) func darccos(_ x: Double) -> Double { rtd(acos(x)) }
@inline(__always) func darctan(_ x: Double) -> Double { rtd(atan(x)) }
@inline(__always) func darctan2(_ y: Double, _ x: Double) -> Double { rtd(atan2(y, x)) }
@inline(__always) func darccot(_ x: Double) -> Double { rtd(atan(1 / x)) }

/// Wraps `a` into the range [0, b).
@inline(__always) func wrap(_ a: Double, _ b: Double) -> Double {
    let r = a - b * floor(a / b)
    return r < 0 ? r + b : r
}
