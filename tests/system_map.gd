extends SceneTree
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func press(code: Key) -> void:
    for down in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.pressed = down
        root.push_input(event,true)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    if app.get("system_map") == null:
        printerr("FAIL map missing")
        quit(1)
        return
    var chart = app.system_map
    var camera: Transform3D = app.camera.transform
    var day: float = app.day
    press(KEY_B)
    await process_frame
    check(chart.visible and chart.positions.size()==9,"B opens all planets and Sun")
    check(chart.belt.points.size()==3000,"SBDB sample loaded")
    # A fixed reference case remains valid after a local Horizons refresh.
    var reference = preload("res://world/belt_snapshot.gd").new()
    var mars = preload("res://world/precision.gd").Coordinate.new(-0.97142482*149597870.7,0.05158011*149597870.7,-1.32472326*149597870.7)
    reference.sample(2461401.5,mars)
    check(reference.points[0].distance_to(Vector3(-0.63138544,0.19631782,-2.52676129))<0.00001,"Ceres at bundled epoch")
    check(reference.names[reference.nearest].begins_with("2479 ") and absf(reference.distance-0.31745134)<0.00001,"3D Mars ranking against independent calculation")
    var anchor := Vector2(305,202)
    var before: Vector2 = chart.chart.unproject(anchor)
    chart.chart.zoom_at(anchor,2.0)
    for frame in 100:
        chart.chart._process(0.016)
    check(chart.chart.unproject(anchor).distance_to(before)<0.0001,"wheel anchored to cursor")
    for index in [0,1,3,9]:
        chart.select_rock(index)
        check(chart.rock == index and chart.fly.disabled,"map only "+chart.belt.names[index])
    for label in ["Ceres","Pallas","Vesta","Hygiea"]:
        chart.featured[label].pressed.emit()
        check(chart.title.text.ends_with(label) and chart.trace.size()==181 and chart.trace[0].distance_to(chart.trace[180])<0.0001,"closed path "+label)
    chart.scout.pressed.emit()
    check(chart.rock==chart.belt.nearest and chart.fly.disabled,"ATLAS selects map object")
    chart.fly.pressed.emit()
    check(not app.travel.is_traveling(),"no fake asteroid flight")
    check(chart.chart.pick(chart.chart.project(chart.rock_xy(chart.rock)))==chart.rock,"asteroid picking")
    app._process(2.0)
    press(KEY_N)
    press(KEY_M)
    check(app.dated and app.day==day and not app.directory.visible,"modal clock and input isolation")
    press(KEY_ESCAPE)
    check(not chart.visible and app.camera.transform.is_equal_approx(camera),"escape leaves camera untouched")
    app.enter_flight()
    chart.open()
    check(chart.visible and app.navigation.current_speed_km_s==0.0,"free flight brakes")
    chart.close()
    app.exit_flight()
    for viewport in [Vector2i(1080,675),Vector2i(1200,750),Vector2i(1920,1080)]:
        root.size = viewport
        chart.open()
        await process_frame
        var placed: Array[Rect2] = []
        for item in chart.get_children():
            if item is Button:
                var rect: Rect2 = item.get_rect()
                check(Rect2(Vector2.ZERO,chart.size).encloses(rect) and not placed.any(func(r):return r.intersects(rect)),"buttons fit "+item.text)
                placed.append(rect)
        chart.close()
    chart.open()
    chart.choose("saturn")
    chart.fly.pressed.emit()
    check(not chart.visible and app.travel.is_traveling() and app.travel.destination_id=="saturn","real travel handoff")
    press(KEY_B)
    check(not chart.visible,"no interruption during travel")
    for frame in 310:
        if not app.travel.is_traveling(): break
        app._process(0.05)
    check(app.can_orbit_arrival() and app.navigation.target_name=="Saturn","settled Saturn arrival")
    app.toggle_observatory()
    chart.open()
    check(chart.visible and not app.dated and chart.source.text.contains("Sandbox"),"sandbox identified")
    chart.close()
    print(checks," system map checks, ",failures," failures")
    quit(1 if failures else 0)
