extends RefCounted
## Bounded event search for the circular, coplanar sandbox only.
const System = preload("res://world/jovian.gd")

# Solve full-disk transit intervals analytically instead of skipping short
# events with a coarse sampling step. Times are days since the model epoch.
static func windows(i: int, start: float, finish: float) -> Array:
    var m: Dictionary = System.MOONS[i]
    var half_width: float = asin((System.RADIUS_KM - m.radius) / m.km) * m.days / TAU
    var first: float = -m.phase * m.days / TAU
    var center: float = first + ceil((start - half_width - first) / m.days) * m.days
    var results := []
    while center - half_width < finish:
        results.append([maxf(start, center-half_width), minf(finish, center+half_width)])
        center += m.days
    return results

# Choose a view where both moons are separated and well inside the limb.
static func inspect_pair(i: int, j: int, lo: float, hi: float) -> Dictionary:
    var best := {}
    var quality := 0.0
    var radii: float = (System.MOONS[i].radius + System.MOONS[j].radius) / System.RADIUS_KM
    for k in range(1, 24):
        var t := lerpf(lo, hi, k / 24.0)
        var x := System.position_at(i, t).x
        var y := System.position_at(j, t).x
        var gap := absf(x-y) - radii
        if gap < 0.065 or not System.transiting(i, t) or not System.transiting(j, t):
            continue
        var margin := 1.0 - maxf(absf(x), absf(y))
        var merit := minf(gap, margin) + 0.08 * minf((hi-lo)*24.0, 2.0)
        if merit > quality:
            quality = merit
            best = {"a":i, "b":j, "start":lo, "end":hi, "time":t, "quality":quality,
                "pair":System.MOONS[i].name + " + " + System.MOONS[j].name}
    return best

static func scan(start: float, duration: float) -> Array:
    var passes := []
    var found := []
    for i in System.MOONS.size():
        passes.append(windows(i, start, start + duration))
    for i in passes.size():
        for j in range(i+1, passes.size()):
            for a in passes[i]:
                for b in passes[j]:
                    var lo := maxf(a[0], b[0])
                    var hi := minf(a[1], b[1])
                    if hi <= lo:
                        continue
                    var event := inspect_pair(i, j, lo, hi)
                    if not event.is_empty():
                        found.append(event)
    found.sort_custom(func(a, b): return a.quality > b.quality)
    return found

static func run(start: float) -> Dictionary:
    # Expand the horizon only when the initial plan yields too few views.
    var horizon := 30
    var events := scan(start, horizon)
    while events.size() < 3 and horizon < 120:
        horizon *= 2
        events = scan(start, horizon)
    return {"model":"jovian-demo-v1", "start":start, "days":horizon, "events":events}

static func save(report: Dictionary) -> bool:
    var file := FileAccess.open("user://latest_scan.json", FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(report, "  "))
    file.flush()
    return file.get_error() == OK
