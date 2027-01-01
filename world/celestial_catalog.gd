extends RefCounted
class_name CelestialCatalog

## Scientific input data is kept separate from rendering data.  Values marked
## synthetic are deliberately not presented as observations.
const Moons = preload("res://world/moon_data.gd")
const BASE := {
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
    "callisto": {"name":"Callisto", "classification":"natural_satellite", "parent_id":"jupiter", "physical":{"radius_km":2410.3,"mass_kg":1.0759e23,"rotational_period_seconds":1435044.0,"axial_tilt_deg":0.0}, "orbit":{"semi_major_axis_km":1882700.0,"eccentricity":0.0074,"inclination_deg":0.192,"longitude_ascending_node_deg":298.8,"argument_of_periapsis_deg":52.64,"mean_anomaly_at_epoch_rad":5.6051,"orbital_period_seconds":1435044.0}, "rendering":{"texture":"res://assets/observatory/callisto.jpg","radius_scale":1.0}, "scientific":{"source":"NASA/JPL rounded reference values","approximation":"parent-relative Keplerian orbit","initial_conditions":"synthetic epoch"}},
    "mercury": {
        "name": "Mercury", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 2440.53, "mass_kg": 3.302e+23,
            "rotational_period_seconds": 5067040.32, "axial_tilt_deg": 0.0352,
            "pole_ra": 281.0103, "pole_dec": 61.4155, "polar_ratio": 1.0000000},
        "orbit": {"semi_major_axis_km": 57909226.542, "eccentricity": 0.20563593, "inclination_deg": 7.00497902,
            "longitude_ascending_node_deg": 48.33076593, "argument_of_periapsis_deg": 29.12703035,
            "mean_anomaly_at_epoch_rad": 3.05070510787, "orbital_period_seconds": 7600543.8048},
        "rendering": {"texture": "res://assets/planets/mercury.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "venus": {
        "name": "Venus", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 6051.89, "mass_kg": 4.8685e+24,
            "rotational_period_seconds": 20996797.0176, "axial_tilt_deg": 177.3,
            "pole_ra": 272.76, "pole_dec": 67.16, "polar_ratio": 1.0000000},
        "orbit": {"semi_major_axis_km": 108209474.537, "eccentricity": 0.00677672, "inclination_deg": 3.39467605,
            "longitude_ascending_node_deg": 76.67984255, "argument_of_periapsis_deg": 54.92262463,
            "mean_anomaly_at_epoch_rad": 0.87923810005, "orbital_period_seconds": 19414149.0526},
        "rendering": {"texture": "res://assets/planets/venus.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "mars": {
        "name": "Mars", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 3396.19, "mass_kg": 6.4171e+23,
            "rotational_period_seconds": 88642.6632, "axial_tilt_deg": 25.19,
            "pole_ra": 317.269202, "pole_dec": 54.432516, "polar_ratio": 0.9941140},
        "orbit": {"semi_major_axis_km": 227943822.428, "eccentricity": 0.0933941, "inclination_deg": 1.84969142,
            "longitude_ascending_node_deg": 49.55953891, "argument_of_periapsis_deg": 286.49683150,
            "mean_anomaly_at_epoch_rad": 0.33842278969, "orbital_period_seconds": 59355072.0000},
        "rendering": {"texture": "res://assets/planets/mars.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "saturn": {
        "name": "Saturn", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 60268.0, "mass_kg": 5.6834e+26,
            "rotational_period_seconds": 38362.4, "axial_tilt_deg": 26.73,
            "pole_ra": 40.589, "pole_dec": 83.537, "polar_ratio": 0.9020376},
        "orbit": {"semi_major_axis_km": 1426666414.180, "eccentricity": 0.05386179, "inclination_deg": 2.48599187,
            "longitude_ascending_node_deg": 113.66242448, "argument_of_periapsis_deg": 338.93645383,
            "mean_anomaly_at_epoch_rad": -0.74428927300, "orbital_period_seconds": 929292307.2000},
        "rendering": {"texture": "res://assets/planets/saturn.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "uranus": {
        "name": "Uranus", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 25559.0, "mass_kg": 8.6813e+25,
            "rotational_period_seconds": 62064.0, "axial_tilt_deg": 97.77,
            "pole_ra": 257.311, "pole_dec": -15.175, "polar_ratio": 0.9770727},
        "orbit": {"semi_major_axis_km": 2870658170.656, "eccentricity": 0.04725744, "inclination_deg": 0.77263783,
            "longitude_ascending_node_deg": 74.01692503, "argument_of_periapsis_deg": 96.93735127,
            "mean_anomaly_at_epoch_rad": 2.48332127461, "orbital_period_seconds": 2651218560.0000},
        "rendering": {"texture": "res://assets/planets/uranus.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "neptune": {
        "name": "Neptune", "classification": "planet", "parent_id": "sun",
        "physical": {"radius_km": 24766.0, "mass_kg": 1.02409e+26,
            "rotational_period_seconds": 57996.0, "axial_tilt_deg": 28.32,
            "pole_ra": 299.36, "pole_dec": 43.46, "polar_ratio": 0.9828798},
        "orbit": {"semi_major_axis_km": 4498396417.009, "eccentricity": 0.00859048, "inclination_deg": 1.77004347,
            "longitude_ascending_node_deg": 131.78422574, "argument_of_periapsis_deg": 273.18053653,
            "mean_anomaly_at_epoch_rad": -1.74680915088, "orbital_period_seconds": 5200329600.0000},
        "rendering": {"texture": "res://assets/planets/neptune.jpg", "radius_scale": 1.0},
        "scientific": {"source": "JPL approximate elements and IAU poles", "approximation": "fixed Kepler ellipse and spin axis", "initial_conditions": "synthetic epoch"}
    },
    "ceres": {
        "name": "Ceres", "classification": "dwarf_planet", "parent_id": "sun",
        "physical": {"radius_km": 481.0, "mass_kg": 9.3835e20,
            "rotational_period_seconds": 32667.0, "axial_tilt_deg": 4.0},
        "orbit": {"semi_major_axis_km": 413884567.3, "eccentricity": 0.0798994910,
            "inclination_deg": 10.5861618, "longitude_ascending_node_deg": 80.2472471,
            "argument_of_periapsis_deg": 73.0662881, "mean_anomaly_at_epoch_rad": 5.545,
            "orbital_period_seconds": 145225506.8},
        "rendering": {"texture": "res://assets/nasa/ceres_pia20354.jpg", "radius_scale": 1.0,
            "shape_scale": [1.0, 1.0, 0.927], "illustrated": false},
        "scientific": {"source": "NASA/JPL Horizons API and Dawn", "approximation": "offline sandbox uses the JPL osculating elements at 2020-01-01 TDB; dated mode uses the bundled Horizons vectors", "initial_conditions": "JPL Horizons 2026-12-27 UT"}
    },
    "vesta": {
        "name": "Vesta", "classification": "asteroid", "parent_id": "sun",
        "physical": {"radius_km": 285.0, "mass_kg": 2.5908e20,
            "rotational_period_seconds": 19231.66, "axial_tilt_deg": 29.0},
        "orbit": {"semi_major_axis_km": 353205504.5, "eccentricity": 0.0902711615,
            "inclination_deg": 7.1439037, "longitude_ascending_node_deg": 103.6990038,
            "argument_of_periapsis_deg": 151.3848929, "mean_anomaly_at_epoch_rad": 2.371,
            "orbital_period_seconds": 114489391.2},
        "rendering": {"texture": "res://assets/nasa/vesta_pia17037.jpg", "radius_scale": 1.0,
            "shape_scale": [1.0, 1.0, 0.8035], "illustrated": false},
        "scientific": {"source": "NASA/JPL Horizons API and Dawn", "approximation": "offline sandbox uses the JPL osculating elements at 2020-01-01 TDB; dated mode uses the bundled Horizons vectors", "initial_conditions": "JPL Horizons 2026-12-27 UT"}
    },
    "pluto": {
        "name": "Pluto",
        "classification": "dwarf_planet",
        "parent_id": "sun",
        "physical": {"radius_km": 1188.3, "mass_kg": null, "rotational_period_seconds": 551854.8, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 5922374659.9531, "eccentricity": 0.2518378778576892, "inclination_deg": 17.14771140999114, "longitude_ascending_node_deg": 110.2923840543057, "argument_of_periapsis_deg": 113.7090015158565, "mean_anomaly_at_epoch_rad": 0.6751572943404882, "orbital_period_seconds": 7860820303.628652, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/nasa/pluto.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 1.0, 1.0], "illustrated": false},
        "scientific": {"source": "NASA/JPL Horizons, JPL SBDB", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "makemake": {
        "name": "Makemake",
        "classification": "dwarf_planet",
        "parent_id": "sun",
        "physical": {"radius_km": 715.0, "mass_kg": null, "rotational_period_seconds": 82175.76, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 6817314568.4929, "eccentricity": 0.1588889953992523, "inclination_deg": 29.02785603743067, "longitude_ascending_node_deg": 79.2948338209406, "argument_of_periapsis_deg": 297.0922733397207, "mean_anomaly_at_epoch_rad": 2.965977558015793, "orbital_period_seconds": 9708319314.11119, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/nasa/makemake.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 1.0, 1.0], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, JPL SBDB", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "haumea": {
        "name": "Haumea",
        "classification": "dwarf_planet",
        "parent_id": "sun",
        "physical": {"radius_km": 780.0, "mass_kg": null, "rotational_period_seconds": 14095.44, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 6441727731.1058, "eccentricity": 0.1944430148898797, "inclination_deg": 28.20847393040364, "longitude_ascending_node_deg": 121.7860561329425, "argument_of_periapsis_deg": 240.6905472508661, "mean_anomaly_at_epoch_rad": 3.895756612060132, "orbital_period_seconds": 8917181338.20726, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/nasa/haumea.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 0.48, 0.77], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, JPL SBDB", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "eris": {
        "name": "Eris",
        "classification": "dwarf_planet",
        "parent_id": "sun",
        "physical": {"radius_km": 1163.0, "mass_kg": null, "rotational_period_seconds": 93240.0, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 10162773801.2758, "eccentricity": 0.4382385347971672, "inclination_deg": 43.9258279471791, "longitude_ascending_node_deg": 36.00477044417249, "argument_of_periapsis_deg": 150.7949235840312, "mean_anomaly_at_epoch_rad": 3.6961611496472027, "orbital_period_seconds": 17670239678.28152, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/nasa/eris.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 1.0, 1.0], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, JPL SBDB", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
}

static var BODIES: Dictionary = BASE.merged(Moons.FLIGHTS)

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
