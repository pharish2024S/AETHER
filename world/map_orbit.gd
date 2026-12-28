extends RefCounted
## Display-only, heliocentric two-body fit to one Horizons state. Simulation
## coordinates remain untouched. The chart stores geometry in AU.
const Math = preload("res://world/orbital_math.gd")
const AU := 149597870.7
const MU := 132712440041.279419
var major := Vector3.ZERO
var minor := Vector3.ZERO
var e := 0.0
var mean := 0.0
var motion := 0.0
var start_day := 0.0
var elements: Dictionary = {}

func setup(app,id:String) -> void:
    start_day = app.day
    if not app.dated:
        elements = app.Catalog.get_body(id).orbit
        motion = TAU * 86400.0 / float(elements.orbital_period_seconds)
        return
    var p = app.ephemeris.position(id,start_day)
    # Central difference inside the sample, one-sided second order at edges.
    var h := 30.0/86400.0
    var a = app.ephemeris.position(id,start_day-h)
    var b = app.ephemeris.position(id,start_day+h)
    var delta = b.subtract(a)
    var interval := 60.0
    if start_day<h or start_day>1.0-h:
        var sign_day := 1.0 if start_day<h else -1.0
        var first = app.ephemeris.position(id,start_day+sign_day*h).subtract(p)
        var second = app.ephemeris.position(id,start_day+sign_day*2*h).subtract(p)
        delta = first.add(first).add(first).add(first).subtract(second)
        interval *= sign_day
    var vx: float = delta.x/interval
    var vy: float = delta.y/interval
    var vz: float = delta.z/interval
    var r: float = p.length()
    var vr: float = (vx*p.x+vy*p.y+vz*p.z)/r
    var vt := sqrt(maxf(0.0,vx*vx+vy*vy+vz*vz-vr*vr))
    var ec := r*vt*vt/MU-1.0
    var es := r*vt*vr/MU
    e = sqrt(ec*ec+es*es)
    var f := atan2(es,ec)
    var axis := r*(1.0+ec)/(1.0-e*e)
    var eccentric := atan2(sqrt(1.0-e*e)*sin(f),e+cos(f))
    mean = eccentric-e*sin(eccentric)
    motion = 86400.0*sqrt(MU/(axis*axis*axis))
    var radial := Vector3(p.x/r,p.y/r,p.z/r)
    var tangent := Vector3((vx-vr*p.x/r)/vt,(vy-vr*p.y/r)/vt,(vz-vr*p.z/r)/vt)
    major = (radial*cos(f)-tangent*sin(f))*(axis/AU)
    minor = (radial*sin(f)+tangent*cos(f))*(axis/AU*sqrt(1.0-e*e))

func at(days:float) -> Vector3:
    if not elements.is_empty():
        var p = Math.orbit_position(elements,(start_day+days)*86400.0)
        return Vector3(p.x/AU,p.y/AU,p.z/AU)
    var angle := Math.solve_kepler(mean+motion*days,e)
    return major*(cos(angle)-e)+minor*sin(angle)

func outline() -> PackedVector3Array:
    var result := PackedVector3Array()
    for i in 360:
        result.append(at(TAU*i/(360.0*motion)))
    result.append(result[0])
    return result
