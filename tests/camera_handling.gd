extends SceneTree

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
    key.keycode = code
    key.pressed = true
    app._unhandled_input(key)

func strafe(app) -> void:
    var key := InputEventKey.new()
    key.keycode = KEY_A
    key.pressed = true
    Input.parse_input_event(key)
    Input.flush_buffered_events()
    for i in 4:
        app._process(1.0 / 60.0)
    key = key.duplicate()
    key.pressed = false
    Input.parse_input_event(key)
    Input.flush_buffered_events()
    check(app.navigation.current_speed_km_s > 0.0, "manual strafe registered")
    press(app, KEY_X)

func run() -> void:
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    var cam: Camera3D = app.camera
    var drag := InputEventMouseMotion.new()
    drag.relative = Vector2(120, -52)
    drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
    var before := cam.transform
    app._unhandled_input(drag)
    check(app.watching and app.navigation.mode == Nav.Mode.ORBIT, "Jupiter drag stays in observer")
    check(cam.projection == Camera3D.PROJECTION_ORTHOGONAL and
        not before.is_equal_approx(cam.transform), "drag changes the angle without switching projection")
    check(cam.basis.z.dot(cam.position.normalized()) > 0.99999, "Jupiter stays centered")
    if not app.watching:
        press(app, KEY_O)
    var scroll := InputEventMouseButton.new()
    scroll.button_index = MOUSE_BUTTON_WHEEL_UP
    scroll.pressed = true
    app._unhandled_input(scroll)
    var zoom := cam.size
    var pose := cam.transform
    press(app, KEY_F)
    app._process(0.05)
    check(cam.basis.is_equal_approx(pose.basis), "F retains angle")
    press(app, KEY_F)
    check(cam.transform.is_equal_approx(pose) and is_equal_approx(zoom, cam.size), "F round trip retains zoom and angle")
    press(app, KEY_O)
    check(cam.transform.is_equal_approx(before) and is_equal_approx(cam.size, 4.25), "O restores ATLAS")
    for id in ["earth", "moon", "io", "europa"]:
        app.travel_destination(id)
        app._process(40.0)
        var body: MeshInstance3D = app.unified_meshes[id]
        press(app, KEY_F)
        strafe(app)
        var offset := cam.position - body.position
        for i in 120:
            app._process(1.0 / 60.0)
        var drift := (cam.position - body.position).distance_to(offset) / body.scale.x
        print(id, " drift after X in body radii: ", drift)
        check(drift < 0.0001 and app.navigation.current_speed_km_s == 0.0, id + " stop holds relative position")
        # Release mouse look from an off-center pose. A wheel event must
        # not silently force the view back onto the center of the target.
        cam.rotate_y(0.15)
        var held := cam.transform
        press(app, KEY_F)
        app._unhandled_input(scroll)
        check(cam.transform.is_equal_approx(held), id + " no forced turn on release")
        press(app, KEY_G)
        app._process(35.0)
        check(app.can_orbit_arrival(), id + " explicit reframe")
        check(app.watching and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, id + " hands back cursor")
    press(app, KEY_T)
    for target in [1,2]:
        app.solar.select(target)
        press(app, KEY_F)
        var offset: Vector3 = app.solar.camera.position - app.solar.bodies[target].position
        for i in 120:
            app._process(1.0/60.0)
        var moved: Vector3 = app.solar.camera.position - app.solar.bodies[target].position
        check(moved.distance_to(offset) < 0.005, "solar target %d holds relative position" % target)
        press(app, KEY_F)
    print(checks," handling checks, ",failures," failures")
    quit(1 if failures else 0)
