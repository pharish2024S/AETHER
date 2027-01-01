extends RefCounted

const Math = preload("res://world/orbital_math.gd")
const FILE := "res://assets/nasa/belt.json"
const AU := 149597870.7
var source_file := FILE
var names: Array[String] = []
var orbits: Array[Dictionary] = []
var points := PackedVector3Array()
var nearest := -1
var feature_index: Dictionary = {}
var distance := INF
var last_day := -INF
var last_mars

func ensure_elements() -> void:
    if not orbits.is_empty():
        return
    var data = JSON.parse_string(FileAccess.get_file_as_string(source_file))
    if not data is Dictionary or data.get("fields",[]) != ["spkid","full_name","a","e","i","om","w","ma","epoch","n"]:
        return
    for row in data.get("data",[]):
        if not row is Array or row.size()!=10:
            continue
        var motion := float(row[9])
        if motion<=0 or float(row[2])<=0 or float(row[3])<0 or float(row[3])>=1:
            continue
        var label := str(row[1]).strip_edges().split(" (")[0].get_slice(" ",1)
        if label in ["Ceres","Pallas","Vesta","Hygiea"]:
            feature_index[label] = names.size()
        names.append(str(row[1]).strip_edges().split(" (")[0])
        orbits.append({
            "semi_major_axis_km":float(row[2])*AU,
            "eccentricity":float(row[3]),"inclination_deg":float(row[4]),
            "longitude_ascending_node_deg":float(row[5]),"argument_of_periapsis_deg":float(row[6]),
            "mean_anomaly_at_epoch_rad":deg_to_rad(float(row[7])),
            "epoch":float(row[8]),"orbital_period_seconds":86400.0*360.0/motion,
            "reference_plane":"ecliptic"})

func sample(julian_day: float, mars) -> void:
    ensure_elements()
    var mars_vector := Vector3(mars.x,mars.y,mars.z)
    if julian_day == last_day and last_mars != null and mars_vector.distance_to(last_mars)<0.00001:
        return
    nearest = -1
    distance = INF
    points.resize(orbits.size())
    for i in orbits.size():
        var orbit := orbits[i]
        var elapsed: float = (julian_day - orbit.epoch)*86400.0
        var point = Math.orbit_position(orbit,elapsed)
        var separation: float = point.subtract(mars).length()/AU
        if separation < distance:
            distance = separation
            nearest = i
        points[i] = Vector3(point.x/AU,point.y/AU,point.z/AU)
    last_mars = mars_vector
    last_day = julian_day

func _refresh_nearest() -> void:
    if last_mars == null or points.is_empty():
        nearest = -1
        distance = INF
        return
    nearest = -1
    distance = INF
    for i in points.size():
        var separation := points[i].distance_to(Vector3(last_mars.x/AU,last_mars.y/AU,last_mars.z/AU))
        if separation < distance:
            distance = separation
            nearest = i

# Prepare the preview once, using the 3D basis of each SBDB ellipse.
# Time playback never edits the catalog or the flight simulation.
var base_points := PackedVector3Array()
var major := PackedVector3Array()
var minor := PackedVector3Array()
var means := PackedFloat64Array()
var rates := PackedFloat64Array()
var ecc := PackedFloat64Array()

static func orbit_axes(orbit: Dictionary) -> Basis:
    var a: float = orbit.semi_major_axis_km/AU
    var e: float = orbit.eccentricity
    var node := deg_to_rad(float(orbit.longitude_ascending_node_deg))
    var i := deg_to_rad(float(orbit.inclination_deg))
    var w := deg_to_rad(float(orbit.argument_of_periapsis_deg))
    var x := Vector3(cos(node),0,-sin(node))
    var y := Vector3(-sin(node)*cos(i),sin(i),-cos(node)*cos(i))
    return Basis(a*(cos(w)*x+sin(w)*y),a*sqrt(1.0-e*e)*(-sin(w)*x+cos(w)*y),x.cross(y))

func prepare_preview() -> void:
    base_points = points.duplicate()
    if major.is_empty():
        for orbit in orbits:
            var axes := orbit_axes(orbit)
            major.append(axes.x)
            minor.append(axes.y)
            rates.append(TAU*86400.0/float(orbit.orbital_period_seconds))
            ecc.append(orbit.eccentricity)
    means.resize(orbits.size())
    for i in orbits.size():
        means[i] = orbits[i].mean_anomaly_at_epoch_rad+(last_day-orbits[i].epoch)*rates[i]

func preview(days:float, displayed_mars = null) -> void:
    if displayed_mars != null:
        last_mars = displayed_mars
    if days==0.0:
        points = base_points.duplicate()
        _refresh_nearest()
        return
    for i in points.size():
        var angle := Math.solve_kepler(means[i]+days*rates[i],ecc[i])
        points[i] = major[i]*(cos(angle)-ecc[i])+minor[i]*sin(angle)
    _refresh_nearest()
