extends RefCounted
class_name AtlasEclipseScout

## Geometric moon-centre eclipse estimates.  The default cadence is two minutes;
## contacts are refined from sampled hit brackets, so windows at either data
## boundary are explicitly marked clipped.
const Catalog = preload("res://world/celestial_catalog.gd")
const Coordinates = preload("res://world/precision.gd")
const DAY_SECONDS := 86400.0
const CADENCE_SECONDS := 120.0

static func metric(moon_id: String, day: float, sampler: Callable) -> Dictionary:
    var moon: Coordinates.Coordinate = sampler.call(moon_id, day)
    var parent_id: String = str(Catalog.get_body(moon_id).get("parent_id", ""))
    var parent: Coordinates.Coordinate = sampler.call(parent_id, day)
    var sun: Coordinates.Coordinate = sampler.call("sun", day)
    var parent_from_moon = parent.subtract(moon)
    var sun_from_moon = sun.subtract(moon)
    var parent_distance: float = parent_from_moon.length()
    var sun_distance: float = sun_from_moon.length()
    if parent_distance <= 0.0 or sun_distance <= 0.0:
        return {"hit": false, "coverage": 0.0, "foreground": false}
    var foreground: bool = parent_distance < sun_distance and parent_from_moon.x * sun_from_moon.x \
        + parent_from_moon.y * sun_from_moon.y + parent_from_moon.z * sun_from_moon.z > 0.0
    var parent_radius: float = float(Catalog.get_body(parent_id).get("physical", {}).get("radius_km", 0.0))
    var sun_radius: float = float(Catalog.get_body("sun").get("physical", {}).get("radius_km", 0.0))
    var moon_radius: float = float(Catalog.get_body(moon_id).get("physical", {}).get("radius_km", 0.0))
    var parent_angle: float = asin(clampf(parent_radius / parent_distance, 0.0, 1.0))
    var sun_angle: float = asin(clampf(sun_radius / sun_distance, 0.0, 1.0))
    # Keep the scalar-product calculation in scalar coordinates until rendering.
    var dot_product: float = (parent_from_moon.x * sun_from_moon.x
        + parent_from_moon.y * sun_from_moon.y + parent_from_moon.z * sun_from_moon.z) \
        / (parent_distance * sun_distance)
    var separation: float = acos(clampf(dot_product, -1.0, 1.0))
    var coverage: float = circle_coverage(parent_angle, sun_angle, separation)
    var hit: bool = foreground and coverage > 0.0
    return {"hit": hit, "coverage": coverage if hit else 0.0,
        "foreground": foreground, "parent_angle": parent_angle,
        "sun_angle": sun_angle, "separation": separation,
        "moon_radius": moon_radius}

static func circle_coverage(occluder: float, disk: float, separation: float) -> float:
    if occluder <= 0.0 or disk <= 0.0 or separation >= occluder + disk:
        return 0.0
    if separation + disk <= occluder:
        return 1.0
    if separation + occluder <= disk:
        return (occluder * occluder) / (disk * disk)
    var a := (separation * separation + disk * disk - occluder * occluder) / (2.0 * separation * disk)
    var b := (separation * separation + occluder * occluder - disk * disk) / (2.0 * separation * occluder)
    var lens := disk * disk * acos(clampf(a,-1.0,1.0)) + occluder * occluder * acos(clampf(b,-1.0,1.0))
    lens -= 0.5 * sqrt(maxf(0.0, (-separation + disk + occluder) * (separation + disk - occluder)
        * (separation - disk + occluder) * (separation + disk + occluder)))
    return clampf(lens / (PI * disk * disk), 0.0, 1.0)

static func scan(satellites: Array[String], start_day: float, end_day: float,
        sampler: Callable, cadence_seconds: float = CADENCE_SECONDS) -> Array[Dictionary]:
    var output: Array[Dictionary] = []
    for moon_id in satellites:
        output.append_array(_scan_moon(moon_id, start_day, end_day, sampler, cadence_seconds))
    output.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var ac: float = float(a.coverage)
        var bc: float = float(b.coverage)
        if not is_equal_approx(ac, bc): return ac > bc
        var ad: float = float(a.duration_seconds)
        var bd: float = float(b.duration_seconds)
        if not is_equal_approx(ad, bd): return ad > bd
        return str(a.moon_id) < str(b.moon_id))
    for i in output.size():
        output[i]["reason"] = "maximum coverage" if i == 0 else ("longer window" if i == 1 else "deterministic tie-break")
    return output.slice(0, mini(3, output.size()))

static func _scan_moon(moon_id: String, start_day: float, end_day: float,
        sampler: Callable, cadence_seconds: float) -> Array[Dictionary]:
    var hits: Array[Dictionary] = []
    if end_day <= start_day: return hits
    var step := maxf(cadence_seconds / DAY_SECONDS, 1.0 / 86400.0)
    var t := start_day
    var previous := metric(moon_id, t, sampler)
    while t < end_day:
        var next_t: float = minf(t + step, end_day)
        var current := metric(moon_id, next_t, sampler)
        if bool(previous.hit) or bool(current.hit):
            var left: float = t if bool(previous.hit) else _contact(moon_id, t, next_t, sampler, false)
            var right: float = next_t if bool(current.hit) else _contact(moon_id, t, next_t, sampler, true)
            if right >= left:
                hits.append({"start":left, "end":right, "peak":t if bool(previous.hit) else next_t,
                    "coverage":maxf(float(previous.coverage),float(current.coverage))})
        previous = current
        t = next_t
    var windows: Array[Dictionary] = []
    for hit in hits:
        if not windows.is_empty() and float(hit.start) <= float(windows[-1].end) + step * 1.01:
            var old: Dictionary = windows[-1]
            old.end = maxf(float(old.end),float(hit.end))
            if float(hit.coverage) > float(old.coverage):
                old.peak = hit.peak
                old.coverage = hit.coverage
            windows[-1] = old
        else:
            windows.append(hit)
    var output: Array[Dictionary] = []
    var parent_id: String = str(Catalog.get_body(moon_id).get("parent_id", ""))
    for window in windows:
        var peak_metric := metric(moon_id,float(window.peak),sampler)
        output.append({"moon_id":moon_id,"parent_id":parent_id,"peak_day":float(window.peak),
            "start_day":float(window.start),"end_day":float(window.end),
            "duration_seconds":(float(window.end)-float(window.start))*DAY_SECONDS,
            "coverage":float(peak_metric.coverage),
            "kind":"total" if float(peak_metric.coverage) >= 0.999999 else "partial",
            "clipped_start":is_equal_approx(float(window.start),start_day),
            "clipped_end":is_equal_approx(float(window.end),end_day),
            "geometric_estimate":true})
    return output

static func _contact(moon_id: String, left: float, right: float, sampler: Callable, seek_right: bool) -> float:
    var a := left
    var b := right
    for _i in 18:
        var mid := (a+b)*0.5
        var hit: bool = bool(metric(moon_id,mid,sampler).hit)
        if hit == seek_right: b = mid
        else: a = mid
    return b if seek_right else a

class Job:
    var satellites: Array[String]
    var start_day: float
    var end_day: float
    var sampler: Callable
    var cadence_seconds: float
    var index := 0
    var finished := false
    var cancelled := false
    var samples: Dictionary = {}

    func _init(ids: Array[String], start: float, end: float, source: Callable,
            cadence: float = CADENCE_SECONDS) -> void:
        satellites = ids; start_day = start; end_day = end; sampler = source; cadence_seconds = cadence

    func step(sample_budget: int = 12) -> bool:
        if finished or cancelled: return true
        var step_size := maxf(cadence_seconds / DAY_SECONDS, 1.0 / 86400.0)
        for _i in sample_budget:
            if index >= satellites.size() * (ceili((end_day-start_day)/step_size)+1):
                finished = true
                return true
            var moon_index: int = index / (ceili((end_day-start_day)/step_size)+1)
            var sample_index: int = index % (ceili((end_day-start_day)/step_size)+1)
            if moon_index >= satellites.size(): finished = true; return true
            var day := minf(start_day + sample_index * step_size,end_day)
            var id: String = satellites[moon_index]
            if not samples.has(id): samples[id] = []
            var rows: Array = samples[id]
            rows.append({"day":day,"metric":AtlasEclipseScout.metric(id,day,sampler)})
            samples[id] = rows
            index += 1
        return false

    func results() -> Array[Dictionary]:
        if cancelled: return []
        var all: Array[Dictionary] = []
        for id in satellites:
            all.append_array(AtlasEclipseScout._scan_moon(id,start_day,end_day,sampler,cadence_seconds))
        all.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
            if not is_equal_approx(float(a.coverage),float(b.coverage)): return a.coverage > b.coverage
            if not is_equal_approx(float(a.duration_seconds),float(b.duration_seconds)): return a.duration_seconds > b.duration_seconds
            return str(a.moon_id) < str(b.moon_id))
        for i in all.size():
            all[i]["reason"] = "maximum coverage" if i == 0 else ("longer window" if i == 1 else "deterministic tie-break")
        return all.slice(0,mini(3,all.size()))

    func cancel() -> void:
        cancelled = true
