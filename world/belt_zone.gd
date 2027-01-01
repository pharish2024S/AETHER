extends RefCounted
## A display envelope in the ecliptic frame, not a dynamical boundary.
const AU := 149597870.7
const STEPS := 384
var times := PackedFloat64Array()

static func weight(eye: PrecisionCoordinates.Coordinate) -> float:
    var radius := sqrt(eye.x*eye.x + eye.z*eye.z) / AU
    return smoothstep(1.88,2.18,radius) * (1.0-smoothstep(3.16,3.57,radius)) * (1.0-smoothstep(0.34,0.78,absf(eye.y)/AU))

static func outer_weight(eye: PrecisionCoordinates.Coordinate) -> float:
    var r := eye.length()/AU
    return smoothstep(29.9,32.0,r)*(1.0-smoothstep(51.0,56.0,r))*(1.0-smoothstep(12.0,25.0,absf(eye.y)/AU))

static func _density(eye: PrecisionCoordinates.Coordinate) -> float:
    # The outer crossing is much longer. Keep the same total time budget.
    return weight(eye)+0.09*outer_weight(eye)

# Allocate extra time by distance inside the belt. The original camera curve,
# endpoints and near-body motion stay intact. Never stretch a local orbit.
func plan(start: PrecisionCoordinates.Coordinate, end: PrecisionCoordinates.Coordinate,
        sample: Callable, seconds: float, maximum: float) -> float:
    times.clear()
    if start.subtract(end).length() < 0.12*AU or maxf(start.length(),end.length()) < 1.8*AU:
        return seconds
    var previous := start
    var prior := _density(previous)
    var arc := 0.0
    times.append(0.0)
    for i in range(1,STEPS+1):
        var eye: PrecisionCoordinates.Coordinate = sample.call(float(i)/STEPS)
        var current := _density(eye)
        arc += (current+prior)*0.5 * eye.subtract(previous).length()/AU
        times.append(arc)
        previous = eye
        prior = current
    if arc < 0.02:
        times.clear()
        return seconds
    var extra := minf(3.0,arc*2.9)
    for i in times.size():
        times[i] = (seconds*float(i)/STEPS + extra*times[i]/arc)/(seconds+extra)
    return minf(seconds+extra,maximum)

func path_time(elapsed: float) -> float:
    if times.is_empty() or elapsed<=0.0 or elapsed>=1.0:
        return elapsed
    var i := clampi(times.bsearch(elapsed),1,STEPS)
    return (i-1 + inverse_lerp(times[i-1],times[i],elapsed))/STEPS
