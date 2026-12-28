extends RefCounted
class_name CelestialCatalog

## Scientific input data is kept separate from rendering data.  Values marked
## synthetic are deliberately not presented as observations.
const BODIES := {
    "sun": {
        "name": "Sun", "classification": "star", "parent_id": "",
        "physical": {"radius_km": 695700.0, "mass_kg": 1.98847e30,
            "rotational_period_seconds": 2160000.0, "axial_tilt_deg": 7.25},
        "orbit": {}, "rendering": {"texture": "res://assets/sun.png", "radius_scale": 1.0},
        "scientific": {"source": "IAU/JPL rounded reference values", "approximation": "rendering and epoch alignment are illustrative", "initial_conditions": "synthetic"}
    },
    "earth": {
        "name": "Earth", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 6378.1, "mass_kg": 5.9722e24,
            "rotational_period_seconds": 86164.0905, "axial_tilt_deg": 23.4393},
        "orbit": {"semi_major_axis_km": 149597870.7, "eccentricity": 0.0167, "inclination_deg": 0.0,
            "longitude_ascending_node_deg": 0.0, "argument_of_periapsis_deg": 102.9,
            "mean_anomaly_at_epoch_rad": 0.0, "orbital_period_seconds": 31558149.8},
        "rendering": {"texture": "res://assets/earth.jpg", "radius_scale": 1.0},
        "scientific": {"source": "NASA/JPL rounded reference values", "approximation": "Keplerian two-body orbit", "initial_conditions": "synthetic epoch"}
    },
    "moon": {
        "name": "Moon", "classification": "natural_satellite", "parent_id": "earth",
        "physical": {"radius_km": 1737.4, "mass_kg": 7.342e22,
            "rotational_period_seconds": 2360591.5, "axial_tilt_deg": 6.68},
        "orbit": {"semi_major_axis_km": 384400.0, "eccentricity": 0.0549, "inclination_deg": 5.145,
            "longitude_ascending_node_deg": 125.08, "argument_of_periapsis_deg": 318.15,
            "mean_anomaly_at_epoch_rad": 0.32, "orbital_period_seconds": 2360591.5},
        "rendering": {"texture": "res://assets/observatory/moon.jpg", "radius_scale": 1.0},
        "scientific": {"source": "NASA/JPL rounded reference values", "approximation": "parent-relative Keplerian orbit", "initial_conditions": "synthetic epoch"}
    },
    "jupiter": {
        "name": "Jupiter", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 71492.0, "mass_kg": 1.89813e27,
            "rotational_period_seconds": 35730.0, "axial_tilt_deg": 3.13},
        "orbit": {"semi_major_axis_km": 778479000.0, "eccentricity": 0.0489, "inclination_deg": 1.304,
            "longitude_ascending_node_deg": 100.5, "argument_of_periapsis_deg": 273.9,
            "mean_anomaly_at_epoch_rad": 0.0, "orbital_period_seconds": 374335776.0},
        "rendering": {"texture": "res://assets/observatory/jupiter.jpg", "radius_scale": 1.0},
        "scientific": {"source": "NASA/JPL rounded reference values", "approximation": "Keplerian two-body orbit", "initial_conditions": "synthetic epoch"}
    },
    "io": {"name":"Io", "classification":"natural_satellite", "parent_id":"jupiter", "physical":{"radius_km":1821.49,"mass_kg":8.9319e22,"rotational_period_seconds":152853.5,"axial_tilt_deg":0.05}, "orbit":{"semi_major_axis_km":421800.0,"eccentricity":0.0041,"inclination_deg":0.036,"longitude_ascending_node_deg":43.98,"argument_of_periapsis_deg":84.13,"mean_anomaly_at_epoch_rad":-0.238,"orbital_period_seconds":152853.5}, "rendering":{"texture":"res://assets/observatory/io.jpg","radius_scale":1.0}, "scientific":{"source":"NASA/JPL rounded reference values","approximation":"parent-relative Keplerian orbit","initial_conditions":"synthetic epoch"}},
    "europa": {"name":"Europa", "classification":"natural_satellite", "parent_id":"jupiter", "physical":{"radius_km":1560.8,"mass_kg":4.7998e22,"rotational_period_seconds":306822.0,"axial_tilt_deg":0.1}, "orbit":{"semi_major_axis_km":671100.0,"eccentricity":0.0094,"inclination_deg":0.466,"longitude_ascending_node_deg":219.1,"argument_of_periapsis_deg":88.97,"mean_anomaly_at_epoch_rad":0.146,"orbital_period_seconds":306822.0}, "rendering":{"texture":"res://assets/observatory/europa.jpg","radius_scale":1.0}, "scientific":{"source":"NASA/JPL rounded reference values","approximation":"parent-relative Keplerian orbit","initial_conditions":"synthetic epoch"}},
    "ganymede": {"name":"Ganymede", "classification":"natural_satellite", "parent_id":"jupiter", "physical":{"radius_km":2631.2,"mass_kg":1.4819e23,"rotational_period_seconds":617184.0,"axial_tilt_deg":0.33}, "orbit":{"semi_major_axis_km":1070400.0,"eccentricity":0.0013,"inclination_deg":0.177,"longitude_ascending_node_deg":63.55,"argument_of_periapsis_deg":192.4,"mean_anomaly_at_epoch_rad":1.5141,"orbital_period_seconds":617184.0}, "rendering":{"texture":"res://assets/observatory/ganymede.jpg","radius_scale":1.0}, "scientific":{"source":"NASA/JPL rounded reference values","approximation":"parent-relative Keplerian orbit","initial_conditions":"synthetic epoch"}},
    "callisto": {"name":"Callisto", "classification":"natural_satellite", "parent_id":"jupiter", "physical":{"radius_km":2410.3,"mass_kg":1.0759e23,"rotational_period_seconds":1435044.0,"axial_tilt_deg":0.0}, "orbit":{"semi_major_axis_km":1882700.0,"eccentricity":0.0074,"inclination_deg":0.192,"longitude_ascending_node_deg":298.8,"argument_of_periapsis_deg":52.64,"mean_anomaly_at_epoch_rad":5.6051,"orbital_period_seconds":1435044.0}, "rendering":{"texture":"res://assets/observatory/callisto.jpg","radius_scale":1.0}, "scientific":{"source":"NASA/JPL rounded reference values","approximation":"parent-relative Keplerian orbit","initial_conditions":"synthetic epoch"}}
}

static func ids() -> Array:
    return BODIES.keys()

static func get_body(body_id: String) -> Dictionary:
    return BODIES.get(body_id, {})

static func validate() -> Dictionary:
    var errors: Array[String] = []
    for id in BODIES:
        var body: Dictionary = BODIES[id]
        var parent: String = str(body.get("parent_id", ""))
        if parent != "" and not BODIES.has(parent):
            errors.append("%s references missing parent %s" % [id, parent])
        if float(body.physical.get("radius_km", 0.0)) <= 0.0:
            errors.append("%s has no positive radius" % id)
        if parent != "" and parent == id:
            errors.append("%s is its own parent" % id)
        var seen: Dictionary = {id: true}
        var cursor: String = parent
        while cursor != "":
            if seen.has(cursor):
                errors.append("circular parent relationship at %s" % id)
                break
            seen[cursor] = true
            cursor = str(BODIES.get(cursor, {}).get("parent_id", ""))
    return {"valid": errors.is_empty(), "errors": errors}
