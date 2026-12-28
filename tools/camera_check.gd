extends Node
## Run this scene with F6. F5 still starts the ordinary explorer.
const ROUTE := ["earth", "moon", "io", "jupiter"]
const HOLD := 3.0
var app
var overlay := CanvasLayer.new()
var heading := Label.new()
var detail := Label.new()
var route_index := -1
var elapsed := 0.0
var finished := false
var max_drift := 0.0
var start_point := Vector2.ZERO
var holding := false
var missed := 0

func _ready() -> void:
    app = load("res://main.tscn").instantiate()
    add_child(app)
    app.layer.visible = false
    app.set_process_unhandled_input(false)
    app.day = 166.0 / 1440.0
    app.update_bodies()
    overlay.layer = 10
    add_child(overlay)
    for line in [heading, detail]:
        line.mouse_filter = Control.MOUSE_FILTER_IGNORE
        line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        line.size = Vector2(1200, 52)
        line.add_theme_color_override("font_shadow_color", Color.BLACK)
        line.add_theme_constant_override("shadow_offset_y", 2)
        overlay.add_child(line)
    heading.position.y = 34
    heading.add_theme_font_size_override("font_size", 22)
    heading.add_theme_color_override("font_color", Color("8debdc"))
    detail.position.y = 676
    detail.add_theme_font_size_override("font_size", 17)
    heading.text = "01   /   Jupiter     •     Orbit"
    detail.text = "Watch the center of Jupiter as the camera turns.     Enter   /   Take control"

func _process(delta: float) -> void:
    if finished:
        return
    elapsed += delta
    if route_index < 0:
        # Exercise the same right-drag path as the player without moving the OS pointer.
        var drag := InputEventMouseMotion.new()
        drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
        var phase := clampf(elapsed / HOLD, 0.0, 1.0)
        drag.relative = Vector2(68.0, 26.0) * sin(phase * PI) * delta
        app._unhandled_input(drag)
        if elapsed >= HOLD:
            _next()
        return
    if app.travel.is_traveling():
        detail.text = "Approach     •     %.1f s remaining     •     %d FPS     •     Enter   /   Take control" % [
            app.travel.estimated_arrival_seconds, Engine.get_frames_per_second()]
        return
    var body: MeshInstance3D = app.unified_meshes[ROUTE[route_index]]
    var point: Vector2 = app.camera.unproject_position(body.position)
    if not holding:
        holding = true
        elapsed = 0.0
        start_point = point
        max_drift = 0.0
        heading.text = "%02d   /   %s     •     Holding view" % [route_index + 2, app.travel.destination_name]
    max_drift = maxf(max_drift, point.distance_to(start_point))
    var error := point.distance_to(get_viewport().get_visible_rect().size * 0.5)
    var steady: bool = max_drift < 1.0 and error < 1.0 and app.camera.is_position_in_frustum(body.position) \
        and app.watching and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and body.is_visible_in_tree()
    detail.text = "%s     •     Drift %.2f px     •     %d FPS     •     Enter   /   Take control" % [
        "Centered" if steady else "Check framing", max_drift, Engine.get_frames_per_second()]
    if not steady:
        missed += 1
    if elapsed >= HOLD:
        print("Camera check ", ROUTE[route_index], " / max drift %.3f px" % max_drift)
        _next()

func _next() -> void:
    route_index += 1
    holding = false
    elapsed = 0.0
    if route_index == ROUTE.size():
        finished = true
        heading.text = "Four steady arrivals" if missed == 0 else "Check framing   /   %d frames out of tolerance" % missed
        detail.text = "Enter   /   Explore from here         R   /   Replay camera check"
        print("Camera check complete / ", missed, " frames out of tolerance")
        return
    app.travel_destination(ROUTE[route_index])
    heading.text = "%02d   /   Flying to %s" % [route_index + 2, app.travel.destination_name]

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed and not event.echo):
        return
    if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
        get_viewport().set_input_as_handled()
        app.layer.visible = true
        app.set_process_unhandled_input(true)
        overlay.queue_free()
        set_process(false)
        set_process_unhandled_input(false)
    elif finished and event.keycode == KEY_R:
        get_viewport().set_input_as_handled()
        get_tree().reload_current_scene()
