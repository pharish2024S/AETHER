extends SceneTree
## Exercise the real destination buttons' camera handoff with time running.
const Nav = preload("res://world/navigation_controller.gd")
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", message)

func press(app, code: int) -> void:
    var key := InputEventKey.new()
    key.pressed = true
    key.keycode = code
    app._unhandled_input(key)

func centered(cam: Camera3D, body: MeshInstance3D) -> bool:
    return cam.is_position_in_frustum(body.position) and \
        cam.unproject_position(body.position).distance_to(root.get_visible_rect().size * 0.5) < 1.0

func run() -> void:
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    app.paused = false
    app.day = 166.0 / 1440.0
    app.update_bodies()
    var cam: Camera3D = app.camera
    var mouse := InputEventMouseMotion.new()
    mouse.relative = Vector2(160, -80)
    for id in ["earth", "moon", "sun", "jupiter", "io", "europa", "ganymede", "callisto"]:
        var body: MeshInstance3D = app.unified_meshes[id]
        app.travel_destination(id)
        check(app.travel.is_traveling() and app.navigation.mode == Nav.Mode.ORBIT, id + " automatic travel")
        var last_size := -1.0
        var growth := 0.0
        var visible_seconds := 0.0
        var last_rotation := cam.quaternion
        var max_turn := 0.0
        var dt := 1.0 / 60.0
        for frame in 1900:
            if not app.travel.is_traveling():
                break
            app._unhandled_input(mouse)
            app._process(dt)
            var distance := cam.position.distance_to(body.position)
            var size := body.scale.x / (distance * tan(deg_to_rad(cam.fov) * 0.5))
            if last_size >= 0.0:
                growth = maxf(growth, absf(size - last_size))
            if size > 0.05 and cam.is_position_in_frustum(body.position):
                visible_seconds += dt
            max_turn = maxf(max_turn, rad_to_deg(last_rotation.angle_to(cam.quaternion)))
            last_rotation = cam.quaternion
            last_size = size
        check(visible_seconds > 1.0 and growth < 0.04, id + " gradual approach")
        check(max_turn < 4.0, id + " no camera snap")
        check(not app.travel.is_traveling() and app.watching and app.navigation.mode == Nav.Mode.ORBIT,
            id + " finishes in orbit mode")
        check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, id + " cursor available")
        check(centered(cam, body) and app.navigation.current_speed_km_s == 0.0, id + " settled and centered")
        var pose := cam.transform
        for frame in 120:
            app._unhandled_input(mouse)
            app._process(dt)
        check(cam.transform.is_equal_approx(pose) and centered(cam, body), id + " ignores passive mouse movement")
        var distance_before := cam.position.distance_to(body.position)
        mouse.button_mask = MOUSE_BUTTON_MASK_RIGHT
        app._unhandled_input(mouse)
        mouse.button_mask = 0
        check(centered(cam, body) and cam.position.distance_to(pose.origin) > 0.01 and
            absf(distance_before - cam.position.distance_to(body.position)) < 0.001, id + " intentional orbit")
        var wheel := InputEventMouseButton.new()
        wheel.pressed = true
        wheel.button_index = MOUSE_BUTTON_WHEEL_UP
        app._unhandled_input(wheel)
        check(centered(cam, body) and cam.position.distance_to(body.position) < distance_before,
            id + " intentional zoom")
    press(app, KEY_F)
    check(not app.watching and app.navigation.mode == Nav.Mode.FREE, "explicit free flight")
    app.travel_destination("earth")
    app._process(0.1)
    check(app.watching and app.navigation.mode == Nav.Mode.ORBIT, "travel releases free flight")
    press(app, KEY_X)
    check(not app.travel.is_traveling() and app.watching and app.navigation.current_speed_km_s == 0, "X stops")
    app.travel_destination("moon")
    app._process(0.1)
    press(app, KEY_F)
    check(not app.travel.is_traveling() and not app.watching and app.navigation.mode == Nav.Mode.FREE, "F takeover")
    app.travel_destination("jupiter")
    app._process(0.1)
    press(app, KEY_W)
    check(not app.travel.is_traveling() and not app.watching and app.navigation.mode == Nav.Mode.FREE, "W takeover")
    press(app, KEY_O)
    check(app.planet.visible and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "O observer")
    print(checks, " arrival checks, ", failures, " failures")
    quit(1 if failures else 0)
