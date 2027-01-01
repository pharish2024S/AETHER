extends SceneTree

const AI = preload("res://atlas/local_model.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func _init() -> void:
    call_deferred("run")

func decode(data: Dictionary, target := "*") -> Dictionary:
    var payload := JSON.stringify(data)
    return AI.decode(JSON.stringify({"done":true,"message":{"content":payload}}).to_utf8_buffer(),target)

func angle(reference: String, degrees: float) -> Dictionary:
    return {"intent":reference,"degrees":degrees}

func eye(app) -> Vector3:
    return app.camera.position - app.unified_meshes[app.selected_destination_id].position

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    app.set_process(false)
    app.frame_observation("moon",0.0127)
    var c = app.atlas_console
    c.set_process(false)
    c.open()
    c.submit("show me the dark side")
    check(c.visible and c.model.request == null and c.action.visible,"manual local retry when AI is off")
    var cmd := decode(angle("lighting_angle",180))
    check(cmd.get("tool") == "plan","direction from structured response")
    if not cmd.is_empty(): exercise(app,c)
    print(checks," semantic checks, ",failures," failures")
    quit(1 if failures else 0)

func exercise(app,c) -> void:
    var initial_eye := eye(app)
    c._manual_angle()
    c.axis_menu.select(1)
    c.angle_slider.value = 147
    check(c.proposal.steps[0].reference == "parent" and c.proposal.steps[0].degrees == 147 and eye(app) == initial_eye,"editable reference and angle")
    c.submit("cancel")
    check(not c.angle_row.visible and c.proposal.is_empty() and eye(app) == initial_eye,"cancel avoids motion")
    c.toggle_ai()
    for bad in [{"intent":"lighting_angle"},angle("parent_angle",190),angle("rotate",-1),angle("lighting_angle",0.5),{"intent":"rotate","degrees":"60"},{"intent":"rotate","degrees":15,"id":"jupiter"},{"intent":"shell","degrees":0}]:
        check(decode(bad).is_empty(),"reject malformed action")
    for id in ["moon","io","titan","ceres","saturn"]:
        app.frame_observation(id,0.0127)
        app.paused = true
        for key in ["lighting_angle","parent_angle","rotate"]:
            var axis := "sun" if key == "lighting_angle" else str(c.pilot.Catalog.get_body(id).parent_id)
            for amount in [180,90,37,0]:
                c.open()
                var initial := eye(app)
                var direction: Vector3 = initial.normalized() if key == "rotate" else app.ephemeris.position(axis,app.day).subtract(app.ephemeris.position(id,app.day)).to_vector3().normalized()
                var proposal := decode(angle(key,amount))
                c.on_result(proposal)
                check(c.action.text == "Start plan" and eye(app) == initial,"preview only")
                c.action.pressed.emit()
                var result := eye(app)
                check(is_equal_approx(result.length(),initial.length()) and app.can_orbit_arrival() and app.camera.transform.is_finite(),"stable orbit")
                check(absf(direction.dot(result.normalized()) - cos(deg_to_rad(amount)))<0.00001,"angle %s %s %s"%[id,key,amount])
                check(app.day == 0.0127 and app.paused and app.selected_destination_id == id,"same time and destination")
                c.open()
                c.submit("undo")
                check(eye(app).is_equal_approx(initial),"undo pose")
    app.frame_observation("sun",0.0)
    c.open()
    c.on_result(decode(angle("lighting_angle",180)))
    check(c.proposal.is_empty(),"no night hemisphere for the Sun")
