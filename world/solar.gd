extends RefCounted
## Circular orbits in the XZ plane. +Y points north. Distances in Earth radii.
const YEAR := 365.256
const MONTH := 27.32166
const DAY := 0.99726968
const CYCLE := 1.0 / (1.0/MONTH - 1.0/YEAR)
const AU := 149597870.7 / 6378.1
const LUNAR_DISTANCE := 384400.0 / 6378.1
const START := 0.32
const NAMES := ["Earth", "Moon", "Sun"]
const RADII := [1.0, 1737.4/6378.1, 695700.0/6378.1]
const PHASES := ["New moon", "First quarter", "Full moon", "Last quarter"]

static func sun_angle(day: float) -> float:
    return -0.75 + TAU * fposmod(day/YEAR, 1.0)

static func phase(day: float) -> float:
    return fposmod(START + day/CYCLE, 1.0)

static func lit(day: float) -> float:
    return 0.5 - 0.5 * cos(TAU * phase(day))

static func moon_angle(day: float) -> float:
    return sun_angle(day) + TAU * phase(day)

static func position(index: int, day: float) -> Vector3:
    if index == 0:
        return Vector3.ZERO
    var theta := sun_angle(day) if index == 2 else moon_angle(day)
    var distance := AU if index == 2 else LUNAR_DISTANCE
    return Vector3(sin(theta),0,cos(theta)) * distance

static func next_phase(day: float, index: int) -> float:
    var steps := fposmod(0.25 * index - phase(day), 1.0)
    if steps < 1e-9:
        steps = 1.0
    return day + steps*CYCLE
