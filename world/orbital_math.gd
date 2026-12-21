extends RefCounted
class_name OrbitalMath

static func solve_kepler(mean_anomaly: float, eccentricity: float) -> float:
	var m: float = fposmod(mean_anomaly + PI, TAU) - PI
	var eccentric: float = m if eccentricity < 0.8 else PI
	for _i in 12:
		var correction: float = (eccentric - eccentricity * sin(eccentric) - m) / (1.0 - eccentricity * cos(eccentric))
		eccentric -= correction
		if absf(correction) < 1e-14:
			break
	return eccentric

static func orbit_position(orbit: Dictionary, seconds: float):
	var a: float = float(orbit.get("semi_major_axis_km", 0.0))
	var e: float = float(orbit.get("eccentricity", 0.0))
	var mean: float = float(orbit.get("mean_anomaly_at_epoch_rad", 0.0)) + TAU * seconds / float(orbit.get("orbital_period_seconds", 1.0))
	var eccentric: float = solve_kepler(mean, e)
	var x: float = a * (cos(eccentric) - e)
	var z: float = a * sqrt(1.0 - e*e) * sin(eccentric)
	var i: float = deg_to_rad(float(orbit.get("inclination_deg", 0.0)))
	var node: float = deg_to_rad(float(orbit.get("longitude_ascending_node_deg", 0.0)))
	var peri: float = deg_to_rad(float(orbit.get("argument_of_periapsis_deg", 0.0)))
	# Keep the rotation scalar-only. Building a Vector3 here would quantize
	# heliocentric values before the camera-relative rendering boundary.
	var cp: float = cos(peri)
	var sp: float = sin(peri)
	var x1: float = cp*x - sp*z
	var z1: float = sp*x + cp*z
	var ci: float = cos(i)
	var si: float = sin(i)
	var y2: float = -si*z1
	var z2: float = ci*z1
	var cn: float = cos(node)
	var sn: float = sin(node)
	var x3: float = cn*x1 + sn*z2
	var z3: float = -sn*x1 + cn*z2
	return PrecisionCoordinates.Coordinate.new(x3, y2, z3)
