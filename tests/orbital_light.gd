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

func check_earth(body: MeshInstance3D) -> void:
    var halo: MeshInstance3D = body.get_node("Atmosphere")
    var air: ShaderMaterial = halo.material_override
    var surface: ShaderMaterial = body.material_override
    var ratio: float = halo.mesh.radius / body.mesh.radius
    check(ratio > 1.0 and ratio < 1.025,"thin shell above Earth")
    var edge = air.get_shader_parameter("limb_cos")
    check(edge is float and is_equal_approx(edge,sqrt(1.0-1.0/(ratio*ratio))),"halo fades from the solid limb")
    check(air.get_shader_parameter("sun_dir") == surface.get_shader_parameter("sun_dir"),"air follows day side")
    check(surface.get_shader_parameter("earth") == true,"Earth shading enabled")
    check(halo.get_child_count() == 0,"single atmosphere layer")

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    for detail in [true,false]:
        app._set_detail(detail)
        app.frame_observation("earth",0.22)
        check_earth(app.unified_meshes.earth)
        for time in [0.0,0.24,1.0]:
            app.frame_observation("saturn",time)
            var saturn: MeshInstance3D = app.unified_meshes.saturn
            var ice: ShaderMaterial = saturn.get_node("Rings").material_override
            var expected: float = 695700.0 / app.simulation.position_of("saturn").length()
            var angle = ice.get_shader_parameter("sun_radius_ratio")
            check(angle is float and absf(angle-expected) < 1e-9,"ring penumbra tracks Sun distance")
            check(ice.get_shader_parameter("local_sun") == saturn.material_override.get_shader_parameter("local_sun"),"shared light frame")
            check(ice.get_shader_parameter("ring_map") == saturn.material_override.get_shader_parameter("ring_map"),"shared opacity profile")
            check(saturn.material_override.get_shader_parameter("detailed")==detail,"quality setting retained")
    app.toggle_system()
    app._process(0.01)
    check_earth(app.solar.bodies[0])
    print(checks," orbital light checks, ",failures," failures")
    quit(1 if failures else 0)
