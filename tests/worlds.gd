extends SceneTree

const Names = preload("res://world/star_names.gd")
const Light = preload("res://world/planet_light.gd")
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func key(code: int) -> void:
    for pressed in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.pressed = pressed
        root.push_input(event,true)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    var sky: ShaderMaterial = app.camera.environment.sky.sky_material
    check(sky.shader.get_shader_uniform_list().size()>0,"sky shader")
    check(sky.get_shader_parameter("panorama").get_width()==4096,"catalog sky")
    var catalog = app.ui.star_catalog
    check(catalog.directions.size()==148,"bright star list")
    var sirius: Vector3 = catalog.directions[0].rotated(Vector3.RIGHT,deg_to_rad(Names.OBLIQUITY))
    check(absf(rad_to_deg(atan2(-sirius.z,sirius.x))-101.28716)<0.001,"Sirius right ascension")
    check(absf(rad_to_deg(asin(sirius.y))+16.71612)<0.001,"Sirius declination")
    check(Names.hidden(-app.camera.basis.z,app.camera.position,app.unified_meshes),"planet hides stars")
    key(KEY_K)
    await process_frame
    await process_frame
    check(app.ui.stars_enabled,"K shows labels")
    key(KEY_K)
    check(not app.ui.stars_enabled,"K hides labels")
    for id in Light.KINDS:
        var mesh: MeshInstance3D = app.unified_meshes[id]
        var mat: ShaderMaterial = mesh.material_override
        var albedo: Texture2D = mat.get_shader_parameter("surface_map")
        check(albedo.get_width()>=2048 and albedo.resource_path.ends_with("/observatory/"+id+".jpg"),id+" map")
        check(mat.get_shader_parameter("kind")==Light.KINDS[id],id+" shading")
        if id != "jupiter":
            check(mat.get_shader_parameter("relief")!=null,id+" relief")
        app.frame_observation(id,0.0)
        app.paused = true
        key(KEY_V)
        check(app.paused and app.day==0.0 and app.navigation.target_name==id.capitalize(),id+" V keeps time and target")
        check(app.camera.unproject_position(mesh.position).distance_to(root.get_visible_rect().size*0.5)<1.0,id+" centered")
    var lunar = app.unified_meshes.moon.material_override.get_shader_parameter("relief")
    check(lunar.resource_path.ends_with("lola.png"),"lunar elevation")
    var star: MeshInstance3D = app.unified_meshes.sun
    app.frame_observation("sun",0.0)
    key(KEY_V)
    check(app.camera.transform.is_finite() and app.can_orbit_arrival(),"finite solar frame")
    check(star.material_override.shader.get_shader_uniform_list().size()>=4,"photosphere shader")
    check(star.get_node("Corona").material_override.shader.get_shader_uniform_list().size()>=3,"corona shader")
    check(star.material_override.get_shader_parameter("sdo").get_width()==1024,"SDO texture")
    var initial: float = star.material_override.get_shader_parameter("phase")
    app._process(1.0)
    var later: float = star.material_override.get_shader_parameter("phase")
    check(later!=initial,"solar animation")
    app.paused = true
    app._process(1.0)
    check(star.material_override.get_shader_parameter("phase")==later,"pause freezes effects")
    if app.ephemeris.date == "2026-12-27":
        app.frame_observation("io",0.0)
        app.ui.refresh()
        check(app.ui.body_info.text.contains("shadow"),"Io eclipse indicator")
        app.frame_observation("io",1.0/24.0)
        app.ui.refresh()
        check(not app.ui.body_info.text.contains("shadow"),"Io emerges")
    app._set_detail(false)
    check(not star.material_override.get_shader_parameter("detailed"),"solar low detail")
    check(not app.unified_meshes.moon.material_override.get_shader_parameter("detailed"),"lunar low detail")
    app._set_detail(true)
    app.toggle_system()
    check(app.solar.bodies[2].has_node("Corona"),"local solar shader")
    check(app.solar.bodies[1].material_override.get_shader_parameter("relief")==lunar,"same lunar data")
    app.toggle_system()
    check(app.planet.material_override.get_shader_parameter("kind")==2,"sandbox Jupiter shader")
    print(checks," worlds checks, ",failures," failures")
    quit(1 if failures else 0)
