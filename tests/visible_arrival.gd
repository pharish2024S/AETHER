extends SceneTree
## Run with the compatibility renderer for a pixel comparison. In headless
## mode check projection, target bounds and material availability only.
var failures := 0
var checks := 0
var rendered := 0
var app

func _init() -> void:
    call_deferred("run")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ", message)

func usable_projection(cam: Camera3D) -> bool:
    var far_z := cam.get_camera_projection().get_z_far()
    if not is_finite(far_z) or far_z <= cam.near:
        return false
    for plane in cam.get_frustum():
        if not plane.normal.is_normalized() or not is_finite(plane.d):
            return false
    return true

func capture() -> Image:
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func pixel_check(body: MeshInstance3D) -> void:
    # Freeze time and compare the actual framebuffer with and without this
    # mesh. A star field, HUD, or another body cannot pass by itself.
    var shown: Image = await capture()
    body.visible = false
    var hidden: Image = await capture()
    body.visible = true
    if shown == null or hidden == null or shown.is_empty() or hidden.is_empty():
        check(false, "no framebuffer readback")
        return
    var center := shown.get_size() / 2
    var half_size := int(shown.get_height() * 0.17)
    var changed := 0
    var samples := 0
    for y in range(center.y-half_size, center.y+half_size, 4):
        for x in range(center.x-half_size, center.x+half_size, 4):
            var a := shown.get_pixel(x,y)
            var b := hidden.get_pixel(x,y)
            if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) > 0.035:
                changed += 1
            samples += 1
    var coverage := float(changed)/maxi(1,samples)
    print(body.name, " / changed center pixels %.1f%%" % (coverage*100.0))
    check(coverage > 0.75, body.name + " actually rendered")
    rendered += 1

func run() -> void:
    app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.set_process(false)
    app.set_process_unhandled_input(false)
    app.layer.visible = false
    app.paused = true
    app.day = 161.0 / 1440.0
    app.update_bodies()
    var cam: Camera3D = app.camera
    for id in ["io","europa","ganymede","callisto","earth","moon","sun","jupiter"]:
        app.observe()
        if id == "io":
            app.travel_focus(1)  # Same callback as the Fly to Io button.
        else:
            app.travel_destination(id)
        var body: MeshInstance3D = app.unified_meshes[id]
        var valid := true
        var started: bool = app.travel.is_traveling()
        check(started, id + " travel began")
        while app.travel.is_traveling():
            app._process(1.0/30.0)
            valid = valid and usable_projection(cam)
        check(valid, id + " finite projection throughout flight")
        check(usable_projection(cam), id + " valid far plane on arrival")
        var depth := -cam.to_local(body.position).z
        var radius := body.scale.x
        var far_z := cam.get_camera_projection().get_z_far()
        check(depth-radius > cam.near and depth+radius < far_z, id + " complete disk inside depth range")
        check(body.is_visible_in_tree() and body.mesh.material.albedo_texture != null, id + " visible textured mesh")
        check(cam.unproject_position(body.position).distance_to(root.get_visible_rect().size*0.5)<1.0, id + " centered")
        if id == "io":
            print("Io altitude %.1f km, effective far plane %.1f, expected center " % [
                app.navigation.target_surface_distance_km, far_z], cam.unproject_position(body.position))
        if DisplayServer.get_name() != "headless":
            await pixel_check(body)
    print(checks, " arrival visibility checks, ", failures, " failures, ", rendered, " framebuffer comparisons")
    quit(1 if failures else 0)
