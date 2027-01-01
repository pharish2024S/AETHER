extends SceneTree
var checks := 0
var failures := 0
const DWARFS := ["pluto","haumea","makemake","eris"]
const MOONS := ["charon","styx","nix","kerberos","hydra"]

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
    check(app.dated and app.ephemeris.series.has("pluto"),"Pluto Horizons")
    if failures==0:
        verify(app)
    print(checks," outer checks, ",failures," failures")
    quit(1 if failures else 0)

func verify(app) -> void:
    var viewer = app.system_map
    app.frame_observation("earth",0.25)
    app.paused = true
    check(app.kuiper_sky.is_visible_in_tree() and not app.kuiper_field.visible,"distant band from Earth")
    viewer.open()
    viewer.outer_button.pressed.emit()
    check(viewer.outer and viewer.chart.requested<5.0 and viewer.kuiper.points.size()>2000,"outer preset and SBDB")
    check(viewer.kuiper.points.size()==app.kuiper_sky.catalog_count,"matching sample")
    var p: Vector3 = viewer.kuiper.points[0]
    viewer.advance_preview(50.0)
    check(viewer.kuiper.points[0]!=p and app.day==0.25,"belt animation independent")
    viewer.reset_time()
    check(viewer.kuiper.points[0]==p,"Kuiper replay reset")
    viewer.scout.pressed.emit()
    check(viewer.rock==viewer.kuiper.nearest and viewer.fly.disabled and viewer.title.text==viewer.kuiper.names[viewer.rock],"Neptune scout uses Kuiper sample")
    viewer.preset(67.0)
    viewer.featured.Vesta.pressed.emit()
    check(not viewer.outer and viewer.selected=="vesta" and viewer.reference_id=="mars","main belt restored")
    viewer.show_outer()
    check(viewer.reference_id=="neptune" and viewer.badge.text.contains("NEW HORIZONS"),"outer restored")
    for id in DWARFS:
        viewer.featured[id.capitalize()].pressed.emit()
        check(viewer.selected==id and not viewer.fly.disabled and viewer.world_points[id].length()>30.0,id+" selection")
    viewer.featured.Pluto.pressed.emit()
    viewer.fly.pressed.emit()
    check(app.travel.is_traveling() and app.travel.destination_id=="pluto","launch from B")
    var crossed := 0
    for i in 600:
        if not app.travel.is_traveling(): break
        app._process(1.0/30)
        if app.kuiper_field.visible and app.kuiper_field.indices.size()>0: crossed+=1
    print("Earth to Pluto Kuiper frames ",crossed)
    check(crossed>10 and app.day==0.25 and app.can_orbit_arrival(),"Kuiper flythrough")
    var tools=app.atlas_console.tools
    check(tools.execute(tools.parse("Explore the Kuiper Belt")).contains("Makemake"),"ATLAS discovery")
    check(tools.execute(tools.parse("Compare Pluto and Charon")).contains("606.00"),"compare")
    tools.execute(tools.parse("Fly to the smaller one"))
    check(app.travel.destination_id=="charon" and app.travel.is_traveling(),"ATLAS contextual trip")
    app._process(35.0)
    for id in DWARFS+MOONS:
        var h=app.ephemeris
        check(h.series[id].size()==25 and h.position(id,0.25).length()>30.0*149597870.7,id+" hourly vectors")
        app.travel_destination(id)
        app._process(35.0)
        var mesh=app.unified_meshes[id]
        var cam=app.camera
        check(mesh.visible and app.can_orbit_arrival() and cam.is_position_in_frustum(mesh.position),id+" centered")
        check(is_finite(cam.get_camera_projection().get_z_far()) and not app.kuiper_field.visible,id+" clear arrival")
        var pose:Transform3D=cam.transform
        app.enter_flight()
        app._process(0.05)
        check(cam.transform.is_equal_approx(pose) and app.navigation.current_speed_km_s==0.0,id+" takeover")
        app.exit_flight()
    app.toggle_observatory()
    app.travel_destination("eris")
    app._process(35.0)
    check(app.can_orbit_arrival() and not app.dated,"sandbox arrival")
