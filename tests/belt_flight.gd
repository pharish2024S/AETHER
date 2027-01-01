extends SceneTree

const AU := 149597870.7
const Math = preload("res://world/orbital_math.gd")
var checks := 0
var failures := 0
var app

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func key(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    app._unhandled_input(event)

func read_transform(field, index: int) -> Transform3D:
    if DisplayServer.get_name() != "headless":
        return field.multimesh.get_instance_transform(index)
    # The dummy renderer always returns identity, so inspect its actual input.
    var b: PackedFloat32Array = field.upload
    var k := index*16
    return Transform3D(Vector3(b[k],b[k+4],b[k+8]),Vector3(b[k+1],b[k+5],b[k+9]),
        Vector3(b[k+2],b[k+6],b[k+10]),Vector3(b[k+3],b[k+7],b[k+11]))

func crossing(source: String, target: String, hz: int) -> float:
    app.frame_observation(source,0.25)
    app.paused = true
    app.travel_destination(target)
    var field = app.get("belt_field")
    var frames := 0
    var visible_frames := 0
    var peak := 0
    var max_pixels := 0.0
    var valid := true
    for step in hz * 16:
        if not app.travel.is_traveling(): break
        app._process(1.0/hz)
        var eye = app.navigation.position_km
        var r := sqrt(eye.x*eye.x+eye.z*eye.z)/AU
        if r>2.0 and r<3.4: frames += 1
        if field == null or not field.visible: continue
        var count := 0
        for i in field.indices.size():
            var id: int = field.indices[i]
            var xf: Transform3D = read_transform(field,i)
            var center: Vector3 = field.position + xf.origin
            var offset: Vector3 = app.camera.to_local(center)
            var z := -offset.z
            valid = valid and id not in [0,3] and xf.is_finite()
            if z>app.camera.near and z<app.camera.far and absf(offset.x)<z*0.44 and absf(offset.y)<z*0.32:
                count+=1
                max_pixels = maxf(max_pixels,1410.0*xf.basis.x.length()/z)
        if count>0: visible_frames+=1
        peak=maxi(peak,count)
        valid = valid and field.indices.size()<=field.LIMIT
    var tag := source+" to "+target
    print(tag, " belt seconds ", float(frames)/hz, " visible ",float(visible_frames)/hz," peak ",peak," largest px ",max_pixels)
    check(frames >= 1.7*hz,tag+" readable crossing")
    check(visible_frames >= 1.5*hz and peak>=4,tag+" objects in center viewport")
    check(max_pixels>35.0,tag+" close pass")
    check(valid,tag+" bounded, finite and no duplicate destinations")
    check(app.day==0.25 and app.can_orbit_arrival() and app.selected_destination_id==target,tag+" clock and arrival")
    check(field!=null and not field.visible,tag+" clear arrival")
    return float(frames)/hz

func run() -> void:
    app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var seconds := crossing("earth","jupiter",60)
    var field = app.get("belt_field")
    if field!=null:
        check(absf(crossing("earth","jupiter",30)-seconds)<0.08,"frame independent crossing")
        crossing("jupiter","earth",30)
        crossing("mars","jupiter",30)
        crossing("earth","saturn",30)
        app._set_detail(false)
        crossing("earth","neptune",30)
        app._set_detail(true)
        manual(field)
    print(checks," belt flight checks, ",failures," failures")
    quit(1 if failures else 0)

func manual(field) -> void:
    app.frame_observation("earth",0.25)
    app.paused=true
    app.travel_destination("mars")
    var clear_path := true
    for i in 400:
        if not app.travel.is_traveling(): break
        app._process(1.0/30)
        clear_path = clear_path and not field.visible
    check(clear_path and app.can_orbit_arrival(),"inner trip skips belt")
    app.travel_destination("jupiter")
    for i in 600:
        app._process(1.0/60)
        if field.visible and field.indices.size()>=12: break
    check(field.visible and field.badge.is_visible_in_tree(),"crossing notice")
    if field.indices.is_empty(): return
    var nav = app.navigation
    var xf: Transform3D = read_transform(field,0)
    var orbit: Dictionary = app.system_map.belt.orbits[field.indices[0]]
    var jd: float = 2440587.5+app.simulation.observation_unix_seconds()/86400.0
    var point = Math.orbit_position(orbit,(jd-float(orbit.epoch))*86400.0)
    check(nav.coordinate_to_scene(point).distance_to(field.position+xf.origin)<0.0001,"flight clock and SBDB position")
    check(app.system_map.belt.points.is_empty(),"no chart preview mutation")
    var pose: Transform3D = app.camera.transform
    key(KEY_F)
    app._process(0.01)
    check(not app.travel.is_traveling() and not app.watching and field.visible and pose.is_equal_approx(app.camera.transform),"take over without teleport")
    nav.tick(0.12,Vector3.FORWARD)
    var eye = nav.position_km
    key(KEY_X)
    app._process(0.05)
    check(nav.current_speed_km_s==0 and nav.position_km.subtract(eye).length()==0 and field.visible,"X stops in belt")
    key(KEY_H)
    app._process(0.01)
    check(not field.badge.is_visible_in_tree() and field.visible,"clean view keeps rocks")
    key(KEY_H)
    app.system_map.open()
    app.system_map.advance_preview(5.0)
    app.system_map.close()
    app._process(0.01)
    check(field.visible and app.day==0.25,"map clock independent")
    app.frame_observation("ceres",0.2)
    app._process(0.0)
    check(not field.visible and app.can_orbit_arrival(),"clear view of Ceres")
    app.toggle_system()
    check(not field.visible and not field.badge.is_visible_in_tree(),"lesson hides field")
