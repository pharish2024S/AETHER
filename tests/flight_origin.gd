extends SceneTree
## Exercise a local camera paired with a heliocentric body list. No GUI required.
const Controller = preload("res://world/navigation_controller.gd")
const Simulation = preload("res://world/simulation.gd")
const Coordinate = preload("res://world/precision.gd").Coordinate
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", message)

func _init() -> void:
    call_deferred("run")

func check_origin(sim: CelestialSimulation, name: String, radius: float, offset: Vector3) -> void:
    var nav := Controller.new()
    var cam := Camera3D.new()
    root.add_child(cam)
    cam.position = offset
    var origin: Coordinate = sim.position_of(name.to_lower())
    var catalog: Array[Dictionary] = [
        {"name":"Sun", "radius_km":695700.0, "position_km":sim.position_of("sun")},
        {"name":name, "radius_km":radius, "position_km":origin}]
    nav.configure_frame(cam, radius, cam.position, origin, catalog)
    nav.sync_from_camera()
    nav.set_target_body(1)
    nav.enter_free()
    var expected: float = (offset.length()-1.0) * radius
    print(name, " / nearest ", nav.nearest_name, " / altitude km ", nav.nearest_surface_distance_km,
        " / selected ", nav.format_speed(nav.selected_speed_km_s))
    check(nav.nearest_name == name, name + " nearest at entry")
    check(absf(nav.target_surface_distance_km - expected) < 0.05, name + " surface distance")
    check(absf(nav.selected_speed_km_s - expected / nav.auto_approach_seconds) < 0.01, name + " automatic speed")
    for _step in 120:
        nav.tick(1.0/60.0, Vector3.ZERO)
    check(cam.position.distance_to(offset) < 0.00001, name + " no idle jump")
    check(nav.current_speed_km_s == 0.0, name + " zero input")
    var before: Coordinate = nav.position_km
    for _step in 5:
        nav.exit_free()
        nav.sync_from_camera()
        nav.enter_free()
        nav.sync_to_camera()
    check(nav.position_km.subtract(before).length() < 0.01, name + " round trip")
    nav.exit_free()
    cam.free()

func press(app, code: int) -> void:
    var key := InputEventKey.new()
    key.keycode = code
    key.pressed = true
    app._unhandled_input(key)

func run() -> void:
    var sim := Simulation.new()
    sim.set_time(166.0 * 60.0) # D000 02:46
    var framing := Controller.new().perspective_distance_for_orthographic(4.25,56.0,1.6)
    check_origin(sim,"Jupiter",71492.0,Vector3(0,0,framing))
    check_origin(sim,"Earth",6378.1,Vector3(1,-2,3))
    check_origin(sim,"Moon",1737.4,Vector3(-2,0.5,-3))
    # Also exercise the actual F key route; checking only the instant of the
    # projection change misses the first navigation tick.
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.paused = true
    app.day = 166.0/1440.0
    app.update_bodies()
    await process_frame
    press(app, KEY_F)
    for _i in 10:
        await process_frame
    var cam := root.get_camera_3d()
    check(app.navigation.mode == Controller.Mode.FREE,"F entered free flight")
    check(app.navigation.target_name.to_lower() == "jupiter" and app.navigation.target_surface_distance_km > 0.0 and app.navigation.target_surface_distance_km < 500000.0, "Jupiter remains the framed target")
    check(app.navigation.nearest_name.to_lower() != "sun" and app.navigation.nearest_surface_distance_km > 0.0, "not inside the Sun")
    check(app.navigation.current_speed_km_s == 0.0,"idle after F")
    check(app.planet.is_visible_in_tree() and cam.is_position_in_frustum(app.planet.global_position),
        "Jupiter visible in active frustum")
    var center: Vector2 = cam.unproject_position(app.planet.global_position)
    check(center.distance_to(root.get_visible_rect().size*0.5) < 2.0,"Jupiter centered after idle ticks")
    app.set_process(false)
    app.paused = false
    var entry: Vector3 = cam.position
    for _i in 120:
        app._process(1.0 / 60.0)
    check(cam.position.distance_to(entry) < 0.00001, "clock advances without moving local eye")
    check(app.navigation.render_origin_km.subtract(app.simulation.position_of("jupiter")).length() < 0.01,
        "Jupiter frame follows the clock")
    press(app, KEY_F)
    check(app.watching and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "F returns to observer")

    app.select_destination("earth")
    press(app, KEY_G)
    check(app.travel.is_traveling() and cam.projection == Camera3D.PROJECTION_PERSPECTIVE,
        "G starts perspective travel from the observer")
    for _i in 360:
        app._process(1.0 / 30.0)
    var earth: MeshInstance3D = app.unified_meshes["earth"]
    check(not app.travel.is_traveling() and earth.is_visible_in_tree() and cam.is_position_in_frustum(earth.position),
        "Earth remains in view after arrival with time running")
    check(cam.unproject_position(earth.position).distance_to(root.get_visible_rect().size*0.5) < 2.0,
        "Earth stays centered")
    var relative: Vector3 = cam.position - earth.position
    for _i in 2:
        press(app, KEY_F)
        app._process(0.1)
        check((cam.position - earth.position).distance_to(relative) < 0.0001,
            "F retains destination framing")
    press(app, KEY_O)
    press(app, KEY_F)
    app._process(0.1)
    check(cam.position.distance_to(entry) < 0.0001 and app.planet.is_visible_in_tree()
        and not earth.is_visible_in_tree(), "O then F restores the original Jupiter scale")
    app.travel_destination("sun")
    app._process(0.5)
    press(app, KEY_X)
    app._process(0.1)
    check(not app.travel.is_traveling() and app.navigation.current_speed_km_s == 0, "X stops travel")
    app.travel_destination("moon")
    app._process(0.1)
    press(app, KEY_T)
    press(app, KEY_3)
    app._process(0.1)
    check(not app.travel.is_traveling() and not earth.is_visible_in_tree() and app.solar.camera.current
        and app.solar.target == 2, "T during travel restores solar controls and Sun access")
    press(app, KEY_T)
    press(app, KEY_F)
    app._process(0.1)
    check(cam.current and app.planet.is_visible_in_tree() and cam.position.distance_to(entry) < 0.0001,
        "T then F returns to Jupiter")
    press(app, KEY_O)
    cam.size = 0.2
    press(app, KEY_F)
    app._process(0.1)
    check(cam.position.length() > 1.0, "maximum zoom stays outside Jupiter")
    print(checks," frame checks, ",failures," failures")
    quit(1 if failures else 0)
