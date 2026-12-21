extends SceneTree
const Nav = preload("res://world/navigation_controller.gd")
const Model = preload("res://world/solar.gd")
var failures := 0
var checks := 0

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",detail)

func _init() -> void:
    call_deferred("run")

func press(app, key: int) -> void:
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = key
    app._unhandled_input(event)

func has_focus(app, idx: int, step: String) -> void:
    var s = app.solar
    var offset: Vector3 = s.camera.position - s.bodies[idx].position
    check(s.target == idx and app.navigation.mode == Nav.Mode.ORBIT, step + " focus")
    check(absf(offset.length()/Model.RADII[idx]-3.6)<0.001,step + " distance")
    check(offset.normalized().dot(s.camera.basis.z)>0.9999,step + " centered")
    check(app.navigation.nearest_name==Model.NAMES[idx],step + " telemetry")
    check(s.camera.current and not app.camera.current,step + " camera")

func run() -> void:
    var view = load("res://main.tscn").instantiate()
    root.add_child(view)
    view.paused = true
    view.day = 5.394493429
    view.update_bodies()
    press(view,KEY_F)
    press(view,KEY_T)
    await process_frame
    var s = view.solar
    check(view.navigation.mode==Nav.Mode.FREE,"flight after switch")
    check(not view.planet.visible and not view.moons[3].is_visible_in_tree(),"Jovian meshes hidden")
    check(absf(s.bodies[1].position.length()-Model.LUNAR_DISTANCE)<0.001,"lunar orbit")
    press(view,KEY_3)
    await process_frame
    has_focus(view,2,"Sun hotkey from flight")
    var btn: Button
    for child in s.panel.get_children():
        if child is Button and child.text.ends_with("Sun"):
            btn = child
    for i in 3:
        s.select(0)
        press(view,KEY_F)
        press(view,KEY_ESCAPE)
        btn.pressed.emit()
        await process_frame
        has_focus(view,2,"Sun button from flight")
        var pose: Vector3 = s.camera.position
        press(view,KEY_F)
        press(view,KEY_F)
        check(s.camera.position.distance_to(pose)<0.01,"Sun toggle preserves pose")
        press(view,KEY_F)
        press(view,KEY_2)
        has_focus(view,1,"Moon hotkey from flight")
        pose = s.camera.position
        press(view,KEY_F)
        press(view,KEY_F)
        check(s.camera.position.distance_to(pose)<0.001,"Moon toggle preserves pose")
        press(view,KEY_F)
        press(view,KEY_SPACE)
        check(not view.paused,"Space during flight")
        view.paused = true
        press(view,KEY_1)
        has_focus(view,0,"Earth hotkey from flight")
        press(view,KEY_F)
        press(view,KEY_HOME)
        check(view.day==0.0,"Home resets in flight")
        view.paused = true
        press(view,KEY_T)
        press(view,KEY_T)
        check(s.camera.current and not view.planet.is_visible_in_tree(),"round trip")
    print(checks, " controls checks, ",failures, " failures")
    quit(1 if failures else 0)
