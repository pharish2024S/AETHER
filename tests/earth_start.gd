extends SceneTree
func _init() -> void:
    call_deferred("run")

func run() -> void:
    var app = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    root.add_child(app)
    await process_frame
    await process_frame
    var ok: bool = app.dated and app.navigation.target_name=="Earth" and app.ui.get_node("BuildVersion").is_visible_in_tree()
    ok = ok and app.unified_meshes.earth.is_visible_in_tree() and app.ui.shadow_button.is_visible_in_tree()
    ok = ok and app.ui.mode_title.text.contains("HORIZONS") and app.camera.current
    if not ok:
        printerr("FAIL Earth launch")
        quit(1)
        return
    for expected in [false, true]:
        for pressed in [true,false]:
            var key := InputEventKey.new()
            key.keycode = KEY_N
            key.pressed = pressed
            root.push_input(key,true)
        await process_frame
        if app.dated != expected or not app.ui.mode_button_nasa.is_visible_in_tree():
            printerr("FAIL NASA shortcut")
            quit(1)
            return
    print("3 Earth startup checks passed, 0 failures")
    quit(0)
