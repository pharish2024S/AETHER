extends SceneTree

const Controller = preload("res://world/navigation_controller.gd")
const Coordinates = preload("res://world/precision.gd")
const Simulation = preload("res://world/simulation.gd")
var checks := 0
var failures := 0
var test_cameras: Array[Camera3D] = []

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", detail)

func _init() -> void:
    call_deferred("run")

func make_controller() -> AetherNavigationController:
    var result := Controller.new()
    var camera := Camera3D.new()
    camera.rotation = Vector3.ZERO
    test_cameras.append(camera)
    result.configure(camera, 1.0, Vector3.ZERO, [{"name":"Test body",
        "position_km": Coordinates.Coordinate.new(), "radius_km": 10.0}])
    result.inertia_seconds = 0.001
    result.enter_free()
    result.set_manual_speed(100.0)
    return result

func run() -> void:
    var sixty_hz := make_controller()
    var thirty_hz := make_controller()
    for _i in 120:
        sixty_hz.tick(1.0 / 60.0, Vector3(0, 0, -1))
    for _i in 60:
        thirty_hz.tick(1.0 / 30.0, Vector3(0, 0, -1))
    check(absf(sixty_hz.position_km.z - thirty_hz.position_km.z) < 1.0, "frame-rate independent movement")
    check(absf(sixty_hz.position_km.z) > 90.0, "forward movement in canonical km")

    var tap := make_controller()
    tap.auto_brake_enabled = false
    tap.inertia_seconds = Controller.MOVEMENT_ACCELERATION_SECONDS
    tap.tick(1.0 / 60.0, Vector3(0, 0, -1))
    check(tap.current_speed_km_s > tap.selected_speed_km_s * 0.1 and
        tap.current_speed_km_s < tap.selected_speed_km_s,
        "short forward tap accelerates responsively")

    var forward := make_controller()
    var lateral := make_controller()
    var vertical := make_controller()
    var diagonal := make_controller()
    for _i in 120:
        forward.tick(1.0 / 60.0, Vector3(0, 0, -1))
        lateral.tick(1.0 / 60.0, Vector3(1, 0, 0))
        vertical.tick(1.0 / 60.0, Vector3(0, 1, 0))
        diagonal.tick(1.0 / 60.0, Vector3(1, 0, -1))
    var forward_distance: float = absf(forward.position_km.z)
    var lateral_distance: float = absf(lateral.position_km.x)
    var vertical_distance: float = absf(vertical.position_km.y)
    check(absf(lateral_distance / forward_distance - Controller.LATERAL_SPEED_FACTOR) < 0.01,
        "lateral movement is 25 percent of forward speed")
    check(absf(vertical_distance / forward_distance - Controller.VERTICAL_SPEED_FACTOR) < 0.01,
        "vertical movement is 25 percent of forward speed")
    check(diagonal.current_speed_km_s <= diagonal.selected_speed_km_s,
        "diagonal movement cannot exceed selected speed")

    var release := make_controller()
    for _i in 60:
        release.tick(1.0 / 60.0, Vector3(0, 0, -1))
    var speed_before_release: float = release.current_speed_km_s
    for _i in 12:
        release.tick(1.0 / 60.0, Vector3.ZERO)
    check(speed_before_release > release.selected_speed_km_s * 0.5 and
        release.current_speed_km_s < release.selected_speed_km_s * 0.1,
        "released movement decelerates to rest within 0.2 seconds")

    var cancelled := make_controller()
    cancelled.tick(1.0 / 60.0, Vector3(0, 0, -1))
    cancelled.stop()
    var cancelled_position: Coordinates.Coordinate = Coordinates.Coordinate.new(
        cancelled.position_km.x, cancelled.position_km.y, cancelled.position_km.z)
    cancelled.tick(1.0 / 60.0, Vector3(0, 0, -1))
    check(cancelled.position_km.subtract(cancelled_position).length() == 0.0,
        "X blocks movement while keys remain held")
    cancelled.tick(1.0 / 60.0, Vector3.ZERO)
    cancelled.tick(1.0 / 60.0, Vector3(0, 0, -1))
    check(cancelled.position_km.subtract(cancelled_position).length() > 0.0,
        "movement resumes after keys are released")
    check(is_equal_approx(Controller.BOOST_MULTIPLIER, 10.0) and
        is_equal_approx(Controller.PRECISION_MULTIPLIER, 0.1),
        "boost and precision multipliers are configurable")

    var automatic_camera := Camera3D.new()
    test_cameras.append(automatic_camera)
    var automatic: AetherNavigationController = Controller.new()
    automatic.configure(automatic_camera, 1.0, Vector3(0, 0, 100),
        [{"name":"Automatic body", "position_km":Coordinates.Coordinate.new(),
        "radius_km":10.0}])
    automatic.enter_free()
    var automatic_speed: float = automatic.selected_speed_km_s
    automatic.adjust_speed(1)
    var manual_speed: float = automatic.selected_speed_km_s
    automatic.set_target_body(0)
    automatic.enter_free()
    check(manual_speed == automatic_speed * 2.0 and
        automatic.selected_speed_km_s == manual_speed and
        not automatic.auto_speed_enabled,
        "manual wheel speed overrides proximity speed")

    automatic.apply_settings({"movement_speed_multiplier":2.0,
        "lateral_speed_multiplier":0.5, "vertical_speed_multiplier":0.5,
        "acceleration_seconds":0.15, "deceleration_seconds":0.12,
        "mouse_sensitivity":0.004, "scroll_sensitivity":1.0})
    check(is_equal_approx(automatic.movement_speed_multiplier, 2.0) and
        is_equal_approx(automatic.lateral_speed_multiplier, 0.5) and
        is_equal_approx(automatic.inertia_seconds, 0.15) and
        is_equal_approx(automatic.deceleration_seconds, 0.12) and
        is_equal_approx(automatic.mouse_sensitivity, 0.004),
        "camera settings apply immediately")

    var framing := make_controller()
    var ortho_height := 4.25
    var fov := 56.0
    var aspect := 16.0 / 9.0
    var perspective_distance := framing.perspective_distance_for_orthographic(
        ortho_height, fov, aspect)
    var ortho_fraction := 2.0 / ortho_height
    var perspective_fraction := 1.0 / (perspective_distance *
        tan(deg_to_rad(fov) * 0.5))
    check(absf(perspective_fraction - ortho_fraction) / ortho_fraction < 0.02,
        "orthographic to perspective apparent size within 2 percent")

    var stationary := make_controller()
    stationary.camera.position = Vector3(0, 0, 20)
    stationary.sync_from_camera()
    stationary.auto_brake_enabled = false
    var stationary_before: Coordinates.Coordinate = Coordinates.Coordinate.new(
        stationary.position_km.x, stationary.position_km.y, stationary.position_km.z)
    stationary.enter_free()
    check(stationary.position_km.subtract(stationary_before).length() == 0.0,
        "stationary mode transition preserves target displacement")

    var rendered_before := stationary.camera.position
    stationary.tick(1.0 / 60.0, Vector3(0, 0, -1))
    check(stationary.position_km.subtract(stationary_before).length() > 0.0 and
        stationary.camera.position.distance_to(rendered_before) > 0.0,
        "movement changes authoritative and rendered positions")

    for context in [
        {"name":"Earth", "distance":20000.0, "radius":6378.1},
        {"name":"Jupiter", "distance":300000.0, "radius":71492.0},
        {"name":"Sun", "distance":1000000.0, "radius":695700.0},
        {"name":"Moon", "distance":10000.0, "radius":1737.4}]:
        var context_camera := Camera3D.new()
        test_cameras.append(context_camera)
        var context_controller: AetherNavigationController = Controller.new()
        context_controller.configure(context_camera, 1.0, Vector3(0, 0, context.distance),
            [{"name":context.name, "position_km":Coordinates.Coordinate.new(),
            "radius_km":context.radius}])
        context_controller.enter_free()
        var expected_speed: float = maxf(context.distance - context.radius, 1.0) / 7.0
        check(absf(context_controller.selected_speed_km_s - expected_speed) /
            maxf(expected_speed, 1.0) < 0.001, "context speed for " + context.name)

    var bounds := make_controller()
    bounds.adjust_speed(-100)
    check(is_equal_approx(bounds.selected_speed_km_s, Controller.MIN_SPEED_KM_S), "minimum speed clamp")
    bounds.adjust_speed(100)
    check(is_equal_approx(bounds.selected_speed_km_s, Controller.MAX_SPEED_KM_S), "maximum speed clamp")
    var selected_before := bounds.selected_speed_km_s
    bounds.adjust_speed(-1)
    check(is_equal_approx(bounds.selected_speed_km_s, selected_before / 2.0), "exponential speed step")
    bounds.selected_speed_km_s = Controller.MAX_SPEED_KM_S
    bounds.tick(1.0, Vector3(0, 0, -1))
    check(bounds.current_speed_km_s <= Controller.MAX_SPEED_KM_S, "boosted speed clamp")

    var transition := make_controller()
    transition.camera.position = Vector3(4.0, 2.0, 8.0)
    transition.sync_from_camera()
    var before: Coordinates.Coordinate = transition.position_km
    transition.exit_free()
    check(transition.mode == Controller.Mode.ORBIT and transition.position_km.subtract(before).length() == 0.0, "free/orbit transition pose")

    var paused_sim := Simulation.new()
    paused_sim.paused = true
    var paused_nav := make_controller()
    var nav_before: Coordinates.Coordinate = Coordinates.Coordinate.new(paused_nav.position_km.x, paused_nav.position_km.y, paused_nav.position_km.z)
    paused_nav.tick(1.0, Vector3(0, 0, -1))
    check(paused_sim.time_seconds == 0.0 and paused_nav.position_km.subtract(nav_before).length() > 0.0, "navigation independent of simulation pause")

    var astronomical := make_controller()
    astronomical.render_scale_km = 6378.1
    astronomical.position_km = Coordinates.Coordinate.new(149597870.7, 0.0, 0.0)
    astronomical.sync_to_camera()
    check(absf(astronomical.camera.position.x - 23455.0) < 1.0, "astronomical camera conversion")
    check(is_finite(astronomical.camera.position.x), "astronomical camera finite")

    var emergency := make_controller()
    emergency.tick(1.0, Vector3(0, 0, -1))
    emergency.stop()
    var stopped: Coordinates.Coordinate = emergency.position_km
    emergency.tick(1.0, Vector3.ZERO)
    check(emergency.position_km.subtract(stopped).length() == 0.0 and emergency.current_speed_km_s == 0.0, "emergency stop")

    check(Controller.format_speed(0.001) == "1.0 m/s", "HUD m/s formatting")
    check(Controller.format_speed(10.0) == "10.00 km/s", "HUD km/s formatting")
    check(Controller.format_speed(Controller.LIGHT_SPEED_KM_S) == "1.000c", "HUD light-speed formatting")
    check(Controller.format_distance(149597870.7) == "1.000 AU", "HUD AU formatting")
    check(Controller.format_distance(1000.0) == "1000.0 km", "HUD km formatting")

    var view = load("res://main.tscn").instantiate()
    root.add_child(view)
    await process_frame
    await process_frame
    var jupiter_center_before: Vector2 = view.camera.unproject_position(view.planet.position)
    var jupiter_edge_before: Vector2 = view.camera.unproject_position(
        view.planet.position + Vector3.RIGHT)
    var jupiter_size_before: float = jupiter_center_before.distance_to(jupiter_edge_before)
    view.toggle_view()
    var jupiter_center_after: Vector2 = view.camera.unproject_position(view.planet.position)
    var jupiter_edge_after: Vector2 = view.camera.unproject_position(
        view.planet.position + Vector3.RIGHT)
    var jupiter_size_after: float = jupiter_center_after.distance_to(jupiter_edge_after)
    check(absf(jupiter_size_after - jupiter_size_before) /
        maxf(jupiter_size_before, 0.001) < 0.02,
        "Jupiter apparent size preserved within 2 percent")
    check(jupiter_center_after.distance_to(jupiter_center_before) < 1.0,
        "Jupiter screen position preserved during mode transition")
    check(view.navigation.mode == Controller.Mode.FREE and not view.watching, "Jupiter free flight")
    view.toggle_system()
    await process_frame
    check(view.earth_mode and view.navigation.mode == Controller.Mode.FREE, "Earth environment preserves free flight")
    view.toggle_view()
    check(view.navigation.mode == Controller.Mode.ORBIT, "Earth free/orbit toggle")
    view.toggle_view()
    check(view.navigation.mode == Controller.Mode.FREE, "Earth free flight")
    view.toggle_system()
    check(not view.earth_mode and view.navigation.mode == Controller.Mode.ORBIT, "return to Jupiter orbit mode")

    for camera in test_cameras:
        camera.free()
    print(checks, " navigation checks passed, ", failures, " failures")
    quit(1 if failures else 0)
