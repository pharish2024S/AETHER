extends Node3D
## Camera and relative positions for the Earth-centered frame.
const PlanetLight = preload("res://world/planet_light.gd")
const Model = preload("res://world/solar.gd")
const PanelUI = preload("res://world/solar_ui.gd")
const NavigationController = preload("res://world/navigation_controller.gd")
const Coordinates = preload("res://world/precision.gd")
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
            mat.albedo_texture = load(PlanetLight.Catalog.get_body(obj.name.to_lower()).rendering.texture)
        sphere.material = mat
        obj.mesh = sphere
        add_child(obj)
        PlanetLight.setup(obj,Model.NAMES[i].to_lower())
        bodies.append(obj)
    layer.add_child(panel)
    panel.setup(self)
    select(0)

func configure_navigation() -> void:
    var body_data: Array[Dictionary] = []
    for i in 3:
        var p: Vector3 = bodies[i].position
        body_data.append({"name": Model.NAMES[i],
            "position_km": Coordinates.Coordinate.new(p.x * 6378.1, p.y * 6378.1, p.z * 6378.1),
            "radius_km": Model.RADII[i] * 6378.1})
    # Keep the physical catalog available to nearest-body readouts even though
    # the legacy Earth frame does not render Jupiter or its moons.
    var earth_position: Coordinates.Coordinate = app.simulation.position_of("earth")
    var jupiter_position: Coordinates.Coordinate = app.simulation.position_of("jupiter").subtract(earth_position)
    body_data.append({"name": "Jupiter", "position_km": jupiter_position,
        "radius_km": 71492.0})
    for body_id in ["io", "europa", "ganymede", "callisto"]:
        var body_position: Coordinates.Coordinate = app.simulation.position_of(body_id).subtract(earth_position)
        var radius: float = float({"io":1821.49, "europa":1560.8, "ganymede":2631.2, "callisto":2410.3}.get(str(body_id), 0.0))
        body_data.append({"name": str(body_id).capitalize(), "position_km": body_position,
            "radius_km": float(radius)})
    app.navigation.configure(camera, 6378.1, camera.position, body_data)
    app.navigation.set_target_body(target)

func select(index: int) -> void:
    # Explicit selection transfers camera ownership back to this orbit rig.
    if app != null and app.navigation.camera == camera and app.navigation.mode == NavigationController.Mode.FREE:
        app.navigation.exit_free()
    stop_day = -1.0
    target = index
    azimuth = 0.0
    elevation = 0.0
    zoom = 3.6
    if app != null and app.navigation.camera == camera:
        app.navigation.set_target_body(target)
    sync()

func seek(index: int) -> void:
    stop_day = -1
    app.day = Model.next_phase(app.day, index)
    app.paused = true
    select(1)

func watch_cycle() -> void:
    select(1)
    stop_day = app.day + Model.CYCLE
    app.paused = false

func toggle_free_flight() -> void:
    if app.navigation.camera != camera:
        configure_navigation()
    if app.navigation.mode == NavigationController.Mode.FREE:
        app.navigation.exit_free()
        _capture_orbit_pose()
        sync()
    else:
        app.navigation.sync_from_camera()
        app.navigation.set_target_body(target)
        camera.set_perspective(49.0, 0.025 * Model.RADII[target], 51000)
        app.navigation.enter_free()

func _capture_orbit_pose() -> void:
    var offset: Vector3 = camera.position - bodies[target].position
    var distance: float = maxf(offset.length(), 0.001)
    zoom = distance / Model.RADII[target]
    azimuth = atan2(offset.x, offset.z) - _base_yaw(app.day)
    elevation = asin(clampf(offset.y / distance, -1.0, 1.0))

func _base_yaw(t: float) -> float:
    if target == 1:
        return Model.moon_angle(t)+PI
    if target == 2:
        return Model.sun_angle(t)+PI
    return 0.0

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
    if app.navigation.mode == NavigationController.Mode.FREE and app.navigation.camera == camera:
        var move := Vector3(
            int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
            int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
            int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
        app.navigation.tick(delta, move)

func sync() -> void:
    var t: float = app.day
    var old_center := bodies[target].position
    for i in 3:
        bodies[i].position = Model.position(i,t)
    bodies[0].basis = Basis(Vector3.BACK,deg_to_rad(-23.44))*Basis(Vector3.UP,fposmod(TAU*t/Model.DAY,TAU))
    bodies[1].rotation.y = Model.moon_angle(t)+PI
    bodies[2].rotation.y = fposmod(TAU*t/25.0,TAU)
    light.look_at(-bodies[2].position,Vector3.UP)
    PlanetLight.solar(bodies,t)
    var navigation_free: bool = app.navigation.mode == NavigationController.Mode.FREE and app.navigation.camera == camera
    if navigation_free:
        # The Moon and Sun move in this Earth-centered model. Carry the
        # camera by the same displacement without adding pilot velocity.
        var shift := bodies[target].position - old_center
        var eye: Coordinates.Coordinate = app.navigation.position_km
        var scale_km: float = app.navigation.render_scale_km
        eye.x += shift.x * scale_km
        eye.y += shift.y * scale_km
        eye.z += shift.z * scale_km
    if app.navigation.camera == camera:
        for i in 3:
            app.navigation.update_body_position_scene(i, bodies[i].position)
    if navigation_free:
        app.navigation.sync_to_camera()
        panel.refresh()
        return
    # For Moon observations the default eye stays on the Earth-facing side.
    var yaw := azimuth + _base_yaw(t)
    var radial := Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))
    camera.position = bodies[target].position + radial * (zoom * Model.RADII[target])
    camera.look_at(bodies[target].position, Vector3.UP)
    camera.set_perspective(49.0,0.025*Model.RADII[target],51000)
    if app.navigation.camera == camera:
        app.navigation.sync_from_camera()
        app.navigation.set_target_body(target)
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
    var free: bool = app.navigation.camera == camera and app.navigation.mode == NavigationController.Mode.FREE
    if free and app.navigation.handle_event(event):
        return
    # Flight owns mouse motion. Keyboard destination and clock commands remain
    # available so selection can explicitly return control to the orbit rig.
    if free and not (event is InputEventKey):
        return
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
            KEY_F: toggle_free_flight()
            KEY_H:
                panel.visible = not panel.visible
                app.navigation_hud.visible = panel.visible
            KEY_ESCAPE:
                panel.visible = true
                app.navigation_hud.visible = true
                select(target)
            KEY_HOME: reset()
            KEY_SPACE: app.toggle_pause()
            KEY_P: watch_cycle()
            KEY_BRACKETLEFT: rate_change(-1)
            KEY_BRACKETRIGHT: rate_change(1)
