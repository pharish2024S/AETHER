extends SceneTree

var checks := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", message)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    await process_frame
    app.frame_observation("saturn",20614.0/86400.0)
    app.paused = true
    app._process(0.016)
    var nav = app.navigation
    check(nav.nearest_name != "Saturn","fixture has a closer moon")
    check(app.navigation_hud.text.contains("Saturn") and app.navigation_hud.text.contains(
        nav.format_distance(nav.target_surface_distance_km)), "orbit references Saturn's surface")
    var status: String = app.atlas_console.tools.execute({"tool":"status"})
    check(status.begins_with("Target  /  Saturn") and status.contains(nav.nearest_name),"ATLAS separates target and nearest")
    app.enter_flight()
    app._process(0.016)
    check(app.navigation_hud.text.contains("Nearest") and app.navigation_hud.text.contains(nav.nearest_name),
        "free flight identifies the closest surface")
    app.exit_flight()
    for id in ["earth", "ceres", "vesta"]:
        app.frame_observation(id,0.25)
        var radius: float = app.Catalog.get_body(id).physical.radius_km
        var ratio: float = nav.target_center_distance_km / radius
        # Apparent angular radius of the bounding sphere with camera centered.
        var extent := 375.0 * tan(asin(1.0 / ratio)) / tan(deg_to_rad(app.camera.fov * 0.5))
        check(extent <= 241.0 and extent >= 221.0, id+" leaves a gap above the time controls")
    app.frame_observation("ceres",0.25)
    app.frame_eclipse("io",0.84)
    var tools = app.atlas_console.tools
    var reply: String = tools.execute({"tool":"return"})
    check(reply.contains("Ceres") and reply.contains("06:00:00 UT"),"return names restored view and time")
    var restored: Transform3D = app.camera.transform
    reply = tools.execute({"tool":"return"})
    check(reply.contains("Ceres") and not tools.changed_view and app.camera.transform == restored,
        "repeat return explains current target without moving")
    check(app.ui.get("focus_button") != null,"destination shortcut")
    if app.ui.get("focus_button") != null:
        await check_panel(app)
    print(checks," visual focus checks, ",failures," failures")
    quit(1 if failures else 0)

func check_panel(app) -> void:
    var ui = app.ui
    for id in app.Catalog.ids():
        app.frame_observation(id,0.25)
        app._process(0.0)
        await process_frame
        var body: Dictionary = app.Catalog.get_body(id)
        check(ui.focus_title.text.contains(str(body.name).to_upper()),id+" title")
        if id == "earth":
            check(ui.focus_details.text.contains("0.983 AU from Sun"),"distance at bundled date")
        if id == "mimas":
            check(ui.focus_details.text.contains("km from Saturn"),"parent distance in km")
        var prev := 117.0
        var fits := true
        for node in ui.nasa_controls:
            if node is Control and node.visible and node.position.x == 933:
                var rect: Rect2 = node.get_rect()
                fits = fits and rect.position.y >= prev and rect.end.x <= 1150 and rect.end.y <= 594
                prev = rect.end.y
        check(fits,id+" panel bounds and row separation")
        if id in ["mimas","saturn","earth"]:
            ui.focus_button.pressed.emit()
            var parent := "Earth" if id=="earth" else "Saturn"
            check(app.directory.visible and app.directory.system.text == parent,id+" moon filter")
            app.directory.close()
        if id in ["ceres","vesta","mercury","sun"]:
            ui.focus_button.pressed.emit()
            check(app.system_map.visible and app.system_map.selected == id,id+" on map")
            app.system_map.close()
    ui.toggle_image()
    app._process(0.0)
    check(not app.navigation_hud.visible and ui.focus_button.disabled and ui.focus_title.text.contains("SUN"),"SDO image context")
    ui.toggle_image()
    app.toggle_observatory()
    check(not ui.focus_button.is_visible_in_tree(),"no JPL panel in sandbox")
