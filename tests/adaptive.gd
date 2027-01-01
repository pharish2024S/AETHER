extends SceneTree
const Quality = preload("res://world/adaptive_quality.gd")
var count := 0
var failures := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    count += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func feed(q, frames: int, ms: float) -> void:
    for i in frames: q.sample(ms)

func run() -> void:
    var q := Quality.new()
    check(q.percent()==100,"safe initial scale")
    feed(q,120,16.67)
    check(q.percent()==100,"no early boost")
    feed(q,3600,16.67)
    check(q.percent()==200,"bounded supersampling")
    q.sample(240.0)
    check(q.percent()==200,"ignore isolated loading stall")
    feed(q,4,56.0)
    check(q.percent()<=100,"rapid recovery under severe pressure")
    var reduced := q.percent()
    feed(q,800,16.67)
    check(q.percent()==reduced,"cooldown avoids oscillation")
    feed(q,600,33.3)
    check(q.percent()==70 and not q.fine(),"emergency floor")
    feed(q,20000,16.67)
    check(q.percent()>100 and q.fine(),"recovers after sustained headroom")
    q.reset()
    for i in 500: q.sample(32.0 if i%8==0 else 16.7)
    check(q.percent()<100,"repeated slow tail reduces quality")
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    var s = app.navigation_settings
    var saved: Dictionary = s._settings.duplicate()
    var original := root.scaling_3d_scale
    var mode := root.content_scale_mode
    var pose: Transform3D = app.camera.transform
    var old_mesh: Mesh = app.unified_meshes.earth.mesh
    app.paused=true
    s.set_adaptive(true,false)
    check(root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"native HUD")
    check(not s._sliders.render_percent.editable and s.detail.disabled,"manual controls protected")
    feed(s.quality,3600,16.67)
    s.apply_quality()
    check(s.quality.percent()==200 and s.effective_detail(),"high setting")
    check(app.unified_meshes.earth.material_override.get_shader_parameter("enhanced"),"extra surface detail")
    check(app.unified_meshes.earth.mesh.radial_segments>=192,"smooth limb")
    check(app.camera.transform.is_equal_approx(pose),"camera unaffected")
    s.toggle_panel()
    await process_frame
    await process_frame
    check(root.get_visible_rect().encloses(s.get_rect()),"settings within HUD")
    s.toggle_panel()
    feed(s.quality,500,40.0)
    s.apply_quality()
    check(not app.belt_field.detailed and not s.effective_detail(),"reduced detail applied")
    check(app.unified_meshes.earth.mesh==old_mesh,"base mesh restored")
    s.set_adaptive(false,false)
    check(s._settings==saved,"no manual preferences overwritten")
    check(is_equal_approx(root.scaling_3d_scale,original) and root.content_scale_mode==mode,"manual scale restored")
    check(not app.unified_meshes.earth.material_override.get_shader_parameter("enhanced"),"manual shading restored")
    check(s._sliders.render_percent.editable and not s.detail.disabled,"manual controls restored")
    print(count," adaptive checks, ",failures," failures")
    quit(1 if failures else 0)
