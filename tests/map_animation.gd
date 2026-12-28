extends SceneTree

var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", label)

func nearest_distance(points: PackedVector3Array, mars: Vector3) -> float:
    var best := INF
    for point in points:
        best = minf(best, point.distance_to(mars))
    return best

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var viewer = app.system_map
    var day: float = app.day
    var clock: float = app.simulation.observation_unix_seconds()
    viewer.open()
    check(viewer.playing and viewer.play.text == "Pause", "map opens in automatic playback")
    var start: float = viewer.preview_days
    var start_point: Vector3 = viewer.world_points.mars
    viewer._process(1.0)
    check(viewer.preview_days > start and viewer.world_points.mars != start_point, "automatic playback advances displayed planets")
    check(app.day == day and app.simulation.observation_unix_seconds() == clock, "map playback leaves simulation clock unchanged")

    viewer.toggle_play()
    var paused: float = viewer.preview_days
    viewer._process(2.0)
    check(not viewer.playing and viewer.preview_days == paused, "Space pause freezes playback")
    viewer.toggle_play()
    viewer._process(0.2)
    check(viewer.playing and viewer.preview_days > paused, "Space resumes playback")

    viewer.advance_preview(400.0)
    check(viewer.preview_days > 365.0 and viewer.playing, "playback continues past 365 days")
    check(viewer.source.text.contains("Estimate") and viewer.source.text.contains("days"), "estimated positions remain identified")

    var mars_au: Vector3 = viewer.world_points.mars
    check(viewer.belt.nearest >= 0 and absf(viewer.belt.distance-nearest_distance(viewer.belt.points,mars_au)) < 0.000001, "ATLAS nearest uses displayed 3D positions")

    for id in ["ceres", "vesta"]:
        viewer.choose(id)
        check(not viewer.fly.disabled and viewer.fly.text == "Fly to "+id.capitalize(), id+" remains flyable during playback")
        viewer.fly.pressed.emit()
        check(app.travel.is_traveling() and app.travel.destination_id == id, id+" flight handoff during playback")
        check(app.day == day and app.simulation.observation_unix_seconds() == clock, id+" flight preserves simulation clock")
        app.travel.cancel()
        viewer.open()
        viewer.advance_preview(400.0)

    viewer.close()
    var closed: float = viewer.preview_days
    viewer._process(2.0)
    check(not viewer.playing and viewer.preview_days == closed, "closed map stops animation work")
    print(checks, " map animation checks, ", failures, " failures")
    quit(1 if failures else 0)
