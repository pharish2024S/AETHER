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

func press(app, code: Key) -> void:
    var key := InputEventKey.new()
    key.pressed = true
    key.keycode = code
    app._unhandled_input(key)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var viewer = app.system_map
    var chart = viewer.chart
    for id in ["ceres","vesta"]:
        app.frame_observation(id, 0.4)
        viewer.open()
        check(viewer.selected == id, id+" retained on reopening")
        viewer.inspect_name(id.capitalize())
        chart._process(2.0)
        for angle in [0.0,0.9]:
            chart.orient(0.4,angle)
            viewer.advance_preview(2.0)
            check(chart.layout_labels().has(id),id+" selected label")
            var point: Vector2 = chart.project(chart.flatten(viewer.world_points[id]))
            viewer.choose("earth",false)
            chart._click(point)
            check(viewer.selected==id and not viewer.fly.disabled,id+" pick in motion")
        check(viewer.source.text.contains("Estimate") and viewer.source.text.contains("5 d/s"),"playback rate")
        check(viewer.info.text.contains("Radius"),"stable body details")
        viewer.inspect_name("Pallas")
        viewer.advance_preview(0.25)
        check(viewer.info.text.contains("Period") and viewer.fly.disabled,"stable map-only details")
        viewer._locate()
        viewer.advance_preview(0.25)
        check(viewer.rock==viewer.belt.nearest,"Mars nearest on selection")
        var original: float = viewer.preview_days
        viewer.toggle_play()
        viewer._process(3.0)
        check(viewer.preview_days==original and not viewer.source.text.contains("5 d/s"),"pause removes speed")
        viewer.close()
        check(app.day==0.4,"map leaves flight time intact")
    app.frame_observation("saturn",0.23)
    app._orbit_around(app.unified_meshes.saturn, Vector2(137,42))
    var zoom := InputEventMouseButton.new()
    zoom.pressed = true
    zoom.button_index = MOUSE_BUTTON_WHEEL_UP
    app._unhandled_input(zoom)
    var pose: Transform3D = app.camera.transform
    var pos = app.navigation.position_km
    app.rate = 2
    app.frame_eclipse("io",0.65)
    app.rate = 0
    app.return_from_eclipse()
    check(app.camera.transform.is_equal_approx(pose),"eclipse restores rotated and zoomed orbit")
    check(app.navigation.position_km.subtract(pos).length()<0.01,"physical camera restored")
    check(app.rate==2 and not app.paused and app.day==0.23,"playback restored")
    check(app.can_orbit_arrival(),"orbit resumes")
    app.enter_flight()
    app.navigation.look(Vector2(39,8))
    var flight_pose: Transform3D = app.camera.transform
    app.frame_eclipse("europa",0.61)
    app.return_from_eclipse()
    check(not app.watching and app.camera.transform.is_equal_approx(flight_pose),"free view restored")
    check(app.navigation.current_speed_km_s==0.0,"return at rest")
    app.exit_flight()
    app.day=1.0
    app.paused=true
    app.update_bodies()
    app.toggle_pause()
    check(not app.paused and app.day==0.0 and app.selected_destination_id=="saturn","restart in place")
    app.travel_destination("mars")
    app._process(0.6)
    check(app.travel_hud.visible and not app.travel_hud.text.contains("==="),"flight HUD")
    press(app,KEY_X)
    app._process(0.016)
    check(not app.travel_hud.visible and app.navigation.current_speed_km_s==0.0,"brake hides flight strip")
    check(app.ui.instructions.text.contains("G"),"reframe offered")
    app.frame_observation("earth",0.15)
    press(app,KEY_H)
    press(app,KEY_ESCAPE)
    check(app.dated and app.ui.visible and app.day==0.15,"Esc reveals controls without leaving JPL")
    if not app.dated: app.toggle_observatory()
    app.atlas_console.open()
    app.atlas_console.submit("find eclipses")
    app.atlas_console._process(0.016)
    check(app.atlas_console.progress.text.contains("%"),"scan progress visible")
    app.atlas_console.close()
    app.directory.open()
    app.directory.tabs.current_tab=1
    app.directory.scan.pressed.emit()
    app.directory._process(0.016)
    check(app.directory.scan_status.text.contains("%"),"directory shows progress")
    app.directory.close()
    check(app.directory.scan_job==null,"closing directory cancels scan")
    app.frame_eclipse("ganymede",0.8)
    app.directory.open()
    app.directory.tabs.current_tab=1
    app.directory.return_button.pressed.emit()
    check(not app.directory.visible and app.selected_destination_id=="earth","return closes directory")
    app.frame_eclipse("ganymede",0.8)
    app.directory.has_eclipse_return=true
    app.toggle_observatory()
    check(app.eclipse_return_state.is_empty() and not app.directory.has_eclipse_return,"sandbox clears dated return")
    app.directory.open()
    check(app.directory.scan.disabled,"sandbox cannot request dated scan")
    app.directory.close()
    print(checks," explorer polish checks, ",failures," failures")
    quit(1 if failures else 0)
