extends SceneTree

var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", label)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var epoch := (20.0 * 60.0 + 8.0) / 1440.0
    app.frame_observation("jupiter", epoch)
    app.paused = true
    for id in ["ceres","vesta","ceres"]:
        app.travel_destination(id)
        app._process(app.travel.duration_seconds)
        var mesh: MeshInstance3D = app.unified_meshes[id]
        var material: ShaderMaterial = mesh.material_override
        var blocker = material.get_shader_parameter("blocker0")
        check(blocker == null or blocker == Vector4.ZERO, id + " never eclipsed by Sun itself")
        var light: Vector3 = material.get_shader_parameter("sun_dir")
        var offset: Vector3 = app.camera.position - mesh.position
        check(offset.normalized().dot(light) > 0.70, id + " lit arrival")
        var pose: Transform3D = app.camera.transform
        app._process(0.3)
        check(app.camera.transform == pose, id + " no camera drift")
    var io: MeshInstance3D = app.unified_meshes.io
    app.frame_observation("io",epoch)
    var jovian: Vector4 = io.material_override.get_shader_parameter("blocker0")
    check(jovian.w > 0, "Jupiter still eclipses Io")
    var console = app.get("atlas_console")
    check(console != null,"ATLAS chat exists")
    if console != null:
        await exercise(app,console)
    print(checks," ATLAS console checks, ",failures," failures")
    quit(1 if failures else 0)

func exercise(app, console) -> void:
    app.frame_observation("earth",0.0)
    check(not console.visible and app.ui.get_node("AskAtlas").visible,"discoverable JPL control")
    var key := InputEventKey.new()
    key.pressed = true
    key.keycode = KEY_SLASH
    app._unhandled_input(key)
    await process_frame
    await process_frame
    check(console.visible and console.entry.has_focus(),"slash focuses input")
    check(Rect2(Vector2.ZERO,Vector2(1200,750)).encloses(console.card.get_global_rect()),"panel fits HUD")
    app._process(1.0)
    check(app.day == 0.0 and not app.paused,"clock held without changing play state")
    key.keycode = KEY_B
    app._unhandled_input(key)
    check(not app.system_map.visible,"typing cannot open the map")
    console.entry.text_submitted.emit("Where am I?")
    check(console.history.get_parsed_text().contains("Earth"),"status reads scene")
    console.submit("Fly to the smaller one")
    check(console.visible and not app.travel.is_traveling(),"no guessed comparison")
    console.submit(" Compare  Ceres with Vesta? ")
    var transcript: String = console.history.get_parsed_text()
    check(transcript.contains("481.00") and transcript.contains("285.00") and transcript.contains(app.ephemeris.date),"catalog and clock")
    console.submit("Fly to the smaller one")
    check(app.travel.is_traveling() and app.travel.destination_id=="vesta","contextual flight uses radii")
    app.travel.cancel()
    app.frame_observation("earth",0.0)
    console.open()
    console.submit("Compare Ceres and Pluto")
    console.submit("Fly to the larger one")
    check(not app.travel.is_traveling(),"invalid comparison clears previous pair")
    for name in ["Pluto", "Charon", "Io and Europa","../../files"]:
        console.submit("fly to "+name)
        check(console.visible and not app.travel.is_traveling() and app.selected_destination_id=="earth","reject "+name)
    console.submit("Find eclipses around Ceres")
    check(console.tools.job == null,"empty system")
    console.submit("Find eclipses")
    check(console.tools.job != null and console.tools.job.satellites.size()==26,"all flyable moons")
    console.submit("Cancel")
    check(console.tools.job == null and console.tools.best.is_empty(),"cancel discards results")
    console.submit("Find eclipses around Jupiter")
    check(console.tools.job != null and console.tools.job.satellites.size()==6,"Jovian filter")
    for i in 80: console._process(0.016)
    check(console.tools.job == null and not console.tools.best.is_empty(),"ranked search completes")
    check(app.day == 0.0 and console.visible and console.action.visible,"preview waits")
    var event: Dictionary = console.tools.best.duplicate()
    console.action.pressed.emit()
    check(not console.visible and app.paused and app.selected_destination_id == event.get("moon_id") and app.day == event.get("peak_day"),"follow-up frames peak")
    console.open()
    console.submit("Go back")
    check(not console.visible and app.day==0.0 and not app.paused and app.selected_destination_id=="earth","restore")
    console.open()
    console.submit("Show me the best eclipse around Jupiter")
    for i in 80: console._process(0.016)
    check(not console.visible and app.paused and app.day==event.get("peak_day"),"scan, rank and view automatically")
    console.open()
    console.submit("return")
    console.open()
    console.submit("Find eclipses around Mars")
    app.day = 0.25
    console._process(0.016)
    check(console.tools.job == null and console.tools.best.is_empty(),"stale scan discarded")
    app.day = 1.0
    console.submit("Find eclipses")
    check(console.tools.job==null,"no extrapolation")
    app.frame_observation("earth",0.0)
    console.submit("find eclipses")
    key.keycode = KEY_ESCAPE
    console._input(key)
    check(not console.visible and console.tools.job == null and not app.earth_mode,"Esc cancels")
    console.open()
    console.submit("fly to Ceres")
    check(not console.visible and app.travel.is_traveling() and app.travel.destination_id=="ceres","uses existing flight")
    console.open()
    check(not console.visible,"no interruption during travel")
    app.travel.cancel()
    app.system_map.open()
    console.open()
    check(not console.visible,"no stacked modals")
    app.system_map.close()
    app.toggle_observatory()
    console.open()
    check(not console.visible and not app.ui.get_node("AskAtlas").visible,"sandbox remains separate")
