extends SceneTree

const Catalog = preload("res://world/celestial_catalog.gd")
const Math = preload("res://world/orbital_math.gd")
const Coordinates = preload("res://world/precision.gd")
const Simulation = preload("res://world/simulation.gd")
const Scout = preload("res://atlas/scout.gd")
const Modes = preload("res://world/simulation_mode.gd")
const Context = preload("res://world/observation_context.gd")
const Provenance = preload("res://world/data_provenance.gd")
const Cache = preload("res://world/data_cache.gd")
const Registry = preload("res://world/provider_registry.gd")
const Provider = preload("res://world/data_provider.gd")
const TextureLayers = preload("res://world/texture_layers.gd")
const EventMonitor = preload("res://world/event_monitor.gd")
const EventDetector = preload("res://world/event_detector.gd")
var checks := 0
var failures := 0
var async_result: Dictionary = {}
var unavailable_result: Dictionary = {}
var event_result: Array = []

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", detail)

func capture_async(result: Dictionary) -> void:
    async_result = result

func capture_unavailable(result: Dictionary) -> void:
    unavailable_result = result

func capture_events(events: Array) -> void:
    event_result = events

func _init() -> void:
    call_deferred("run")

func run() -> void:
    var validation := Catalog.validate()
    check(validation.valid, "catalog validates")
    check(Catalog.ids().size() == 46, "Sun, eight planets, 31 moons, Ceres/Vesta and four outer dwarfs")
    check(Catalog.get_body("moon").parent_id == "earth", "moon parent")
    check(Catalog.get_body("jupiter").parent_id == "sun", "jupiter parent")
    check(Catalog.get_body("sun").orbit.is_empty(), "root body has no orbit")

    var sim := Simulation.new()
    var earth0 = sim.position_of("earth")
    var moon_relative = sim.position_of("moon").subtract(earth0)
    check(absf(moon_relative.length() - 384400.0) < 25000.0, "parent-relative lunar distance")
    check(sim.position_of("io").subtract(sim.position_of("jupiter")).length() > 400000.0, "parent-relative Jovian moon")

    var orbit := {"semi_major_axis_km":1000.0,"eccentricity":0.2,"inclination_deg":0.0,"longitude_ascending_node_deg":0.0,"argument_of_periapsis_deg":0.0,"mean_anomaly_at_epoch_rad":0.0,"orbital_period_seconds":100.0}
    var p0 = Math.orbit_position(orbit, 0.0)
    var p1 = Math.orbit_position(orbit, 100.0)
    check(p0.subtract(p1).length() < 1e-8, "orbital period consistency")
    var e := Math.solve_kepler(0.7, 0.2)
    check(absf(e - 0.7 - 0.2*sin(e)) < 1e-12, "Kepler equation")
    check(absf(Math.orbit_position(orbit, 0.0).length() - Math.orbit_position(orbit, 50.0).length()) > 1.0, "elliptical radius changes")

    sim.set_time(123456.789)
    var a = sim.position_of("ganymede")
    sim.set_time(123456.789)
    var b = sim.position_of("ganymede")
    check(a.subtract(b).length() == 0.0, "deterministic simulation")
    sim.set_time_scale(2.0)
    sim.advance(10.0)
    check(is_equal_approx(sim.time_seconds, 123476.789), "time acceleration")
    sim.reverse()
    sim.advance(10.0)
    check(is_equal_approx(sim.time_seconds, 123456.789), "time reversal")

    var far := Coordinates.Coordinate.new(778479000.123456, 0.000001, -0.987654)
    var origin := Coordinates.Coordinate.new(778479000.0, 0.0, -1.0)
    var relative := Coordinates.camera_relative(far, origin)
    check(absf(relative.x - 0.123456) < 0.00001 and absf(relative.z - 0.012346) < 0.00001, "camera-relative precision")
    check(Coordinates.camera_relative(origin, origin) == Vector3.ZERO, "camera-relative origin")

    var sandbox := Context.sandbox(1700000000.25)
    check(sandbox.mode == Modes.Mode.SANDBOX, "sandbox mode default")
    check(sandbox.utc_timestamp() == "2023-11-14T22:13:20", "UTC epoch formatting")
    check(Modes.is_valid(Modes.Mode.LIVE) and Modes.is_valid(Modes.Mode.HISTORICAL), "mode enum")
    sim.set_observation_context(sandbox)
    sim.set_time(10.0)
    check(is_equal_approx(sim.observation_unix_seconds(), 1700000010.25), "simulation observation epoch")

    var measured := Provenance.create("test-sensor", Provenance.InformationKind.MEASURED,
        100.0, 100.0, 60.0, "test://sensor")
    check(Provenance.is_fresh(measured, 120.0), "fresh provenance")
    check(not Provenance.is_fresh(measured, 161.0), "stale provenance")
    var cache := Cache.new()
    cache.put("earth", {"x": 1.0}, measured)
    check(cache.get_entry("earth", 120.0).payload.x == 1.0, "local cache payload")
    check(cache.get_entry("earth", 161.0).stale, "stale cache metadata")

    var registry := Registry.new()
    var physical := Provider.new()
    physical.provider_id = "physical-offline"
    physical.domain = "physical"
    var visual := Provider.new()
    visual.provider_id = "visual-offline"
    visual.domain = "visual"
    registry.register(physical)
    registry.register(visual)
    check(registry.physical_providers.size() == 1 and registry.visual_providers.size() == 1, "independent provider domains")
    registry.cache.put("cached", {"value": 42}, measured)
    registry.request_async("cached-request", {"cache_key": "cached"}, sandbox,
        Callable(self, "capture_async"))
    await process_frame
    await process_frame
    check(async_result.get("offline_fallback", false), "asynchronous offline fallback")
    registry.request_async("missing-request", {}, sandbox,
        Callable(self, "capture_unavailable"))
    await process_frame
    await process_frame
    check(not unavailable_result.get("ok", true), "asynchronous unavailable result")
    var layers := TextureLayers.new()
    layers.replace_layer("earth", "base", "res://assets/earth.jpg", measured, 0)
    layers.replace_layer("earth", "clouds", "cache://earth/clouds", measured, 10)
    check(layers.layers_for("earth").size() == 2, "replaceable texture layers")
    layers.replace_layer("earth", "clouds", "cache://earth/clouds-v2", measured, 10)
    check(layers.layers_for("earth")[1].texture == "cache://earth/clouds-v2", "texture layer replacement")
    var monitor := EventMonitor.new()
    monitor.register(EventDetector.new())
    monitor.events_detected.connect(capture_events)
    monitor.submit_snapshot({"body_id": "earth"}, sandbox)
    await process_frame
    check(event_result.is_empty(), "ATLAS monitoring boundary")

    # The new model must not silently rewrite the synthetic ATLAS fixture.
    var atlas_report := Scout.run(0.0)
    check(atlas_report.model == "jovian-demo-v1" and atlas_report.days == 30, "ATLAS fixture identity")
    check(atlas_report.events.size() == 7 and atlas_report.events[0].pair == "Io + Callisto", "ATLAS baseline regression")

    print(checks, " architecture checks passed, ", failures, " failures")
    quit(1 if failures else 0)
