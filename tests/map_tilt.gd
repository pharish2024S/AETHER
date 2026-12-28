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

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var viewer = app.system_map
    viewer.open()
    var plot = viewer.chart
    if not plot.has_method("orient"):
        printerr("FAIL map orientation missing")
        quit(1)
        return
    var original: Transform3D = app.camera.transform
    var day: float = app.day
    var rocks: PackedVector3Array = viewer.belt.points.duplicate()
    var original_positions: Dictionary = viewer.positions.duplicate()
    for id in viewer.paths:
        var path = viewer.paths[id]
        check(path.size()>=181 and path[0].distance_to(path[-1])<0.00001,id+" complete ellipse")
        check(path[0].distance_to(viewer.world_points[id])<0.00001,id+" starts at current position")
    var peri := INF
    var apo := 0.0
    for p in viewer.paths.mercury:
        peri = minf(peri,p.length())
        apo = maxf(apo,p.length())
    check(apo/peri>1.45 and apo/peri<1.6,"eccentric Mercury path")
    plot.orient(0.8,1.15)
    check(plot.flatten(Vector3.UP).length()>0.85,"vertical dimension projects")
    check(viewer.positions.mars.distance_to(original_positions.mars)>0.1,"planet rotates")
    check(viewer.belt.points==rocks,"camera leaves belt intact")
    viewer.inspect_name("Pallas")
    var screen: Vector2 = plot.project(viewer.rock_xy(viewer.rock))
    check(plot.pick(screen)==viewer.rock,"same projected point used for picking")
    plot.orient(0,0)
    check(viewer.positions==original_positions,"top view restores positions")
    viewer.choose("earth",false)
    for scale_px in [7.0,67.0,142.0]:
        plot.pixels = scale_px
        plot.requested = scale_px
        plot.focus = Vector2.ZERO
        plot.target = Vector2.ZERO
        for tilt in [0.0,0.76,1.32]:
            plot.orient(0,tilt)
            var used: Array[Rect2] = []
            var labels: Dictionary = plot.layout_labels()
            if scale_px==142.0 and tilt==0.0:
                check(labels.has("mercury"),"Mercury visible at inner scale")
            for key in labels:
                var rect: Rect2 = labels[key]
                check(rect.position.y>=32 and Rect2(Vector2.ZERO,plot.size).encloses(rect),key+" label within plot")
                check(not used.any(func(other:Rect2): return other.intersects(rect)),key+" label clear")
                used.append(rect)
    viewer._process(0.12)
    check(viewer.preview_days>0 and not viewer.fly.disabled,"time preview preserves launch")
    check(viewer.belt.points!=rocks and viewer.source.text.contains("Estimate"),"moving estimated belt")
    viewer.launch()
    check(app.travel.is_traveling() and app.travel.destination_id=="earth","flight remains available during preview")
    app.travel.cancel()
    viewer.open()
    viewer._process(0.12)
    viewer.play.pressed.emit()
    var frozen: float = viewer.preview_days
    viewer._process(1.0)
    check(frozen==viewer.preview_days,"pause stays at the same estimated instant")
    viewer.advance_preview(85.0)
    for index in [0,1,3,9,128,1039,2999]:
        var orbit: Dictionary = viewer.belt.orbits[index]
        var elapsed: float = (viewer.belt.last_day+viewer.preview_days-orbit.epoch)*86400.0
        var exact = viewer.belt.Math.orbit_position(orbit,elapsed)
        var expected := Vector3(exact.x/viewer.AU,exact.y/viewer.AU,exact.z/viewer.AU)
        check(viewer.belt.points[index].distance_to(expected)<0.000003,"asteroid playback matches solver "+str(index))
    viewer.advance_preview(400)
    check(viewer.preview_days>365 and not viewer.playing,"unbounded playback remains manually pausable")
    viewer.reset_time()
    check(viewer.belt.points==rocks and viewer.preview_days==0,"reversible time preview")
    viewer.close()
    check(app.day==day and app.camera.transform.is_equal_approx(original),"clock and camera preserved")
    for epoch in [0.0,0.5,1.0]:
        app.day = epoch
        app.update_bodies()
        viewer.open()
        for id in viewer.fits:
            var fit = viewer.fits[id]
            var ref = app.ephemeris.position(id,epoch+(-0.2 if epoch>0.5 else 0.2))
            var offset := -0.2 if epoch>0.5 else 0.2
            check(fit.at(offset).distance_to(Vector3(ref.x/viewer.AU,ref.y/viewer.AU,ref.z/viewer.AU))<0.00005,id+" forecast near sample")
        viewer.close()
    app.toggle_observatory()
    viewer.open()
    check(viewer.paths.size()==10 and viewer.source.text.contains("Sandbox"),"sandbox planet and asteroid paths")
    for id in viewer.paths:
        check(viewer.paths[id][0].distance_to(viewer.world_points[id])<0.00001,id+" sandbox consistent")
    viewer.close()
    print(checks," map tilt checks, ",failures," failures")
    quit(1 if failures else 0)
