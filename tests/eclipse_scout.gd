extends SceneTree

const Scout = preload("res://atlas/eclipse_scout.gd")
const Coordinates = preload("res://world/precision.gd")
var reads := 0
var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func sample(id: String, day: float) -> Coordinates.Coordinate:
    reads += 1
    if id == "sun":
        return Coordinates.Coordinate.new(0.0,0.0,100000000.0)
    if id == "jupiter":
        return Coordinates.Coordinate.new(absf(day-0.5)*1000000.0,0.0,1000000.0)
    if id == "io":
        return Coordinates.Coordinate.new(0.0,0.0,0.0)
    if id == "europa":
        return Coordinates.Coordinate.new(absf(day-0.3)*1200000.0,0.0,0.0)
    if id == "callisto":
        return Coordinates.Coordinate.new(0.0,0.0,0.0)
    return Coordinates.Coordinate.new(1000000000.0,0.0,0.0)

func behind_sample(id: String, _day: float) -> Coordinates.Coordinate:
    if id == "sun": return Coordinates.Coordinate.new(0.0,0.0,100000000.0)
    if id == "jupiter": return Coordinates.Coordinate.new(0.0,0.0,-1000000.0)
    return Coordinates.Coordinate.new(0.0,0.0,0.0)

func run() -> void:
    var aligned := Scout.metric("io",0.5,Callable(self,"sample"))
    check(bool(aligned.hit) and float(aligned.coverage) > 0.99,"aligned total coverage")
    var grazing := Scout.circle_coverage(0.0715,0.00696,0.075)
    check(grazing > 0.0 and grazing < 1.0,"grazing partial coverage")
    var clear := Scout.metric("europa",0.0,Callable(self,"sample"))
    check(not bool(clear.hit),"clear line of sight")
    var behind := Scout.metric("io",0.5,Callable(self,"behind_sample"))
    check(not bool(behind.hit) and not bool(behind.foreground),"behind observer rejected")
    check(Scout.scan(["io"],0.25,0.75,Callable(self,"sample"),3600.0).size()==1,"scan finds synthetic event")
    var clipped := Scout.scan(["io"],0.45,0.55,Callable(self,"sample"),3600.0)
    check(clipped.size()==1 and bool(clipped[0].clipped_start) and bool(clipped[0].clipped_end),"boundary clipping")
    var ranked := Scout.scan(["io","europa"],0.0,1.0,Callable(self,"sample"),3600.0)
    check(ranked.size()==2 and (float(ranked[0].coverage)>float(ranked[1].coverage)
        or (is_equal_approx(float(ranked[0].coverage),float(ranked[1].coverage))
        and float(ranked[0].duration_seconds)>=float(ranked[1].duration_seconds))),"deterministic ranking")
    check(Scout.scan(["callisto"],0.0,1.0,Callable(self,"behind_sample")).is_empty(),"empty result")
    check(Scout.scan(["io"],0.4,0.4,Callable(self,"sample")).is_empty(),"empty interval")
    var job := Scout.Job.new(["io"],0.0,1.0,Callable(self,"sample"),3600.0)
    check(not job.step(1) and not job.finished,"incremental job yields")
    job.cancel()
    check(job.step(100) and job.results().is_empty(),"cancellation discards results")
    var finished := Scout.Job.new(["io"],0.0,1.0,Callable(self,"sample"),3600.0)
    while not finished.step(5):
        pass
    var before := reads
    var events := finished.results()
    check(reads == before,"ranking must not resample the full day")
    check(events.size()==1 and events[0].coverage > 0.99,"incremental search finds totality")
    check(events.size()==1 and absf(float(events[0].peak_day)-0.5)<0.1,"peak falls in the window")
    var view = load("res://observatory.tscn").instantiate()
    root.add_child(view)
    view.set_process(false)
    await process_frame
    view.frame_eclipse("io",0.5)
    check(view.paused and view.navigation.target_name=="Io","real scene eclipse frame pauses at moon")
    view.return_from_eclipse()
    check(view.navigation.target_name=="Earth" and is_zero_approx(view.day),"real scene return restores destination")
    view.directory.open()
    view.directory.tabs.current_tab = 1
    check(view.directory.scan.visible and view.directory.cancel.visible,"directory exposes scan and cancellation")
    view.directory.system.select(0)
    view.directory.refresh()
    view.directory.scan.pressed.emit()
    await process_frame
    check(view.directory.scan_job != null,"scan runs as incremental job")
    view.directory.cancel.pressed.emit()
    check(view.directory.scan_job == null and view.directory.cancel.disabled and not view.directory.scan.disabled,"cancel stops the job")
    print(checks," eclipse checks, ",failures," failures")
    quit(1 if failures else 0)
