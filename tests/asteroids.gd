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

func run() -> void:
    var catalog = preload("res://world/celestial_catalog.gd")
    var horizons = preload("res://world/horizons.gd").new()
    for id in ["ceres", "vesta"]:
        var body: Dictionary = catalog.get_body(id)
        check(not body.is_empty(), id + " catalog entry")
        check(body.get("classification", "") == "dwarf_planet" if id == "ceres" else body.get("classification", "") == "asteroid", id + " classification")
        check(body.get("parent_id", "") == "sun", id + " heliocentric parent")
        check(float(body.get("physical", {}).get("radius_km", 0.0)) > 100.0, id + " physical radius")
        var shape: Array = body.get("rendering", {}).get("shape_scale", [])
        check(shape.size() == 3 and absf(float(shape[1]) - float(shape[2])) > 0.001, id + " non-spherical geometry")
        check(str(body.get("scientific", {}).get("source", "")).contains("JPL Horizons"), id + " verified orbital source")
        check(not str(body.get("rendering", {}).get("texture", "")).is_empty(), id + " documented surface texture")
        check(horizons.series.has(id) and horizons.series[id].size() == 25, id + " Horizons series")

    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    var chart = app.system_map
    chart.open()
    for id in ["ceres", "vesta"]:
        var feature_button: Button = chart.featured[id.capitalize()]
        check(feature_button.disabled == false, id + " map control enabled")
        feature_button.pressed.emit()
        check(chart.selected == id and chart.fly.disabled == false, id + " map selection enables flight")
        check(app.unified_meshes[id].mesh != null, id + " mesh exists")
        chart.fly.pressed.emit()
        check(app.travel.is_traveling() and app.travel.destination_id == id, id + " flight begins")
        app._update_unified_meshes()
        check(app.unified_meshes[id].scale.z != app.unified_meshes[id].scale.x, id + " rendered as ellipsoid")
        app.travel.cancel()
        check(app.navigation.current_speed_km_s == 0.0, id + " cancellation brakes")
        chart.open()

    chart.close()
    app.select_destination("earth")
    app._update_unified_meshes()
    check(not app.unified_meshes.ceres.visible and not app.unified_meshes.vesta.visible, "distant asteroid meshes culled")
    print(checks, " asteroid checks, ", failures, " failures")
    quit(1 if failures else 0)
