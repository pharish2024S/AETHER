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
    var job := Job.new(satellites,start_day,end_day,sampler,cadence_seconds)
    while not job.step(256):
        pass
    return job.results()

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
    var _moon := 0
    var _time := 0.0
    var _previous: Dictionary = {}
    var _window: Dictionary = {}
    var _events: Array[Dictionary] = []

    func _init(ids: Array[String], start: float, end: float, source: Callable,
            cadence: float = CADENCE_SECONDS) -> void:
        satellites = ids.duplicate()
        start_day = start
        end_day = end
        sampler = source
        cadence_seconds = maxf(cadence,1.0)
        finished = end <= start or satellites.is_empty()

    # Each step consumes at most sample_budget regular samples. Only a change
    # of state needs a contact refinement. Do not replay the scan at completion.
    func step(sample_budget: int = 12) -> bool:
        if finished or cancelled: return true
        for _i in sample_budget:
            var id := satellites[_moon]
            var t := start_day if _previous.is_empty() else minf(end_day,_time + cadence_seconds / DAY_SECONDS)
            var sample := AtlasEclipseScout.metric(id,t,sampler)
            index += 1
            if sample.hit:
                if _window.is_empty():
                    var left := t if _previous.is_empty() else AtlasEclipseScout._contact(id,_time,t,sampler,false)
                    _window = {"moon_id":id,"parent_id":Catalog.get_body(id).parent_id,
                        "start_day":left,"clipped_start":_previous.is_empty(),
                        "peak_day":t,"coverage":sample.coverage,"geometric_estimate":true}
                if float(sample.coverage) > float(_window.coverage):
                    _window.peak_day = t
                    _window.coverage = sample.coverage
            elif not _window.is_empty():
                _finish_window(AtlasEclipseScout._contact(id,_time,t,sampler,true),false)
            _time = t
            _previous = sample
            if t >= end_day:
                if not _window.is_empty():
                    _finish_window(end_day,true)
                _previous = {}
                _moon += 1
                if _moon == satellites.size():
                    finished = true
                    return true
        return false

    func _finish_window(right: float, clipped: bool) -> void:
        _window.end_day = right
        _window.duration_seconds = right - float(_window.start_day)
        _window.duration_seconds *= DAY_SECONDS
        _window.clipped_end = clipped
        _window.kind = "total" if float(_window.coverage) >= 0.999999 else "partial"
        _events.append(_window)
        _window = {}

    func percent_complete() -> int:
        if finished: return 100
        var steps := ceili((end_day-start_day)*DAY_SECONDS/cadence_seconds)+1
        return mini(99,roundi(100.0*index/maxi(satellites.size()*steps,1)))

    func timeline() -> Array[Dictionary]:
        if cancelled or not finished: return []
        var ordered := _events.duplicate(true)
        ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.peak_day < b.peak_day)
        return ordered

    func results() -> Array[Dictionary]:
        if cancelled or not finished: return []
        _events.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
            if not is_equal_approx(float(a.coverage),float(b.coverage)): return a.coverage > b.coverage
            if not is_equal_approx(float(a.duration_seconds),float(b.duration_seconds)): return a.duration_seconds > b.duration_seconds
            if a.moon_id != b.moon_id: return str(a.moon_id) < str(b.moon_id)
            return a.peak_day < b.peak_day)
        var top := _events.slice(0,mini(3,_events.size()))
        for event in top:
            event.reason = "coverage, then duration"
        return top

    func cancel() -> void:
        cancelled = true
        _events.clear()
        _window.clear()
