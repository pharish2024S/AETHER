extends Node3D
## Camera and relative positions for the Earth-centered frame.
const Model = preload("res://world/solar.gd")
const PanelUI = preload("res://world/solar_ui.gd")
var app
var camera := Camera3D.new()
var light := DirectionalLight3D.new()
var bodies: Array[MeshInstance3D] = []
var panel := PanelUI.new()
var target := 0
var azimuth := 0.0
var elevation := 0.0
var zoom := 3.6
var stop_day := -1.0

func setup(sim, layer: CanvasLayer) -> void:
    app = sim
    camera.environment = app.camera.environment
    add_child(camera)
    add_child(light)
    light.light_energy = 1.32
    for i in 3:
        var obj := MeshInstance3D.new()
        obj.name = Model.NAMES[i]
        var sphere := SphereMesh.new()
        sphere.radius = Model.RADII[i]
        sphere.height = 2.0 * Model.RADII[i]
        sphere.radial_segments = 128
        sphere.rings = 64
        var mat := StandardMaterial3D.new()
        mat.metallic_specular = 0.0
        if i == 2:
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.albedo_texture = load("res://assets/sun.png")
        else:
            mat.albedo_texture = load("res://assets/" + obj.name.to_lower() + ".jpg")
        sphere.material = mat
        obj.mesh = sphere
        add_child(obj)
        bodies.append(obj)
    layer.add_child(panel)
    panel.setup(self)
    select(0)

func select(index: int) -> void:
    target = index
    azimuth = 0.0
    elevation = 0.0
    zoom = 3.6
    sync()

func seek(index: int) -> void:
    stop_day = -1
    app.day = Model.next_phase(app.day, index)
    app.paused = true
    select(1)

func watch_cycle() -> void:
    stop_day = app.day + Model.CYCLE
    app.paused = false
    select(1)

func tick(delta: float) -> void:
    if not app.paused:
        if stop_day >= 0:
            app.day = minf(stop_day, app.day + delta*Model.CYCLE/24.0)
            if app.day >= stop_day:
                stop_day = -1
                app.paused = true
        else:
            app.day += app.SPEEDS[app.rate] * delta
    sync()

func sync() -> void:
    var t: float = app.day
    for i in 3:
        bodies[i].position = Model.position(i,t)
    bodies[0].basis = Basis(Vector3.BACK,deg_to_rad(-23.44))*Basis(Vector3.UP,fposmod(TAU*t/Model.DAY,TAU))
    bodies[1].rotation.y = Model.moon_angle(t)+PI
    bodies[2].rotation.y = fposmod(TAU*t/25.0,TAU)
    light.look_at(-bodies[2].position,Vector3.UP)
    # For Moon observations the default eye stays on the Earth-facing side.
    var yaw := azimuth
    if target == 1:
        yaw += Model.moon_angle(t)+PI
    elif target == 2:
        yaw += Model.sun_angle(t)+PI
    var radial := Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))
    camera.position = bodies[target].position + radial * (zoom * Model.RADII[target])
    camera.look_at(bodies[target].position, Vector3.UP)
    camera.set_perspective(49.0,0.025*Model.RADII[target],51000)
    panel.refresh()

func reset() -> void:
    app.day = 0
    stop_day = -1
    app.paused = false
    app.rate = 3
    select(0)

func rate_change(step: int) -> void:
    stop_day = -1
    app.change_rate(step)

func handle(event: InputEvent) -> void:
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        azimuth -= event.relative.x*0.006
        elevation = clampf(elevation+event.relative.y*0.006,-1.5,1.5)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            zoom = maxf(zoom*0.85,1.15)
        if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            zoom = minf(zoom/0.85,12.0)
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_1, KEY_2, KEY_3: select(event.keycode-KEY_1)
            KEY_H: panel.visible = not panel.visible
            KEY_ESCAPE: panel.visible = true; select(target)
            KEY_HOME: reset()
            KEY_SPACE: app.toggle_pause()
            KEY_P: watch_cycle()
            KEY_BRACKETLEFT: rate_change(-1)
            KEY_BRACKETRIGHT: rate_change(1)
