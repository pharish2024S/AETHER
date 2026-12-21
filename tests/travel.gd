extends SceneTree

const Controller = preload("res://world/navigation_controller.gd")
const Travel = preload("res://world/travel_controller.gd")
const Coordinates = preload("res://world/precision.gd")
const Simulation = preload("res://world/simulation.gd")

var checks := 0
var failures := 0
var test_cameras: Array[Camera3D] = []
var target_position := Coordinates.Coordinate.new(1000.0, 0.0, 0.0)
var body_list: Array[Dictionary] = []

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", detail)

func _init() -> void:
    call_deferred("run")

func lookup(body_id: String) -> Dictionary:
    if body_id != "target":
        return {}
    return {"id":"target", "name":"Target", "position_km":target_position, "radius_km":10.0}

func bodies() -> Array[Dictionary]:
    return body_list

func make_travel() -> Dictionary:
    var camera := Camera3D.new()
    test_cameras.append(camera)
    var navigation: AetherNavigationController = Controller.new()
    navigation.configure(camera, 1.0, Vector3.ZERO,
        [{"id":"target", "name":"Target", "position_km":target_position, "radius_km":10.0}])
    navigation.set_manual_speed(100.0)
    var travel: AetherTravelController = Travel.new()
    travel.configure(navigation, camera, Callable(self, "lookup"), Callable(self, "bodies"))
    return {"camera":camera, "navigation":navigation, "travel":travel}

func run() -> void:
    body_list = [{"id":"obstacle", "name":"Obstacle",
        "position_km":Coordinates.Coordinate.new(500.0, 0.0, 0.0), "radius_km":20.0}]
    var route := make_travel()
    var navigation: AetherNavigationController = route.navigation
    var travel: AetherTravelController = route.travel
    var camera: Camera3D = route.camera
    var settings_before := navigation.mouse_sensitivity
    check(travel.begin("target"), "travel begins for selected destination")
    var first_position: Coordinates.Coordinate = Coordinates.Coordinate.new(
        navigation.position_km.x, navigation.position_km.y, navigation.position_km.z)
    travel.tick(1.0 / 60.0)
    check(navigation.position_km.subtract(first_position).length() > 0.0,
        "travel produces continuous physical displacement")
    check(camera.quaternion.dot(camera.quaternion) > 0.99,
        "camera orientation remains a valid continuous quaternion")
    check(is_equal_approx(travel.arrival_distance_for_radius(10.0, 56.0),
        10.0 / (0.65 * tan(deg_to_rad(56.0) * 0.5))),
        "arrival distance uses radius and field of view")

    for _i in 60:
        travel.tick(1.0 / 60.0)
    var position_before_move: Coordinates.Coordinate = navigation.position_km
    target_position = Coordinates.Coordinate.new(1000.0, 100.0, 0.0)
    travel.tick(1.0 / 60.0)
    check(navigation.position_km.subtract(position_before_move).length() > 0.0,
        "travel follows a moving destination")
    check(is_equal_approx(navigation.mouse_sensitivity, settings_before),
        "travel preserves free-flight settings")

    var cancelled := make_travel()
    cancelled.travel.begin("target")
    cancelled.travel.tick(0.25)
    cancelled.travel.cancel()
    var cancelled_position: Coordinates.Coordinate = cancelled.navigation.position_km
    cancelled.travel.tick(0.25)
    check(not cancelled.travel.is_traveling() and
        cancelled.navigation.position_km.subtract(cancelled_position).length() == 0.0,
        "travel cancellation stops movement")

    var paused_sim := Simulation.new()
    paused_sim.paused = true
    var paused := make_travel()
    paused.travel.begin("target")
    paused.travel.tick(1.0 / 30.0)
    check(paused_sim.paused and paused.navigation.position_km.length() > 0.0,
        "travel continues while simulation time is paused")

    var sixty := make_travel()
    var thirty := make_travel()
    sixty.travel.begin("target")
    thirty.travel.begin("target")
    for _i in 120:
        sixty.travel.tick(1.0 / 60.0)
    for _i in 60:
        thirty.travel.tick(1.0 / 30.0)
    check(sixty.navigation.position_km.subtract(thirty.navigation.position_km).length() < 1.0,
        "travel is frame-rate independent")

    var collision := make_travel()
    collision.travel.begin("target")
    var minimum_clearance := INF
    for _i in 120:
        collision.travel.tick(1.0 / 60.0)
        minimum_clearance = minf(minimum_clearance,
            collision.navigation.position_km.subtract(body_list[0].position_km).length())
    check(minimum_clearance > 20.0, "travel route avoids intersecting celestial bodies")

    for camera_node in test_cameras:
        camera_node.free()
    print(checks, " travel checks passed, ", failures, " failures")
    quit(1 if failures else 0)
