extends RefCounted
## Hourly, geometric, Sun-centered JPL vectors. Convert ecliptic XYZ to Godot X,Z,-Y.
const Coords = preload("res://world/precision.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
const DATA := "res://assets/nasa/horizons.json"
var date := ""
var series: Dictionary = {}
var best: Dictionary = {}

func _init() -> void:
    var raw = JSON.parse_string(FileAccess.get_file_as_string(DATA))
    if not raw is Dictionary or raw.get("step_seconds") != 3600 or raw.get("timescale") != "UT":
        return
    var rows = raw.get("bodies")
    if not rows is Dictionary:
        return
    for id in Catalog.ids():
        if id == "sun":
            continue
        if not rows.get(id) is Array or rows[id].size() != 25:
            return
        for row in rows[id]:
            if not row is Array or row.size() != 6:
                return
            for value in row:
                if typeof(value) != TYPE_FLOAT or not is_finite(value):
                    return
    date = str(raw.date)
    series = rows

func position(id: String, day: float) -> Coords.Coordinate:
    if id == "sun":
        return Coords.Coordinate.new()
    var hour := clampf(day, 0.0, 1.0) * 24.0
    var i := mini(23, floori(hour))
    var u := hour-i
    var a: Array = series[id][i]
    var b: Array = series[id][i+1]
    var w := u*u*(3.0-2.0*u)
    var left := u*(1.0-u)*(1.0-u)*3600.0
    var right := u*u*(u-1.0)*3600.0
    var out := Coords.Coordinate.new()
    out.x = (1.0-w)*a[0] + w*b[0] + left*a[3] + right*b[3]
    out.y = (1.0-w)*a[2] + w*b[2] + left*a[5] + right*b[5]
    out.z = -((1.0-w)*a[1] + w*b[1] + left*a[4] + right*b[4])
    return out

func apply(sim, day: float) -> void:
    for id in Catalog.ids():
        sim.positions[id] = position(id, day)

func scan() -> Dictionary:
    # Rank sampled shadow axes by distance from Jupiter's center.
    # This is a geometric prediction, not an Earth-observer transit prediction.
    if not best.is_empty() or series.is_empty():
        return best
    var limit: float = Catalog.get_body("jupiter").physical.radius_km
    for minute in range(0,1440,2):
        var d := minute/1440.0
        var j := position("jupiter",d)
        for id in ["io","europa","ganymede","callisto"]:
            var m := position(id,d)
            var toward := m.to_vector3().normalized()
            var offset := j.subtract(m).to_vector3()
            if offset.dot(toward) <= 0.0:
                continue
            var impact := offset.cross(toward).length()
            if impact < limit:
                best = {"id":id, "day":d, "impact_km":impact, "time":"%02d:%02d UT" % [minute/60,minute%60]}
                limit = impact
    return best
