extends Node3D

const System = preload("res://world/jovian.gd")
const Scout = preload("res://atlas/scout.gd")
const HUD = preload("res://world/hud.gd")
const SPEEDS := [0.00025, 0.001, 0.005, 0.02, 0.10, 0.5]
const SolarView = preload("res://world/solar_view.gd")
var earth_mode := false
var solar: SolarView
var sun := DirectionalLight3D.new()
var layer := CanvasLayer.new()
var day := 0.0
var rate := 1
var paused := false
var watching := true
var fly_speed := 2.0
var camera := Camera3D.new()
var planet: MeshInstance3D
var moons: Array[MeshInstance3D] = []
var ui := HUD.new()
var report: Dictionary
var replay: Dictionary = {}

func _ready() -> void:
    var sky := Sky.new()
    var panorama := PanoramaSkyMaterial.new()
    panorama.panorama = load("res://assets/stars.png")
    sky.sky_material = panorama
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("91acdc")
    env.ambient_light_energy = 0.24
    camera.environment = env
    camera.far = 350
    camera.near = 0.003
    add_child(camera)
    camera.current = true
    sun.rotation_degrees = Vector3(-22, -38, 0)
    sun.light_color = Color("fff8eb")
    sun.light_energy = 1.16
    add_child(sun)
    planet = make_body("Jupiter", 1.0)
    planet.scale.y = 0.935
    for m in System.MOONS:
        moons.append(make_body(m.name, m.radius / System.RADIUS_KM))
    add_child(layer)
    layer.add_child(ui)
    ui.setup(self)
    observe()
    update_bodies()
    search()

func make_body(title: String, radius: float) -> MeshInstance3D:
    var body := MeshInstance3D.new()
    body.name = title
    var sphere := SphereMesh.new()
    sphere.radius = radius
    sphere.height = radius * 2.0
    sphere.radial_segments = 128 if radius > 0.5 else 48
    sphere.rings = 64 if radius > 0.5 else 24
    var surface := StandardMaterial3D.new()
    surface.albedo_texture = load("res://assets/" + title.to_lower() + ".png")
    surface.roughness = 1.0
    surface.metallic_specular = 0.0
    sphere.material = surface
    body.mesh = sphere
    add_child(body)
    return body

func search() -> void:
    report = Scout.run(day)
    ui.show_report(report, Scout.save(report))

func observe() -> void:
    watching = true
    camera.set_orthogonal(4.25, 0.01, 350)
    camera.position = Vector3(0,0,40)
    camera.rotation = Vector3.ZERO

func enter_flight() -> void:
    if watching:
        camera.position.z = maxf(1.2, camera.size * 0.5 / tan(deg_to_rad(28.0)))
        camera.set_perspective(56, 0.003, 350)
    watching = false
    replay = {}

func toggle_view() -> void:
    if watching:
        enter_flight()
    else:
        observe()

func focus(index: int) -> void:
    enter_flight()
    camera.rotation = Vector3.ZERO
    if index == 0:
        camera.position = Vector3(0,0,3.2)
        fly_speed = 2.0
    else:
        paused = true
        camera.position = moons[index-1].position + Vector3(0,0,0.097)
        fly_speed = 0.06

func jump(index: int) -> void:
    if index >= report.events.size():
        return
    observe()
    replay = report.events[index]
    day = replay.time
    paused = true
    rate = 1
    update_bodies()

func play_event() -> void:
    if replay.is_empty():
        return
    observe()
    day = replay.start
    rate = 2
    paused = false
    update_bodies()

func home() -> void:
    replay = {}
    day = 0.0
    rate = 1
    paused = false
    observe()
    update_bodies()
    search()

func toggle_pause() -> void:
    paused = not paused
    if not paused and not replay.is_empty() and day >= replay.end:
        replay = {}

func change_rate(steps: int) -> void:
    rate = clampi(rate + steps, 0, SPEEDS.size()-1)

func update_bodies() -> void:
    planet.rotation.y = fmod(day * TAU / 0.41354, TAU)
    for i in moons.size():
        moons[i].position = System.position_at(i, day)

func toggle_system() -> void:
    earth_mode = not earth_mode
    replay = {}
    if solar == null:
        solar = SolarView.new()
        add_child(solar)
        solar.setup(self,layer)
    sun.visible = not earth_mode
    planet.visible = not earth_mode
    for moon in moons:
        moon.visible = not earth_mode
    ui.visible = not earth_mode
    solar.visible = earth_mode
    solar.panel.visible = earth_mode
    solar.stop_day = -1
    if earth_mode:
        solar.camera.current = true
        solar.sync()
    else:
        camera.current = true
        observe()
        update_bodies()
        search()

func _process(delta: float) -> void:
    if earth_mode:
        solar.tick(delta)
        return
    if not paused:
        day += SPEEDS[rate] * delta
        if not replay.is_empty() and day >= replay.end:
            day = replay.end
            paused = true
        update_bodies()
    var move := Vector3(
        int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
        int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
        int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
    if not move.is_zero_approx():
        enter_flight()
        var fast := 5.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0
        camera.position += camera.basis * move.normalized() * delta * fly_speed * fast
    ui.refresh()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
        toggle_system()
        return
    if earth_mode:
        solar.handle(event)
        return
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        enter_flight()
        camera.rotation.y -= event.relative.x * 0.004
        camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.004,-1.55,1.55)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            var factor := 0.8 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.25
            if watching:
                camera.size = clampf(camera.size * factor, 0.2, 65.0)
            else:
                fly_speed = clampf(fly_speed / factor, 0.01, 60.0)
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: toggle_pause()
            KEY_F: toggle_view()
            KEY_O: observe()
            KEY_R: search()
            KEY_H: ui.visible = not ui.visible
            KEY_HOME: home()
            KEY_BRACKETLEFT: change_rate(-1)
            KEY_BRACKETRIGHT: change_rate(1)
            KEY_1, KEY_2, KEY_3: jump(event.keycode - KEY_1)
            KEY_P: play_event()
            KEY_ESCAPE: ui.visible = true; observe()
