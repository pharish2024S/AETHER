extends SceneTree
const Modes = preload("res://world/simulation_mode.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, name: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",name)

func press(app, code: int) -> void:
    var e := InputEventKey.new()
    e.pressed = true
    e.keycode = code
    app._unhandled_input(e)

func run() -> void:
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    app.paused = true
    app.day = 14.525
    app.update_bodies()
    var original = app.simulation.position_of("earth")
    var atlas_events = app.report.events.duplicate(true)
    var h = app.ephemeris
    check(h.series.size()==34, "complete Horizons data set")
    for id in Catalog.ids():
        if id == "sun": continue
        for hour in [0,6,12,18,24]:
            var row = h.series[id][hour]
            var vector = h.position(id,hour/24.0)
            check(absf(row[0]-vector.x)<0.001 and absf(row[2]-vector.y)<0.001 and absf(row[1]+vector.z)<0.001,
                "%s hourly snapshot %d" % [id,hour])
    press(app,KEY_N)
    check(app.dated and app.simulation.context.mode == Modes.Mode.HISTORICAL, "dated mode")
    check(app.simulation.context.utc_timestamp().begins_with(h.date), "clock origin")
    check(app.navigation.target_name=="Earth" and app.can_orbit_arrival(),"Earth opens centered")
    check(app.ui.shadow_button.is_visible_in_tree() and not app.ui.result_buttons[0].visible,"no synthetic events")
    var earth: MeshInstance3D = app.unified_meshes.earth
    check(earth.has_node("Atmosphere") and earth.material_override.get_shader_parameter("earth"),"atmosphere")
    var mat: ShaderMaterial = earth.material_override
    check(mat.shader.get_shader_uniform_list().size()>=10,"shader uniforms")
    for key in ["surface_map","night_map","cloud_map"]:
        check(mat.get_shader_parameter(key).get_width()>=1024,key)
    var normal: Vector3 = mat.get_shader_parameter("sun_dir")
    check(normal.dot(-app.simulation.position_of("earth").to_vector3().normalized())>0.999999, "light from Sun")
    check(is_finite(app.camera.get_camera_projection().get_z_far()),"finite Earth frustum")
    press(app,KEY_1)
    check(app.dated and app.day==0.0,"sandbox shortcut isolated")
    app.ui.image_button.pressed.emit()
    check(app.ui.solar_image.visible and app.ui.solar_image.texture.get_width()==1024,"offline SDO")
    var photo = app.ui.solar_image.texture
    app.ui._sun_received(HTTPRequest.RESULT_TIMEOUT,0,PackedStringArray(),PackedByteArray())
    check(app.ui.solar_image.texture==photo, "network failure retains observation")
    app.ui._sun_received(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),FileAccess.get_file_as_bytes("res://assets/nasa/sdo_171.jpg"))
    check(app.ui.solar_image.texture!=photo and app.ui.solar_image.texture.get_width()==1024, "SDO decode")
    press(app,KEY_ESCAPE)
    check(app.dated and not app.ui.solar_image.visible, "close image")
    if h.date == "2026-12-27":
        check(h.best.id=="io" and h.best.time=="20:08 UT" and h.best.impact_km<1000.0, "Io shadow search")
    if not h.best.is_empty():
        app.ui.shadow_button.pressed.emit()
        check(app.paused and app.navigation.target_name=="Jupiter" and app.can_orbit_arrival(), "shadow framing")
        var j: MeshInstance3D = app.unified_meshes.jupiter
        var blocker: Vector4 = j.material_override.get_shader_parameter("blocker"+str(["io","europa","ganymede","callisto"].find(h.best.id)))
        var dir: Vector3 = j.material_override.get_shader_parameter("sun_dir")
        var point := Vector3(blocker.x,blocker.y,blocker.z)
        check(point.dot(dir)>1.0 and point.cross(dir).length()<1.0, "shadow axis hits Jupiter")
        check(j.position.normalized().dot(dir)<-0.9, "sunward view")
    app.travel_destination("io")
    app._process(32.0)
    check(app.navigation.target_name=="Io" and app.can_orbit_arrival(),"travel under JPL model")
    check(is_finite(app.camera.get_camera_projection().get_z_far()),"finite Io frustum")
    app.day = 0.9999
    app.paused = false
    app._process(1.0)
    check(app.day==1.0 and app.paused,"stop at end of data")
    press(app,KEY_N)
    check(not app.dated and app.day==14.525 and app.paused,"restore original clock")
    check(original.subtract(app.simulation.position_of("earth")).length()<0.001, "original positions")
    check(app.report.events==atlas_events and app.ui.result_buttons[0].visible,"restore ATLAS")
    press(app,KEY_N)
    press(app,KEY_T)
    check(app.earth_mode and not app.dated and app.solar.camera.current,"local scene separation")
    check(app.solar.bodies[0].has_node("Atmosphere"),"local Earth upgraded")
    print(checks," observatory checks, ",failures," failures")
    quit(1 if failures else 0)
