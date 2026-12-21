extends RefCounted
## One scene unit = Jupiter's equatorial radius. Time in simulated days.
## Orthographic observer at +Z. Positive X is screen right.
const RADIUS_KM := 71492.0
# Orbital sizes and radii rounded from JPL. Approximate sidereal periods.
# phase is a fictional initial angle in radians. See README.
const MOONS := [
    {"name":"Io", "km":421800.0, "radius":1821.49, "days":1.76914, "phase":-0.238},
    {"name":"Europa", "km":671100.0, "radius":1560.80, "days":3.55118, "phase":0.146},
    {"name":"Ganymede", "km":1070400.0, "radius":2631.20, "days":7.15455, "phase":1.5141},
    {"name":"Callisto", "km":1882700.0, "radius":2410.30, "days":16.68902, "phase":5.6051}
]

static func position_at(i: int, day: float) -> Vector3:
    var m: Dictionary = MOONS[i]
    var theta: float = m.phase + TAU * day / m.days
    return Vector3(sin(theta), 0, cos(theta)) * (m.km / RADIUS_KM)

static func transiting(i: int, day: float) -> bool:
    var p := position_at(i, day)
    return p.z > 0 and absf(p.x) + MOONS[i].radius / RADIUS_KM < 1.0

static func stamp(day: float) -> String:
    var mins := roundi(day * 1440.0)
    return "D%03d   %02d:%02d" % [floori(mins / 1440.0), floori(mins / 60.0) % 24, mins % 60]
