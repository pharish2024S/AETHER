extends SceneTree
const Catalog = preload("res://world/celestial_catalog.gd")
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
    for pressed in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.pressed = pressed
        root.push_input(event,true)

func visit(app, id: String) -> void:
    var data := Catalog.get_body(id)
    var directory = app.directory
    directory.open()
    directory.query.text = id.to_upper()
    directory.refresh()
    check(directory.selected_id == id and not directory.fly.disabled,id+" selected")
    directory.fly.pressed.emit()
    check(not directory.visible and app.travel.is_traveling() and app.travel.destination_id==id,id+" launched")
    var mesh: MeshInstance3D = app.unified_meshes[id]
    var camera: Camera3D = app.camera
    for step in 300:
        if not app.travel.is_traveling():
            break
        app._process(1.0/20.0)
    check(app.can_orbit_arrival() and app.navigation.target_name==data.name,id+" orbit")
    check(mesh.visible and camera.is_position_in_frustum(mesh.position),id+" visible")
    check(camera.unproject_position(mesh.position).distance_to(root.get_visible_rect().size*0.5)<1.0,id+" centered")
    check(mesh.material_override.get_shader_parameter("surface_map") is Texture2D,id+" surface")
    if id in ["mimas","hyperion"]:
        check(mesh.mesh is ArrayMesh and mesh.mesh.get_aabb().size.length()>2.0,id+" mapped shape")
    var held := camera.transform
    app._process(0.2)
    check(camera.transform.is_equal_approx(held),id+" follows orbit without input")
    var parent: MeshInstance3D = app.unified_meshes[data.parent_id]
    var far_z := camera.get_camera_projection().get_z_far()
    check(is_finite(far_z) and far_z > camera.position.distance_to(parent.position)+parent.scale.x,id+" parent depth")
    app.enter_flight()
    app._process(0.05)
    check(camera.transform.is_equal_approx(held) and app.navigation.current_speed_km_s==0.0,id+" F preserves framing")
    app.exit_flight()
    var origin: PrecisionCoordinates.Coordinate = app.simulation.position_of(data.parent_id)
    if app.dated and data.parent_id=="pluto" and id!="charon":
        # The four small moons orbit the Pluto–Charon barycenter.
        # GM values (km³/s²) from the two Horizons target headers.
        var offset: PrecisionCoordinates.Coordinate = app.simulation.position_of("charon").subtract(origin)
        var fraction := 106.10/(869.326+106.10)
        origin = origin.add(PrecisionCoordinates.Coordinate.new(offset.x*fraction,offset.y*fraction,offset.z*fraction))
    var distance: float = app.simulation.position_of(id).subtract(origin).length()
    var orbit: Dictionary = data.orbit
    check(absf(distance/orbit.semi_major_axis_km - 1.0) < orbit.eccentricity+0.03,id+" parent distance")

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var d = app.directory
    press(KEY_M)
    await process_frame
    var shortcut: Button
    for child in app.ui.get_children():
        if child is Button and child.text.begins_with("Moons"):
            shortcut = child
    check(shortcut != null and shortcut.is_visible_in_tree() and not shortcut.get_rect().intersects(app.ui.mode_title.get_rect()),"directory button fits header")
    check(d.visible and d.query.has_focus() and d.results.item_count==461,"M opens searchable snapshot")
    var unique := {}
    for row in d.records:
        unique[row[1]] = true
    check(unique.size()==461,"unique moon entries")
    d.flights.button_pressed = true
    check(d.results.item_count==31,"only flown bodies")
    d.system.select(4)
    d.refresh()
    check(d.results.item_count==9,"Saturn destinations")
    d.flights.button_pressed = false
    check(d.results.item_count==293,"all Saturn entries")
    d.system.select(0)
    d.query.text = "s/1979j2"
    d.refresh()
    check(d.selected_id=="thebe" and d.fly.disabled,"aliases and directory-only state")
    d.query.text_submitted.emit(d.query.text)
    check(d.visible and not app.travel.is_traveling(),"no fictional flight")
    d.query.text = "nonexistent moon"
    d.refresh()
    check(d.results.item_count==0 and d.fly.disabled,"empty search")
    press(KEY_N)
    press(KEY_T)
    check(app.dated and not app.earth_mode,"typing cannot toggle modes")
    press(KEY_ESCAPE)
    check(not d.visible and app.dated,"Esc closes only the directory")
    app.enter_flight()
    app.navigation.velocity_km_s = Vector3.ONE
    shortcut.pressed.emit()
    check(d.visible and app.navigation.velocity_km_s.is_zero_approx(),"directory brakes free flight")
    d.close()
    app.exit_flight()
    for id in Catalog.Moons.FLIGHTS:
        visit(app,id)
    app.toggle_observatory()
    check(not app.dated,"sandbox")
    for id in ["miranda","triton","nereid","phobos"]:
        visit(app,id)
    print(checks," moon checks, ",failures," failures")
    quit(1 if failures else 0)
