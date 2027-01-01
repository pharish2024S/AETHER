extends SceneTree
var count := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    count += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    var s = app.navigation_settings
    check(s.has_method("set_cinema"),"Cinema control available")
    if failures:
        quit(1)
        return
    app.paused = true
    var before: Dictionary = s._settings.duplicate()
    var pose: Transform3D = app.camera.transform
    var earth: ShaderMaterial = app.unified_meshes.earth.material_override
    s.set_adaptive(false,false)
    var original: Texture2D = earth.get_shader_parameter("surface_map")
    s.set_adaptive(true,false)
    s.set_cinema(true,false)
    check(s.quality_text().begins_with("Cinema"),"live indicator")
    check(earth.get_shader_parameter("surface_map").get_width()==4096,"daylight map")
    check(earth.get_shader_parameter("cloud_map").get_width()==2048,"cloud map")
    check(earth.get_shader_parameter("night_map").get_width()==3600,"night lights")
    for id in ["earth","moon","jupiter","saturn","mars","sun","titan","ceres"]:
        check(app.unified_meshes[id].material_override.get_shader_parameter("cinema")==true,id)
    for pair in [["saturn","Rings"],["sun","Corona"],["earth","Atmosphere"]]:
        check(app.unified_meshes[pair[0]].get_node(pair[1]).material_override.get_shader_parameter("cinema")==true,pair[1])
    check(app.camera.transform.is_equal_approx(pose),"pose unchanged")
    s.toggle_panel()
    for i in 3: await process_frame
    check(root.get_visible_rect().encloses(s.get_rect()) and s.cinema_toggle.is_visible_in_tree(),"F4 fits")
    s.toggle_panel()
    for i in 240: s.quality.sample(38.0)
    s.apply_quality()
    check(not earth.get_shader_parameter("cinema") and s.cinema_toggle.button_pressed,"automatic retreat")
    check(earth.get_shader_parameter("surface_map")==original,"restore original texture")
    for i in 15000: s.quality.sample(16.67)
    s.apply_quality()
    check(earth.get_shader_parameter("cinema"),"automatic recovery")
    s.set_cinema(false,false)
    check(s.adaptive and earth.get_shader_parameter("enhanced") and not earth.get_shader_parameter("cinema"),"original adaptive mode")
    check(earth.get_shader_parameter("surface_map")==original,"original map after exiting Cinema")
    s.set_cinema(true,false)
    s.set_adaptive(false,false)
    check(not earth.get_shader_parameter("cinema") and not s.cinema_toggle.visible,"manual mode")
    check(before==s._settings,"launch overrides preserve preferences")
    print(count," cinema checks, ",failures," failures")
    quit(1 if failures else 0)
