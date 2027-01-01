extends RefCounted
## JPL mean elements for sandbox orbits. See docs/moons.md for frames and credits.
const FLIGHTS := {
    "phobos": {
        "name": "Phobos",
        "classification": "natural_satellite",
        "parent_id": "mars",
        "physical": {"radius_km": 11.08, "mass_kg": 1.0618342e+16, "rotational_period_seconds": 27535.68, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 9375.0, "eccentricity": 0.015, "inclination_deg": 1.1, "longitude_ascending_node_deg": 169.2, "argument_of_periapsis_deg": 216.3, "mean_anomaly_at_epoch_rad": 3.3108895910332428, "orbital_period_seconds": 27535.68, "reference_plane": "Laplace", "plane_ra": 317.7, "plane_dec": 52.9},
        "rendering": {"texture": "res://assets/moons/phobos.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL MAR099 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "deimos": {
        "name": "Deimos",
        "classification": "natural_satellite",
        "parent_id": "mars",
        "physical": {"radius_km": 6.2, "mass_kg": 1441349700000000.0, "rotational_period_seconds": 109080.0, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 23457.0, "eccentricity": 0.0, "inclination_deg": 1.8, "longitude_ascending_node_deg": 54.3, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 3.5779249665883754, "orbital_period_seconds": 109080.0, "reference_plane": "Laplace", "plane_ra": 316.6, "plane_dec": 53.5},
        "rendering": {"texture": "res://assets/moons/deimos.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL MAR099 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "amalthea": {
        "name": "Amalthea",
        "classification": "natural_satellite",
        "parent_id": "jupiter",
        "physical": {"radius_km": 83.5, "mass_kg": 2.4655769144e+18, "rotational_period_seconds": 43192.9152, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 181400.0, "eccentricity": 0.003, "inclination_deg": 0.4, "longitude_ascending_node_deg": 282.9, "argument_of_periapsis_deg": 180.1, "mean_anomaly_at_epoch_rad": 5.420992656694388, "orbital_period_seconds": 43192.9152, "reference_plane": "Laplace", "plane_ra": 268.1, "plane_dec": 64.5},
        "rendering": {"texture": "res://assets/moons/amalthea.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL JUP365 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "himalia": {
        "name": "Himalia",
        "classification": "natural_satellite",
        "parent_id": "jupiter",
        "physical": {"radius_km": 85.0, "mass_kg": 2.2706501056e+18, "rotational_period_seconds": 21592137.6, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 11439000.0, "eccentricity": 0.16, "inclination_deg": 28.4, "longitude_ascending_node_deg": 64.2, "argument_of_periapsis_deg": 321.1, "mean_anomaly_at_epoch_rad": 1.36659280431156, "orbital_period_seconds": 21592137.6, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/himalia.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL JUP347 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "mimas": {
        "name": "Mimas",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 198.2, "mass_kg": 3.7509401735e+19, "rotational_period_seconds": 81425.2608, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 186000.0, "eccentricity": 0.02, "inclination_deg": 1.6, "longitude_ascending_node_deg": 66.2, "argument_of_periapsis_deg": 160.4, "mean_anomaly_at_epoch_rad": 4.80489143074039, "orbital_period_seconds": 81425.2608, "reference_plane": "Laplace", "plane_ra": 40.6, "plane_dec": 83.5},
        "rendering": {"texture": "res://assets/moons/mimas.jpg", "radius_scale": 1.0, "illustrated": false, "model": "res://assets/moons/mimas.obj"},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "enceladus": {
        "name": "Enceladus",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 252.1, "mass_kg": 1.080318535277e+20, "rotational_period_seconds": 118386.8352, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 238400.0, "eccentricity": 0.005, "inclination_deg": 0.0, "longitude_ascending_node_deg": 0.0, "argument_of_periapsis_deg": 119.5, "mean_anomaly_at_epoch_rad": 0.9948376736367679, "orbital_period_seconds": 118386.8352, "reference_plane": "Laplace", "plane_ra": 40.6, "plane_dec": 83.5},
        "rendering": {"texture": "res://assets/moons/enceladus.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "tethys": {
        "name": "Tethys",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 531.1, "mass_kg": 6.174959171748e+20, "rotational_period_seconds": 163106.0928, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 295000.0, "eccentricity": 0.001, "inclination_deg": 1.1, "longitude_ascending_node_deg": 273.0, "argument_of_periapsis_deg": 335.3, "mean_anomaly_at_epoch_rad": 0.0, "orbital_period_seconds": 163106.0928, "reference_plane": "Laplace", "plane_ra": 40.6, "plane_dec": 83.5},
        "rendering": {"texture": "res://assets/moons/tethys.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "dione": {
        "name": "Dione",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 561.4, "mass_kg": 1.0954867177082e+21, "rotational_period_seconds": 236469.5424, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 377700.0, "eccentricity": 0.002, "inclination_deg": 0.0, "longitude_ascending_node_deg": 0.0, "argument_of_periapsis_deg": 116.0, "mean_anomaly_at_epoch_rad": 3.7000980142279785, "orbital_period_seconds": 236469.5424, "reference_plane": "Laplace", "plane_ra": 40.6, "plane_dec": 83.5},
        "rendering": {"texture": "res://assets/moons/dione.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "rhea": {
        "name": "Rhea",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 763.5, "mass_kg": 2.3064853243037e+21, "rotational_period_seconds": 390312.2592, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 527200.0, "eccentricity": 0.001, "inclination_deg": 0.3, "longitude_ascending_node_deg": 133.7, "argument_of_periapsis_deg": 44.3, "mean_anomaly_at_epoch_rad": 0.5497787143782138, "orbital_period_seconds": 390312.2592, "reference_plane": "Laplace", "plane_ra": 40.6, "plane_dec": 83.5},
        "rendering": {"texture": "res://assets/moons/rhea.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "titan": {
        "name": "Titan",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 2574.76, "mass_kg": 1.345180333518122e+23, "rotational_period_seconds": 1377686.7072, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 1221900.0, "eccentricity": 0.029, "inclination_deg": 0.3, "longitude_ascending_node_deg": 78.6, "argument_of_periapsis_deg": 78.3, "mean_anomaly_at_epoch_rad": 0.20420352248333654, "orbital_period_seconds": 1377686.7072, "reference_plane": "Laplace", "plane_ra": 36.4, "plane_dec": 84.0},
        "rendering": {"texture": "res://assets/moons/titan.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "hyperion": {
        "name": "Hyperion",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 135.0, "mass_kg": 5.5509941117e+18, "rotational_period_seconds": 1838303.2512, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 1481500.0, "eccentricity": 0.105, "inclination_deg": 0.6, "longitude_ascending_node_deg": 87.1, "argument_of_periapsis_deg": 214.0, "mean_anomaly_at_epoch_rad": 2.1450096507010312, "orbital_period_seconds": 1838303.2512, "reference_plane": "Laplace", "plane_ra": 40.2, "plane_dec": 83.6},
        "rendering": {"texture": "res://assets/moons/hyperion.jpg", "radius_scale": 1.0, "illustrated": false, "model": "res://assets/moons/hyperion.obj"},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "iapetus": {
        "name": "Iapetus",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 734.3, "mass_kg": 1.8056591702501e+21, "rotational_period_seconds": 6854198.5728, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 3561700.0, "eccentricity": 0.028, "inclination_deg": 7.6, "longitude_ascending_node_deg": 86.5, "argument_of_periapsis_deg": 254.5, "mean_anomaly_at_epoch_rad": 1.3055062804917585, "orbital_period_seconds": 6854198.5728, "reference_plane": "Laplace", "plane_ra": 288.7, "plane_dec": 78.9},
        "rendering": {"texture": "res://assets/moons/iapetus.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "phoebe": {
        "name": "Phoebe",
        "classification": "natural_satellite",
        "parent_id": "saturn",
        "physical": {"radius_km": 106.5, "mass_kg": 8.3123323794e+18, "rotational_period_seconds": 47546257.824, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 12929400.0, "eccentricity": 0.164, "inclination_deg": 175.2, "longitude_ascending_node_deg": 192.7, "argument_of_periapsis_deg": 240.3, "mean_anomaly_at_epoch_rad": 5.375614096142535, "orbital_period_seconds": 47546257.824, "reference_plane": "Laplace", "plane_ra": 276.0, "plane_dec": 67.5},
        "rendering": {"texture": "res://assets/moons/phoebe.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL SAT441 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "ariel": {
        "name": "Ariel",
        "classification": "natural_satellite",
        "parent_id": "uranus",
        "physical": {"radius_km": 578.9, "mass_kg": 1.2510675276808e+21, "rotational_period_seconds": 217760.7456, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 190929.0, "eccentricity": 0.001, "inclination_deg": 0.0, "longitude_ascending_node_deg": 0.0, "argument_of_periapsis_deg": 9.6, "mean_anomaly_at_epoch_rad": 3.3772121026090276, "orbital_period_seconds": 217760.7456, "reference_plane": "equatorial", "plane_ra": 257.311, "plane_dec": -15.175},
        "rendering": {"texture": "res://assets/moons/ariel.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL URA182 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "umbriel": {
        "name": "Umbriel",
        "classification": "natural_satellite",
        "parent_id": "uranus",
        "physical": {"radius_km": 584.7, "mass_kg": 1.2750400791094e+21, "rotational_period_seconds": 358056.8928, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 265986.0, "eccentricity": 0.004, "inclination_deg": 0.1, "longitude_ascending_node_deg": 174.8, "argument_of_periapsis_deg": 183.4, "mean_anomaly_at_epoch_rad": 4.4156830075456535, "orbital_period_seconds": 358056.8928, "reference_plane": "equatorial", "plane_ra": 257.311, "plane_dec": -15.175},
        "rendering": {"texture": "res://assets/moons/umbriel.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL URA182 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "titania": {
        "name": "Titania",
        "classification": "natural_satellite",
        "parent_id": "uranus",
        "physical": {"radius_km": 788.9, "mass_kg": 3.3996074494704e+21, "rotational_period_seconds": 752187.0816, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 436298.0, "eccentricity": 0.002, "inclination_deg": 0.1, "longitude_ascending_node_deg": 29.5, "argument_of_periapsis_deg": 184.0, "mean_anomaly_at_epoch_rad": 1.1885692206081384, "orbital_period_seconds": 752187.0816, "reference_plane": "equatorial", "plane_ra": 257.311, "plane_dec": -15.175},
        "rendering": {"texture": "res://assets/moons/titania.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL URA182 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "oberon": {
        "name": "Oberon",
        "classification": "natural_satellite",
        "parent_id": "uranus",
        "physical": {"radius_km": 761.4, "mass_kg": 3.0759780051841e+21, "rotational_period_seconds": 1163223.6768, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 583511.0, "eccentricity": 0.002, "inclination_deg": 0.1, "longitude_ascending_node_deg": 76.8, "argument_of_periapsis_deg": 132.2, "mean_anomaly_at_epoch_rad": 2.506292805863857, "orbital_period_seconds": 1163223.6768, "reference_plane": "equatorial", "plane_ra": 257.311, "plane_dec": -15.175},
        "rendering": {"texture": "res://assets/moons/oberon.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL URA182 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "miranda": {
        "name": "Miranda",
        "classification": "natural_satellite",
        "parent_id": "uranus",
        "physical": {"radius_km": 235.8, "mass_kg": 6.44262319644e+19, "rotational_period_seconds": 122124.5856, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 129846.0, "eccentricity": 0.001, "inclination_deg": 4.4, "longitude_ascending_node_deg": 100.9, "argument_of_periapsis_deg": 154.8, "mean_anomaly_at_epoch_rad": 1.2740903539558606, "orbital_period_seconds": 122124.5856, "reference_plane": "equatorial", "plane_ra": 257.311, "plane_dec": -15.175},
        "rendering": {"texture": "res://assets/moons/miranda.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL URA182 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "triton": {
        "name": "Triton",
        "classification": "natural_satellite",
        "parent_id": "neptune",
        "physical": {"radius_km": 1352.6, "mass_kg": 2.1402925550245e+22, "rotational_period_seconds": 507962.88, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 354800.0, "eccentricity": 0.0, "inclination_deg": 157.3, "longitude_ascending_node_deg": 177.7, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 1.0995574287564276, "orbital_period_seconds": 507962.88, "reference_plane": "equatorial", "plane_ra": 299.36, "plane_dec": 43.46},
        "rendering": {"texture": "res://assets/moons/triton.jpg", "radius_scale": 1.0, "illustrated": false},
        "scientific": {"source": "JPL NEP098 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "nereid": {
        "name": "Nereid",
        "classification": "natural_satellite",
        "parent_id": "neptune",
        "physical": {"radius_km": 170.0, "mass_kg": null, "rotational_period_seconds": 31115494.5696, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 5513900.0, "eccentricity": 0.751, "inclination_deg": 5.1, "longitude_ascending_node_deg": 319.5, "argument_of_periapsis_deg": 296.8, "mean_anomaly_at_epoch_rad": 5.558873667601939, "orbital_period_seconds": 31115494.5696, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/nereid.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL NEP105 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "proteus": {
        "name": "Proteus",
        "classification": "natural_satellite",
        "parent_id": "neptune",
        "physical": {"radius_km": 208.0, "mass_kg": 3.87069805073e+19, "rotational_period_seconds": 97018.56, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 117700.0, "eccentricity": 0.001, "inclination_deg": 0.6, "longitude_ascending_node_deg": 355.5, "argument_of_periapsis_deg": 357.2, "mean_anomaly_at_epoch_rad": 5.1906091954311355, "orbital_period_seconds": 97018.56, "reference_plane": "equatorial", "plane_ra": 299.36, "plane_dec": 43.46},
        "rendering": {"texture": "res://assets/moons/proteus.jpg", "radius_scale": 1.0, "illustrated": true},
        "scientific": {"source": "JPL NEP098 mean elements and satellite parameters", "approximation": "Fixed ellipse, illustrative spin and surface", "initial_conditions": "synthetic epoch"}
    },
    "charon": {
        "name": "Charon",
        "classification": "natural_satellite",
        "parent_id": "pluto",
        "physical": {"radius_km": 606.0, "mass_kg": null, "rotational_period_seconds": 551855.9808, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 19600.0, "eccentricity": 0.0, "inclination_deg": 112.8, "longitude_ascending_node_deg": 227.4, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 0.08726646259971647, "orbital_period_seconds": 551855.9808, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/nasa/charon.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 1.0, 1.0], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, PLU060", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "styx": {
        "name": "Styx",
        "classification": "natural_satellite",
        "parent_id": "pluto",
        "physical": {"radius_km": 5.2, "mass_kg": null, "rotational_period_seconds": 1741824.0, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 43200.0, "eccentricity": 0.025, "inclination_deg": 112.8, "longitude_ascending_node_deg": 227.4, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 1.5707963267948966, "orbital_period_seconds": 1741824.0, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/nereid.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 0.55, 0.65], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, PLU060", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "nix": {
        "name": "Nix",
        "classification": "natural_satellite",
        "parent_id": "pluto",
        "physical": {"radius_km": 18.0, "mass_kg": null, "rotational_period_seconds": 2147040.0000000005, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 49300.0, "eccentricity": 0.025, "inclination_deg": 112.8, "longitude_ascending_node_deg": 227.4, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 2.548180707911721, "orbital_period_seconds": 2147040.0, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/proteus.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 0.63, 0.81], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, PLU060", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "kerberos": {
        "name": "Kerberos",
        "classification": "natural_satellite",
        "parent_id": "pluto",
        "physical": {"radius_km": 6.0, "mass_kg": null, "rotational_period_seconds": 2779488.0, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 58300.0, "eccentricity": 0.01, "inclination_deg": 112.8, "longitude_ascending_node_deg": 227.4, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 3.839724354387525, "orbital_period_seconds": 2779488.0, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/phoebe.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 0.52, 0.68], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, PLU060", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
    "hydra": {
        "name": "Hydra",
        "classification": "natural_satellite",
        "parent_id": "pluto",
        "physical": {"radius_km": 18.5, "mass_kg": null, "rotational_period_seconds": 3300480.0000000005, "axial_tilt_deg": 0.0},
        "orbit": {"semi_major_axis_km": 65200.0, "eccentricity": 0.009, "inclination_deg": 112.8, "longitude_ascending_node_deg": 227.4, "argument_of_periapsis_deg": 0.0, "mean_anomaly_at_epoch_rad": 5.201081170943102, "orbital_period_seconds": 3300480.0000000005, "reference_plane": "ecliptic"},
        "rendering": {"texture": "res://assets/moons/himalia.jpg", "radius_scale": 1.0, "shape_scale": [1.0, 0.59, 0.73], "illustrated": true},
        "scientific": {"source": "NASA/JPL Horizons, PLU060", "approximation": "Fixed sandbox ellipse, illustrative orientation and rotation", "initial_conditions": "Synthetic epoch in sandbox"},
    },
}
