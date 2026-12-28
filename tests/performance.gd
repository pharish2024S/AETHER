extends SceneTree
const Nav = preload("res://world/navigation_controller.gd")
const Bench = preload("res://tools/benchmark.gd")
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func press(a, code: int) -> void:
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = code
    a._unhandled_input(event)

func tap(fps: int) -> float:
    var cam := Camera3D.new()
    var nav := Nav.new()
    nav.configure(cam,1.0,Vector3.ZERO,[])
    nav.enter_free()
    nav.set_manual_speed(100.0)
    for i in range(fps/10):
        nav.tick(1.0/fps,Vector3.RIGHT)
    for i in fps:
        nav.tick(1.0/fps,Vector3.ZERO)
    check(nav.current_speed_km_s==0.0,"stopped at %d Hz"%fps)
    cam.free()
    return nav.position_km.x

func run() -> void:
    var reference := tap(30)
    for hz in [20,60,120]:
        check(absf(tap(hz)-reference)<0.0001,"same 100 ms strafe at %d Hz"%hz)
    print("100 ms strafe at 30 Hz in km ",reference)
    var a = load("res://observatory.tscn").instantiate()
    root.add_child(a)
    a.set_process(false)
    check(a.active_mesh_count < 8 and a.active_mesh_count>0,"small distant meshes skipped")
    check(a.unified_meshes.earth.visible and not a.unified_meshes.neptune.visible,"Earth view")
    var previous = a.simulation.position_of("neptune")
    a._process(0.1)
    check(previous.subtract(a.simulation.position_of("neptune")).length()>0,"hidden orbit advances")
    a.paused = true
    a.travel_destination("neptune")
    a._process(31.0)
    check(a.unified_meshes.neptune.visible and a.can_orbit_arrival(),"distant body restored")
    var wheel := InputEventMouseButton.new()
    wheel.pressed = true
    wheel.button_index = MOUSE_BUTTON_WHEEL_UP
    wheel.factor = 0.25
    var mesh: MeshInstance3D = a.unified_meshes.neptune
    var dist := mesh.position.distance_to(a.camera.position)
    a.navigation.scroll_sensitivity = 1.0
    for i in 4:
        a._unhandled_input(wheel)
    check(absf(mesh.position.distance_to(a.camera.position)/dist-0.9)<0.00001,"fractional trackpad zoom")
    press(a,KEY_F)
    var nav: AetherNavigationController = a.navigation
    nav.set_manual_speed(10.0)
    for i in 4:
        nav.handle_event(wheel)
    check(is_equal_approx(nav.selected_speed_km_s,20.0),"fractional speed steps")
    nav.tick(0.08,Vector3.RIGHT)
    press(a,KEY_F4)
    check(a.navigation_settings.visible and nav.current_speed_km_s==0.0,"settings stop flight")
    check(not a.navigation_settings.auto_speed_toggle.button_pressed,"wheel override displayed")
    var held: Transform3D = a.camera.transform
    a._unhandled_input(wheel)
    a._process(0.2)
    check(a.camera.transform.is_equal_approx(held) and is_equal_approx(nav.selected_speed_km_s,20.0),"settings isolate controls")
    await process_frame
    check(root.get_visible_rect().encloses(a.navigation_settings.get_rect()),"F4 fits viewport")
    press(a,KEY_ESCAPE)
    check(not a.navigation_settings.visible and nav.mode==Nav.Mode.FREE,"return to flight")
    press(a,KEY_X)
    nav.tick(0.1,Vector3.FORWARD)
    check(a.camera.transform.is_equal_approx(held),"stop blocks held keys")
    a.queue_free()
    await process_frame
    var values: Array[float] = []
    for i in 19:
        values.append(10.0)
    values.append(60.0)
    var score := Bench.summarize(values)
    check(score.fps==80 and score.p95_ms==10 and score.over_50_ms==1,"benchmark time statistics")
    var b = load("res://tools/benchmark.tscn").instantiate()
    root.add_child(b)
    b.set_process(false)
    var steps := 0
    var visited: Array[String] = []
    var current := ""
    while not b.finished and steps < 3200:
        b.advance(1000.0/30.0)
        if b.phase_index>=0 and b.phase_index%2==0:
            if current!=b.selected_destination_id:
                current = b.selected_destination_id
                visited.append(current)
                check(b.can_orbit_arrival(),"benchmark orbit "+current)
        steps += 1
    check(visited==["earth","saturn","jupiter","earth","saturn","jupiter"],"matched routes")
    check(b.finished and b.runs.size()==2,"two preset passes")
    for run in b.runs:
        check(run.segments.size()==5,"all benchmark stages")
        for segment in run.segments:
            check(is_equal_approx(segment.fps,30.0),"wall-clock metrics "+segment.name)
    check(is_equal_approx(root.scaling_3d_scale,0.8),"light scale")
    check(not b.unified_meshes.jupiter.material_override.get_shader_parameter("detailed"),"light detail")
    if DisplayServer.get_name()=="headless":
        b.show_results("{}",{"gpu":"Test GPU","fps_cap":60},true)
    await process_frame
    for item in b.overlay.get_children():
        if item is Button or item is Label:
            check(root.get_visible_rect().encloses(item.get_rect()),"results layout "+item.text)
    print(checks," performance checks, ",failures," failures")
    quit(1 if failures else 0)
