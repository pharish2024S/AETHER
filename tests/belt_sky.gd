extends SceneTree

var checks := 0
var failures := 0
var app
const AU := 149597870.7

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func aim() -> void:
    var key := InputEventKey.new()
    key.keycode = KEY_L
    key.pressed = true
    app._unhandled_input(key)
    app._process(0.0)

func run() -> void:
    app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var band = app.get("belt_sky")
    check(band != null and band.is_visible_in_tree(),"distant belt at launch")
    if band != null:
        inspect(band)
    print(checks," sky belt checks, ",failures," failures")
    quit(1 if failures else 0)

func inspect(band) -> void:
    var catalog = app.system_map.belt
    check(band.catalog_count == 2998,"no duplicate Ceres or Vesta")
    var rows: PackedFloat32Array = band.orbit_buffer(catalog,app.belt_field.enabled_ids)
    var worst := 0.0
    for i in range(0,band.catalog_count,23):
        var k := i*12
        var major := Vector3(rows[k],rows[k+4],rows[k+8])
        var minor := Vector3(rows[k+1],rows[k+5],rows[k+9])
        var days := 200.25
        var m := rows[k+3]+days*rows[k+11]
        var e := rows[k+7]
        var theta := m
        for step in 4:
            theta -= (theta-e*sin(theta)-m)/(1.0-e*cos(theta))
        var point := major*(cos(theta)-e)+minor*sin(theta)
        var real: Vector3 = app.belt_field._point(app.belt_field.enabled_ids[i],band.EPOCH+days).to_vector3()/AU
        worst = maxf(worst,point.distance_to(real))
    check(worst<0.00001,"marker positions agree with close-up orbits")
    for id in ["earth","mars","jupiter","saturn","uranus","neptune","mercury","venus"]:
        app.frame_observation(id,0.25)
        app.paused = true
        app._process(0.0)
        check(band.is_visible_in_tree() and not app.belt_field.visible,id+" keeps distant layer without flyby meshes")
        aim()
        check(app.can_orbit_arrival() and app.day==0.25 and app.paused and app.selected_destination_id==id,id+" keeps orbit and clock")
        var eye: Vector3 = band.material_override.get_shader_parameter("eye_au")
        check(eye.distance_to(app.navigation.position_km.to_vector3()/AU)<0.00001,id+" has camera parallax")
        var cam = app.camera
        var obj = app.unified_meshes[id]
        var limb := 1.03 * float(obj.scale.x)/sqrt(cam.position.distance_squared_to(obj.position)-obj.scale.x*obj.scale.x)
        var visible := 0
        # The central viewing window between panels, outside the planet.
        for i in 360:
            var a := TAU*i/360.0
            var dir: Vector3 = cam.basis.transposed()*(2.7*Vector3(cos(a),0,sin(a))-eye)
            if dir.z>=0: continue
            var ray := Vector2(dir.x,dir.y)/-dir.z
            if absf(ray.x)<0.4 and absf(ray.y)<0.29 and ray.length()>limb:
                visible+=1
        print(id," visible belt samples ",visible)
        check(visible>8,id+" visible beyond limb")
        var pose: Transform3D = cam.transform
        app._process(0.016)
        check(cam.transform.is_equal_approx(pose),id+" no follow-on camera motion")
    var total: int = band.multimesh.instance_count
    app._set_detail(false)
    check(band.multimesh.visible_instance_count<total and band.multimesh.visible_instance_count>=band.catalog_count,"low detail keeps catalog")
    app._set_detail(true)
    check(band.multimesh.visible_instance_count==total,"detail restored")
    app.frame_observation("earth",0.25)
    app.paused = true
    app.travel_destination("jupiter")
    var continuous := true
    var crossed := false
    while app.travel.is_traveling():
        app._process(1.0/30)
        continuous = continuous and band.is_visible_in_tree()
        crossed = crossed or app.belt_field.visible
    check(continuous and crossed,"unbroken distance layer through local flyby")
    check(catalog.points.is_empty(),"no map time lapse used")
    app.toggle_system()
    check(not band.is_visible_in_tree(),"lesson disables distance layer")
