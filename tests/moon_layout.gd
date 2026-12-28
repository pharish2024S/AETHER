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

func inside(control: Control, viewport: Vector2) -> bool:
    return Rect2(Vector2.ZERO, viewport).encloses(control.get_global_rect())

func no_overlap(a: Control, b: Control) -> bool:
    return not a.get_global_rect().intersects(b.get_global_rect())

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var directory = app.directory
    var targets := [Vector2(1080,675), Vector2(1200,750), Vector2(1920,1080)]
    for viewport in targets:
        root.size = viewport
        await process_frame
        directory.open()
        await process_frame
        check(directory.get_child(0) is CenterContainer,"directory centered by container")
        check(directory.tabs.get_tab_title(0)=="Overview" and directory.tabs.get_tab_title(1)=="ATLAS Eclipses",
            "overview and atlas tabs")
        check(inside(directory.query,viewport) and inside(directory.system,viewport) and inside(directory.results,viewport),
            "overview controls contained at %s" % viewport)
        check(inside(directory.title_label,viewport) and inside(directory.detail,viewport) and inside(directory.fly,viewport),
            "overview details contained at %s" % viewport)
        check(no_overlap(directory.query,directory.system) and no_overlap(directory.system,directory.flights),
            "filter controls do not overlap at %s" % viewport)
        check(no_overlap(directory.results,directory.detail) and no_overlap(directory.detail,directory.fly),
            "overview columns do not overlap at %s" % viewport)
        directory.tabs.current_tab = 1
        await process_frame
        check(inside(directory.scan,viewport) and inside(directory.cancel,viewport) and inside(directory.scan_status,viewport),
            "atlas controls contained at %s" % viewport)
        check(no_overlap(directory.scan,directory.cancel) and no_overlap(directory.cancel,directory.scan_status),
            "atlas actions do not overlap at %s" % viewport)
        var fixture: Array[Dictionary] = [{"moon_id":"io","parent_id":"jupiter","kind":"total",
            "coverage":1.0,"peak_day":0.5,"duration_seconds":3600.0,"reason":"maximum coverage"}]
        directory._show_eclipse_results(fixture)
        await process_frame
        check(directory.eclipse_results.get_child_count()==1,"atlas creates an eclipse card")
        var card: Control = directory.eclipse_results.get_child(0)
        check(inside(card,viewport),"eclipse card contained at %s" % viewport)
        directory.close()
    print(checks," moon layout checks, ",failures," failures")
    quit(1 if failures else 0)
