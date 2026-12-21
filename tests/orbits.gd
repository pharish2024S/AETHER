extends SceneTree

const Model = preload("res://world/solar.gd")
var passed := 0
var failed := 0

func check(condition: bool, detail: String) -> void:
    if condition:
        passed += 1
    else:
        failed += 1
        printerr("FAIL ",detail)

func press(view, code: int) -> void:
    var input := InputEventKey.new()
    input.pressed = true
    input.keycode = code
    view._unhandled_input(input)

func _init() -> void:
    call_deferred("run")

func run() -> void:
    var view = load("res://main.tscn").instantiate()
    root.add_child(view)
    view.paused = true
    view.day = 3.25
    press(view, KEY_T)
    await process_frame
    await process_frame
    var solar = view.solar
    check(view.earth_mode and solar.camera.current and not view.ui.visible,"camera switched")
    check(solar.visible and not view.planet.visible and not view.sun.visible,"isolate lights and meshes")
    check(is_equal_approx(view.day,3.25),"clock preserved on entry")
    check(absf(solar.bodies[1].position.length() - Model.LUNAR_DISTANCE) < 0.001,"moon distance")
    check(absf(solar.bodies[2].position.length() - Model.AU) < 0.01,"solar distance")
    for i in 3:
        press(view,KEY_1+i)
        check(solar.target==i and solar.bodies[i].mesh.material.albedo_texture.get_width()>0,"texture")
        check(not solar.camera.is_position_behind(solar.bodies[i].position), "target visible")
    for i in 4:
        var before: float = view.day
        solar.panel.cues[i].pressed.emit()
        check(view.paused and view.day>before and view.day<=before+Model.CYCLE+0.0001,"forward skip")
        check(absf(Model.lit(view.day)-[0.0,0.5,1.0,0.5][i])<1e-6,"phase brightness")
        check(absf(Model.next_phase(view.day,i)-view.day-Model.CYCLE)<1e-6,"repeat selects next cycle")
        var to_eye: Vector3 = (solar.camera.position - solar.bodies[1].position).normalized()
        var sun_dir: Vector3 = solar.bodies[2].position.normalized()
        check(absf(0.5*(1.0+to_eye.dot(sun_dir))-Model.lit(view.day)) < 0.0001,"geometry matches readout")
    var origin: float = view.day
    press(view,KEY_P)
    solar.tick(12)
    check(absf(view.day-origin-Model.CYCLE/2)<0.0001,"midpoint")
    press(view,KEY_SPACE)
    var now: float = view.day
    solar.tick(10)
    check(view.day==now,"pause cycle")
    press(view,KEY_SPACE)
    solar.tick(12.1)
    check(view.paused and absf(view.day-origin-Model.CYCLE)<0.0001,"cycle completed")
    var end: float = view.day
    press(view,KEY_T)
    check(view.camera.current and not solar.visible and view.planet.visible,"return to Jupiter")
    check(view.day == end and view.report.start == end,"clock and report synchronized")
    view.home()
    check(view.report.events.size()==7,"original mission available")
    print(passed," orbital checks passed, ",failed," failures")
    quit(1 if failed else 0)
