extends SceneTree

const System = preload("res://world/jovian.gd")
const Scout = preload("res://atlas/scout.gd")
var failures := 0
var checks := 0

func check(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", detail)

func _init() -> void:
    call_deferred("run")

func run() -> void:
    for i in System.MOONS.size():
        var m: Dictionary = System.MOONS[i]
        var center: float = (1-m.phase / TAU)*m.days
        check(System.transiting(i, center), "front hemisphere")
        check(not System.transiting(i, center+m.days/2), "behind planet")
        check(System.position_at(i, 1).distance_to(System.position_at(i, 1+m.days)) < 0.0001, "orbital period")
        var wins := Scout.windows(i, center, center+0.001)
        check(wins.size()==1 and is_equal_approx(wins[0][0],center), "clip partial windows")
    check(Scout.scan(0,0).is_empty(), "empty time range")
    var report := Scout.run(0)
    check(report.days==30 and report.events.size()==7, "baseline scan")
    check(report.events[0].pair=="Io + Callisto", "top choice")
    check(Scout.run(0)==report,"repeatable")
    var expanded := false
    for d in range(0, 600, 5):
        var r := Scout.run(d)
        if r.days > 30:
            expanded = true
            check(r.days == 60 or r.days == 120, "bounded expansion")
            break
    check(expanded,"evidence driven expansion")
    var score := INF
    for ev in report.events:
        check(ev.start < ev.time and ev.time < ev.end and ev.end <= 30, "ordered times")
        check(ev.quality <= score, "ranked")
        score = ev.quality
        check(System.transiting(ev.a, ev.time) and System.transiting(ev.b, ev.time), "simultaneous transits")
        check(absf(System.position_at(ev.a,ev.time).x-System.position_at(ev.b,ev.time).x)>0.065, "separated")
    var view = load("res://main.tscn").instantiate()
    root.add_child(view)
    view.paused = true
    await process_frame
    await process_frame
    check(view.report==report, "autostart")
    check(view.moons.size()==4 and view.planet.mesh != null,"bodies built")
    check(view.planet.mesh.material.albedo_texture.get_width()>0, "texture imported")
    var record = JSON.parse_string(FileAccess.get_file_as_string("user://latest_scan.json"))
    check(record.events.size()==7,"persist results")
    for i in 3:
        view.ui.result_buttons[i].pressed.emit()
        check(view.paused and view.watching and is_equal_approx(view.day,report.events[i].time), "select result")
        view.ui.replay_button.pressed.emit()
        check(not view.paused and is_equal_approx(view.day,report.events[i].start), "start replay")
        view._process(200)
        check(view.paused and is_equal_approx(view.day,report.events[i].end),"stop at end")
    view.ui.mode_button.pressed.emit()
    check(not view.watching and view.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "flight view")
    view.focus(2)
    check(view.paused and view.camera.position.distance_to(view.moons[1].position)<0.11, "focus Europa")
    view.home()
    check(view.watching and view.replay.is_empty() and view.day==0, "reset")
    await process_frame
    for child in view.ui.get_children():
        if (child is Label or child is Button) and child.visible:
            var box: Rect2 = child.get_rect()
            if not Rect2(0,0,1200,750).encloses(box):
                check(false,"widget outside viewport " + child.text)
    print(checks, " checks, ",failures, " failures")
    quit(1 if failures else 0)
