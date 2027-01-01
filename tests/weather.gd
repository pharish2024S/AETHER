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
    app.paused = true
    app.set_process(false)
    var s = app.navigation_settings
    s.set_adaptive(false,false)
    var sun: MeshInstance3D = app.unified_meshes.sun
    var jove: ShaderMaterial = app.unified_meshes.jupiter.material_override
    var old_map = jove.get_shader_parameter("surface_map")
    var old_disk = sun.material_override.get_shader_parameter("sdo")
    s.set_adaptive(true,false)
    s.set_cinema(true,false)
    check(sun.has_node("Plasma"),"loop geometry")
    if failures:
        quit(1)
        return
    var arcs: MeshInstance3D = sun.get_node("Plasma")
    check(arcs.mesh.get_surface_count()==1,"single plasma mesh")
    check(arcs.mesh.get_aabb().size.length()>3.48,"extends above sphere")
    check(jove.get_shader_parameter("surface_map").get_width()==3600,"Cassini")
    check(sun.material_override.get_shader_parameter("sdo").get_width()==4096,"AIA")
    for id in ["jupiter","saturn","venus","uranus","neptune"]:
        var mat: ShaderMaterial = app.unified_meshes[id].material_override
        check(mat.get_shader_parameter("wind_map") is Texture2D,id+" velocity")
        check(mat.get_shader_parameter("filaments") is Texture2D,id+" dye")
    app.frame_observation("sun",0.1)
    app._update_unified_meshes()
    check(arcs.visible,"nearby Sun")
    check(is_equal_approx(arcs.material_override.get_shader_parameter("weather_time"),100.0),"time")
    await process_frame
    check(is_equal_approx(arcs.material_override.get_shader_parameter("weather_time"),100.0),"held time")
    app.frame_observation("jupiter",0.2)
    app._update_unified_meshes()
    check(not arcs.is_visible_in_tree(),"distant Sun")
    check(is_equal_approx(jove.get_shader_parameter("weather_time"),200.0),"scrub")
    for i in 240: s.quality.sample(38.0)
    s.apply_quality()
    check(not arcs.visible,"retreat")
    check(old_map==jove.get_shader_parameter("surface_map"),"old map")
    check(old_disk==sun.material_override.get_shader_parameter("sdo"),"old disk")
    for i in 15000: s.quality.sample(16.67)
    s.apply_quality()
    check(sun.get_node("Plasma")==arcs and jove.get_shader_parameter("surface_map")!=old_map,"reuse")
    print(count," weather checks, ",failures," failures")
    quit(1 if failures else 0)
