extends SceneTree
const Planets = preload("res://world/planet_system.gd")
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func verify_rings(body: MeshInstance3D, camera: Camera3D) -> void:
    var disk: MeshInstance3D = body.get_node("Rings")
    var mat: ShaderMaterial = disk.material_override
    check(mat.shader.get_shader_uniform_list().size()>=3,"ring shader parses")
    check(mat.get_shader_parameter("ring_map").get_width()==4096,"NASA band profile")
    check(mat.get_shader_parameter("local_sun")==body.material_override.get_shader_parameter("local_sun"),"consistent shadow frame")
    check(absf(body.basis.y.normalized().dot(camera.basis.z))>0.37,"ring plane opens toward the camera")
    var vertices: PackedVector3Array = disk.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var onscreen := true
    var inside := INF
    var outside := 0.0
    for v in vertices:
        inside = minf(inside,v.length())
        outside = maxf(outside,v.length())
        var pixel := camera.unproject_position(disk.global_transform * v) / root.get_visible_rect().size
        if not Rect2(0.205,0.15,0.553,0.69).has_point(pixel):
            onscreen = false
    check(absf(body.mesh.get_aabb().size.y-2.0*54364.0/60268.0)<0.001,"oblate Saturn")
    check(onscreen,"rings clear both HUD panels")
    check(absf(inside-1.232301)<0.001 and absf(outside-2.330901)<0.001,"ring dimensions")

func visit(app, id: String) -> void:
    var button: Button = app.ui.destinations[id]
    check(button.is_visible_in_tree() and not button.disabled,id+" available")
    button.pressed.emit()
    check(app.travel.is_traveling() and app.travel.destination_id==id,id+" departs")
    var body: MeshInstance3D = app.unified_meshes[id]
    var cam: Camera3D = app.camera
    var closest := INF
    var max_step := 0.0
    var max_turn := 0.0
    var previous := 0.0
    for i in 720:
        if not app.travel.is_traveling():
            break
        var last_rotation := cam.quaternion
        app._process(1.0/60.0)
        var distance := cam.position.distance_to(body.position)/body.scale.x
        closest = minf(closest,distance)
        max_step = maxf(max_step,absf(1.0/distance - previous))
        previous = 1.0/distance
        max_turn = maxf(max_turn,cam.quaternion.angle_to(last_rotation))
    check(closest>2.6 and max_step<0.025 and max_turn<0.09,id+" smooth approach")
    check(app.can_orbit_arrival() and app.navigation.target_name==id.capitalize(),id+" orbit after arrival")
    check(cam.unproject_position(body.position).distance_to(root.get_visible_rect().size*0.5)<1.0,id+" centered")
    var mat: ShaderMaterial = body.material_override
    check(mat.shader.get_shader_uniform_list().size()>=8,id+" surface shader parses")
    check(mat.get_shader_parameter("surface_map").get_width()>=1024,id+" map")
    var pole := body.basis.y.normalized()
    check(pole.distance_to(Planets.pole(id))<0.0001,id+" spin axis")
    var light: Vector3 = body.basis.orthonormalized()*mat.get_shader_parameter("local_sun")
    check(cam.basis.z.dot(light)>0.56,id+" light on visible hemisphere")
    if id=="saturn":
        verify_rings(body,cam)
    var before := cam.transform
    app._process(0.2)
    check(before.is_equal_approx(cam.transform),id+" holds camera without mouse input")

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    check(app.dated and app.ui.destinations.size()==14,"observatory with fourteen shortcut destinations")
    var placed: Array[Rect2] = []
    for b in app.ui.destinations.values():
        var bounds: Rect2 = b.get_rect()
        check(not placed.any(func(other: Rect2): return bounds.intersects(other)),b.text+" has room")
        placed.append(bounds)
    for id in ["saturn","neptune","mercury","venus","mars","uranus"]:
        visit(app,id)
        var t: float = app.day
        app.paused = true
        app.sunlit_view()
        check(app.paused and t==app.day and app.can_orbit_arrival(),id+" reframe preserves clock")
        app.paused = false
    app.toggle_observatory()
    check(not app.dated,"returns to sandbox")
    visit(app,"saturn")
    app._set_detail(false)
    check(not app.unified_meshes.saturn.material_override.get_shader_parameter("detailed"),"low detail")
    print(checks," solar system checks, ",failures," failures")
    quit(1 if failures else 0)
