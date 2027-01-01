extends Node3D

const System = preload("res://world/jovian.gd")
const Scout = preload("res://atlas/scout.gd")
const HUD = preload("res://world/hud.gd")
const SPEEDS := [0.00025, 0.001, 0.005, 0.02, 0.10, 0.5]
const SolarView = preload("res://world/solar_view.gd")
const Simulation = preload("res://world/simulation.gd")
const NavigationController = preload("res://world/navigation_controller.gd")
const NavigationHUD = preload("res://world/navigation_hud.gd")
const NavigationSettings = preload("res://world/navigation_settings.gd")
const TravelController = preload("res://world/travel_controller.gd")
const TravelHUD = preload("res://world/travel_hud.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
const Coordinates = preload("res://world/precision.gd")
const PlanetLight = preload("res://world/planet_light.gd")
const Observation = preload("res://world/observation_context.gd")
const Modes = preload("res://world/simulation_mode.gd")
const Horizons = preload("res://world/horizons.gd")
var ephemeris := Horizons.new()
var dated := false
var previous_state: Dictionary = {}
var eclipse_return_state: Dictionary = {}
var earth_mode := false
var solar: SolarView
var sun := DirectionalLight3D.new()
var layer := CanvasLayer.new()
var day := 0.0
var rate := 1
var paused := false
var watching := true
var _observer_pose := Transform3D.IDENTITY
var _observer_zoom := 4.25
var fly_speed := 2.0
var camera := Camera3D.new()
var planet: MeshInstance3D
var moons: Array[MeshInstance3D] = []
var ui := HUD.new()
var report: Dictionary
var replay: Dictionary = {}
var simulation := Simulation.new()
var navigation := NavigationController.new()
var navigation_hud := NavigationHUD.new()
var navigation_settings := NavigationSettings.new()
var travel := TravelController.new()
var travel_hud := TravelHUD.new()
var selected_destination_id := "jupiter"
var unified_meshes: Dictionary = {}
var unified_rendering_active := false
var _body_records: Array[Dictionary] = []
var active_mesh_count := 0
var atlas_console := preload("res://atlas/console.gd").new()
var kuiper_sky := preload("res://world/belt_sky.gd").new()
var kuiper_field := preload("res://world/belt_field.gd").new()
var belt_sky := preload("res://world/belt_sky.gd").new()
var belt_field := preload("res://world/belt_field.gd").new()
var system_map := preload("res://world/system_map.gd").new()
var directory := preload("res://world/moon_browser.gd").new()

func _ready() -> void:
    var sky := Sky.new()
    var panorama := ShaderMaterial.new()
    panorama.shader = preload("res://world/celestial_sky.gdshader")
    panorama.set_shader_parameter("panorama",load("res://assets/observatory/sky.jpg"))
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
    layer.add_child(navigation_hud)
    navigation_hud.setup(navigation)
    layer.add_child(navigation_settings)
    navigation_settings.setup(navigation, travel)
    navigation_settings.visible = false
    layer.add_child(travel_hud)
    travel_hud.setup(travel)
    layer.add_child(directory)
    directory.setup(self)
    layer.add_child(system_map)
    system_map.setup(self)
    add_child(belt_field)
    belt_field.setup(ui,system_map.belt)
    add_child(belt_sky)
    belt_sky.setup(system_map.belt,belt_field.enabled_ids)
    add_child(kuiper_field)
    kuiper_field.setup(ui,system_map.kuiper,true)
    add_child(kuiper_sky)
    kuiper_sky.setup(system_map.kuiper,kuiper_field.enabled_ids,true)
    layer.add_child(atlas_console)
    atlas_console.setup(self)
    travel.configure(navigation, camera, _travel_target, _unified_navigation_bodies,
        _update_travel_render_frame)
    _create_unified_meshes()
    navigation_settings.detail_changed.connect(_set_detail)
    navigation_settings.enhanced_changed.connect(_set_enhanced)
    navigation_settings.cinema_changed.connect(_set_cinema)
    navigation_settings.start_graphics(_benchmark_mode())
    _set_detail(navigation_settings.effective_detail())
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
    surface.albedo_texture = load(Catalog.get_body(title.to_lower()).rendering.texture)
    surface.roughness = 1.0
    surface.metallic_specular = 0.0
    sphere.material = surface
    body.mesh = sphere
    add_child(body)
    PlanetLight.setup(body,title.to_lower())
    return body

var _enhanced := false
var _smooth_meshes := {}
var _original_meshes := {}

func _smooth_body(body: MeshInstance3D, enable: bool) -> void:
    if not body.mesh is SphereMesh: return
    if not enable:
        if _original_meshes.has(body):
            body.mesh = _original_meshes[body]
            _original_meshes.erase(body)
        return
    if _original_meshes.has(body): return
    var original: SphereMesh = body.mesh
    var shape := Vector2(original.radius,original.height)
    if not _smooth_meshes.has(shape):
        # Share geometry across all bodies of identical shape. Materials
        # are already per-instance overrides, including Earth's halo.
        var sphere := SphereMesh.new()
        sphere.radius = original.radius
        sphere.height = original.height
        sphere.radial_segments = 192
        sphere.rings = 96
        _smooth_meshes[shape] = sphere
    _original_meshes[body] = original
    body.mesh = _smooth_meshes[shape]

# Load the larger maps only on first use. Retain them through quality
# changes so recovery never re-decodes the images mid-flight.
var _weather := preload("res://world/weather.gd").new()
var _cinema_maps := {}
var _standard_maps := {}

func _set_cinema(enabled: bool) -> void:
    _weather.set_enabled(unified_meshes,enabled,day)
    var earth: ShaderMaterial = unified_meshes.earth.material_override
    if enabled and _cinema_maps.is_empty():
        var paths := {"surface_map":"day","cloud_map":"clouds","night_map":"night"}
        for key in paths:
            _standard_maps[key] = earth.get_shader_parameter(key)
            _cinema_maps[key] = load("res://assets/cinema/%s.jpg" % paths[key])
    for key in _standard_maps:
        earth.set_shader_parameter(key,_cinema_maps[key] if enabled else _standard_maps[key])
    for body in unified_meshes.values():
        body.material_override.set_shader_parameter("cinema",enabled)
        for child in body.get_children():
            if child is MeshInstance3D and child.name in [&"Atmosphere",&"Corona",&"Rings"]:
                child.material_override.set_shader_parameter("cinema",enabled)

func _set_enhanced(enabled: bool) -> void:
    _enhanced = enabled
    for body in unified_meshes.values():
        if body.material_override.shader in [PlanetLight.Surface,PlanetLight.Planets.Surface]:
            body.material_override.set_shader_parameter("enhanced",enabled)
        if body.has_node("Rings"):
            body.get_node("Rings").material_override.set_shader_parameter("enhanced",enabled)
    if not enabled:
        for body in _original_meshes.keys(): _smooth_body(body,false)
    elif unified_rendering_active:
        _update_unified_meshes()

func _set_detail(enabled: bool) -> void:
    belt_sky.set_detail(enabled)
    belt_field.detailed = enabled
    kuiper_sky.set_detail(enabled)
    kuiper_field.detailed = enabled
    for body in unified_meshes.values() + [planet] + moons:
        PlanetLight.set_detail(body,enabled)
    if solar != null:
        for body in solar.bodies:
            PlanetLight.set_detail(body,enabled)

func sunlit_view() -> void:
    if not dated or travel.is_traveling() or not watching:
        return
    var keep_pause := paused
    frame_observation(selected_destination_id,day)
    paused = keep_pause

func search() -> void:
    if dated:
        return
    report = Scout.run(day)
    ui.show_report(report, Scout.save(report))

func observe() -> void:
    if dated:
        toggle_observatory()
        return
    # O, Home and ATLAS replays all restore the Jupiter-local scene.
    if travel.is_traveling():
        travel.cancel()
    unified_rendering_active = false
    _set_unified_mesh_visibility(false)
    if navigation.mode == NavigationController.Mode.FREE:
        navigation.exit_free()
    watching = true
    camera.set_orthogonal(4.25, 0.01, 350)
    camera.position = Vector3(0,0,40)
    camera.rotation = Vector3.ZERO
    navigation.configure_frame(camera, System.RADIUS_KM, camera.position,
        simulation.position_of("jupiter"), _unified_navigation_bodies())
    navigation.set_target_body(Catalog.ids().find("jupiter"))
    _sync_jovian_view()

func enter_flight() -> void:
    if not watching:
        return
    if travel.is_traveling():
        travel.cancel()
    if not unified_rendering_active:
        _prepare_perspective()
    navigation.enter_free()
    watching = false

func _prepare_perspective() -> void:
    _observer_pose = camera.transform
    _observer_zoom = camera.size
    # The observer camera is orthographic and currently looks at Jupiter's
    # origin. Convert its apparent framing to a perspective distance before
    # changing projection; preserving the old 40-radius position made Jupiter
    # appear as a tiny dot after pressing F.
    var viewport_size := camera.get_viewport().get_visible_rect().size
    var aspect: float = viewport_size.x / maxf(viewport_size.y, 1.0)
    var view_direction := -camera.global_transform.basis.z
    var perspective_distance := navigation.perspective_distance_for_orthographic(
        camera.size, 56.0, aspect)
    # A tight observer zoom must never place the perspective eye inside Jupiter.
    camera.position = planet.position - view_direction * maxf(1.02, perspective_distance)
    camera.set_perspective(56, 0.003, 350)
    navigation.sync_from_camera()
    navigation.set_target_body(Catalog.ids().find("jupiter"))
    replay = {}

func exit_flight() -> void:
    navigation.exit_free()
    watching = true
    if unified_rendering_active:
        if travel.is_traveling():
            travel.cancel()
        return
    # F restores the observer the pilot left. O explicitly resets to +Z.
    camera.set_orthogonal(_observer_zoom, 0.01, 350)
    camera.transform = _observer_pose
    navigation.sync_from_camera()

func toggle_view() -> void:
    if earth_mode:
        solar.toggle_free_flight()
        return
    if watching:
        enter_flight()
    else:
        exit_flight()

func focus(index: int) -> void:
    # Keep the original deterministic ATLAS close-up API for regression
    # fixtures and scripted callers.  The visible destination buttons use
    # travel_focus() below so user navigation remains cinematic.
    var ids := ["jupiter", "io", "europa", "ganymede", "callisto"]
    if index < 0 or index >= ids.size():
        return
    if index == 0:
        observe()
        paused = true
        return
    var moon_index: int = index - 1
    observe()
    paused = true
    camera.position = moons[moon_index].position

func travel_focus(index: int) -> void:
    var ids := ["jupiter", "io", "europa", "ganymede", "callisto"]
    if index < 0 or index >= ids.size():
        return
    select_destination(ids[index])
    travel_to_selected()

func jump(index: int) -> void:
    if dated or index >= report.events.size():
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
    if dated:
        frame_observation("earth",0.0)
        return
    replay = {}
    day = 0.0
    rate = 1
    paused = false
    observe()
    update_bodies()
    search()

func toggle_pause() -> void:
    if dated and day >= 1.0:
        # Replay the available day in the same reference frame.
        day = 0.0
        paused = false
        update_bodies()
        return
    paused = not paused
    if not paused and not replay.is_empty() and day >= replay.end:
        replay = {}

func change_rate(steps: int) -> void:
    rate = clampi(rate + steps, 0, SPEEDS.size()-1)

func update_bodies() -> void:
    # Move the eye and rendering origin together with Jupiter in local mode,
    # or with the last arrival. Manual velocity is relative to that body.
    # A new trip, system change or O switches out of this frame.
    var anchor := "jupiter"
    if unified_rendering_active:
        anchor = travel.destination_id if travel.progress >= 1.0 else ""
    var previous: Coordinates.Coordinate
    if not anchor.is_empty():
        previous = simulation.position_of(anchor)
    if dated:
        simulation.time_seconds = day * Simulation.SECONDS_PER_DAY
        ephemeris.apply(simulation,day)
        simulation.context.requested_unix_seconds = simulation.observation_unix_seconds()
    else:
        simulation.set_time(day * Simulation.SECONDS_PER_DAY)
    if navigation.camera == camera:
        if not anchor.is_empty():
            var shift: Coordinates.Coordinate = simulation.position_of(anchor).subtract(previous)
            navigation.position_km = navigation.position_km.add(shift)
            navigation.render_origin_km = navigation.render_origin_km.add(shift)
        navigation.update_bodies(_unified_navigation_bodies())
    if not unified_rendering_active:
        _sync_jovian_view()
    elif not travel.is_traveling() and watching:
        _update_unified_meshes()

func _sync_jovian_view() -> void:
    # The sandbox retains its illustrative light and transit geometry.
    var light_dir := Vector3(-0.36,0.23,0.90).normalized()*778500000.0
    PlanetLight.illuminate(planet,"jupiter",day,light_dir,[])
    for moon in moons:
        PlanetLight.illuminate(moon,moon.name.to_lower(),day,light_dir,[])
    planet.rotation.y = fmod(day * TAU / 0.41354, TAU)
    for i in moons.size():
        moons[i].position = System.position_at(i, day)

func toggle_system() -> void:
    if dated:
        toggle_observatory()
    if travel.is_traveling():
        travel.cancel()
    travel_hud.refresh()
    unified_rendering_active = false
    earth_mode = not earth_mode
    replay = {}
    if solar == null:
        solar = SolarView.new()
        add_child(solar)
        solar.setup(self,layer)
        _set_detail(navigation_settings.effective_detail())
    sun.visible = not earth_mode
    ui.visible = not earth_mode
    solar.visible = earth_mode
    solar.panel.visible = earth_mode
    _set_unified_mesh_visibility(false)
    navigation_hud.visible = true
    solar.stop_day = -1
    if earth_mode:
        # Refresh the orbit pose before handing this camera to free flight.
        solar.sync()
        solar.configure_navigation()
        solar.camera.current = true
        solar.sync()
    else:
        camera.current = true
        observe()
        update_bodies()
        search()

func _benchmark_mode() -> bool:
    return false

func _process(delta: float) -> void:
    navigation_settings.monitor(directory.visible or system_map.visible or atlas_console.visible or ui.solar_image.visible)
    if navigation_hud.diagnostics_visible:
        navigation_hud.graphics_text = navigation_settings.quality_text()
    if directory.visible or system_map.visible or atlas_console.visible:
        return
    if earth_mode:
        solar.tick(delta)
        navigation_hud.refresh()
        return
    var plan = atlas_console.pilot.control
    var clock_advanced: bool = not paused and plan.search == null and not (plan.active and (navigation_settings.visible or ui.solar_image.visible))
    if clock_advanced:
        day += SPEEDS[rate] * delta
        if dated and day >= 1.0:
            day = 1.0
            paused = true
        if not replay.is_empty() and day >= replay.end:
            day = replay.end
            paused = true
        update_bodies()
    if travel.is_traveling():
        travel.tick(delta)
        # Even with time paused, X and F need current proximity at handoff.
        navigation.update_bodies(_unified_navigation_bodies())
        if not travel.is_traveling():
            navigation.select_context_speed()
    elif navigation.mode == NavigationController.Mode.FREE:
        var move := Vector3(
            int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
            int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
            int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
        if not navigation_settings.visible:
            navigation.tick(delta, move)
        if unified_rendering_active and (clock_advanced or navigation.last_displacement_km > 0.0):
            _update_unified_meshes()
    if unified_rendering_active:
        _refresh_belt()
    fly_speed = navigation.current_speed_km_s / System.RADIUS_KM
    ui.refresh()
    navigation_hud.visible = ui.visible and not travel.is_traveling() and not ui.solar_image.visible
    navigation_hud.refresh()
    travel_hud.refresh()
    travel_hud.visible = ui.visible and travel.is_traveling()

func _unhandled_input(event: InputEvent) -> void:
    if directory.visible or system_map.visible or atlas_console.visible:
        return
    if dated and event is InputEventKey and event.pressed and not event.echo and atlas_console.pilot.control.active:
        if event.keycode in [KEY_X,KEY_F,KEY_O,KEY_HOME,KEY_N,KEY_T,KEY_G,KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E]:
            atlas_console.pilot.control.stop(atlas_console.pilot)
    if dated and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SLASH:
        atlas_console.open()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
        system_map.open()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
        directory.open()
        return
    if navigation_settings.visible:
        if event is InputEventKey and event.pressed and not event.echo:
            if event.keycode in [KEY_ESCAPE, KEY_F4]:
                navigation_settings.toggle_panel()
            elif event.keycode == KEY_X and travel.is_traveling():
                travel.handle_event(event)
        return
    if not earth_mode and event is InputEventKey and event.pressed and not event.echo:
        if event.keycode in [KEY_X,KEY_F,KEY_O,KEY_T] and atlas_console.pilot.touring:
            atlas_console.pilot.interrupt()
        if event.keycode == KEY_K and dated and not ui.solar_image.visible:
            ui.toggle_stars()
            return
        if event.keycode == KEY_L and not ui.solar_image.visible and can_orbit_arrival() and not travel.is_traveling():
            _belt_view()
            return
        if event.keycode == KEY_V and dated and not ui.solar_image.visible:
            sunlit_view()
            return
        if event.keycode == KEY_N:
            toggle_observatory()
            return
        if ui.solar_image.visible and event.keycode == KEY_ESCAPE:
            ui.toggle_image()
            return
    if not earth_mode and ui.solar_image.visible:
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
        toggle_system()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
        navigation_hud.toggle_diagnostics()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
        navigation_settings.sync_speed()
        navigation_settings.toggle_panel()
        return
    if earth_mode:
        solar.handle(event)
        return
    if travel.is_traveling():
        if event is InputEventMouse:
            return
        if travel.handle_event(event):
            watching = navigation.mode != NavigationController.Mode.FREE
            return
    if watching and unified_rendering_active and event is InputEventMouse:
        if can_orbit_arrival() and _adjust_arrival_view(event):
            return
        if event is InputEventMouseMotion:
            return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
        travel_to_selected()
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
            and event.double_click:
        travel_to_selected()
        return
    if navigation.mode == NavigationController.Mode.FREE and navigation.handle_event(event):
        return
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        if watching:
            _orbit_around(planet, event.relative)
            return
        navigation.look(event.relative)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            var factor := navigation.zoom_factor(event,0.8)
            if watching and not unified_rendering_active:
                camera.size = clampf(camera.size * factor, 0.2, 65.0)

    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: toggle_pause()
            KEY_F: toggle_view()
            KEY_O: observe()
            KEY_R: search()
            KEY_H: ui.visible = not ui.visible; navigation_hud.visible = ui.visible
            KEY_HOME: home()
            KEY_BRACKETLEFT: change_rate(-1)
            KEY_BRACKETRIGHT: change_rate(1)
            KEY_1, KEY_2, KEY_3: jump(event.keycode - KEY_1)
            KEY_P: play_event()
            KEY_ESCAPE:
                ui.visible = true
                navigation_hud.visible = not travel.is_traveling()
                if not dated:
                    observe()

func can_orbit_arrival() -> bool:
    if not unified_rendering_active or travel.progress < 1.0 or not watching:
        return false
    # A free-flight pilot may have deliberately aimed away. Hold that view
    # instead of snapping to a different look direction on the next wheel tick.
    var body: MeshInstance3D = unified_meshes[travel.destination_id]
    var offset := camera.position - body.position
    return offset.normalized().dot(camera.basis.z) > 0.999999 and \
        offset.length() >= 1.099 * body.scale.x and offset.length() <= 30.001 * body.scale.x

# Keep the planet framed but put the ecliptic just above its limb. Beyond
# the main belt the observer has to look inward to see it at all.
func _belt_view() -> void:
    var body: MeshInstance3D = unified_meshes[travel.destination_id]
    var center: Vector3 = simulation.position_of(travel.destination_id).to_vector3()
    var radial := center.normalized() if center.length()>0.0 else Vector3.BACK
    if center.length()<3.5*belt_sky.AU:
        radial = -radial.rotated(Vector3.UP,1.15)
    else:
        var yaw := clampf(2.22*belt_sky.AU/center.length(),0.12,0.48)
        radial = radial.rotated(Vector3.UP,yaw)
    radial = (radial+Vector3.UP*0.20).normalized()
    var range_radii := 13.0 if travel.destination_id=="saturn" else 7.0
    camera.position = body.position + radial * body.scale.x * range_radii
    camera.look_at(body.position,Vector3.UP)
    navigation.sync_from_camera()
    _update_unified_meshes()

# Keep the distance and choose the shortest turn to the requested phase angle.
func orbit_from_reference(reference: String, degrees: float) -> bool:
    if not dated or not can_orbit_arrival() or travel.is_traveling(): return false
    if not is_finite(degrees) or degrees < 0.0 or degrees > 180.0: return false
    var subject := selected_destination_id
    var body: MeshInstance3D = unified_meshes[subject]
    var offset := camera.position - body.position
    var radial := offset.normalized()
    var axis := radial
    if reference != "camera":
        if reference == subject or (reference != "sun" and not ephemeris.series.has(reference)): return false
        axis = simulation.position_of(reference).subtract(simulation.position_of(subject)).to_vector3().normalized()
    if not axis.is_finite() or axis.is_zero_approx(): return false
    var tangent := radial - axis * radial.dot(axis)
    if tangent.length_squared() < 0.000001:
        tangent = (Vector3.UP if absf(axis.y) < 0.99 else Vector3.RIGHT).cross(axis)
    var angle := deg_to_rad(degrees)
    var direction := (axis*cos(angle) + tangent.normalized()*sin(angle)).normalized()
    var up := Vector3.UP if absf(direction.y) < 0.9999 else Vector3.RIGHT
    var prior := camera.transform
    camera.position = body.position + direction * offset.length()
    camera.look_at(body.position,up)
    if not camera.transform.is_finite() or not can_orbit_arrival():
        camera.transform = prior
        return false
    navigation.sync_from_camera()
    _update_unified_meshes()
    return true

func _orbit_around(body: MeshInstance3D, motion: Vector2) -> void:
    var offset := camera.position - body.position
    var yaw := atan2(offset.x, offset.z) - motion.x * navigation.mouse_sensitivity * 2.0
    var pitch := clampf(asin(clampf(offset.normalized().y, -1.0, 1.0)) + motion.y * navigation.mouse_sensitivity * 2.0, -1.55, 1.55)
    var radial := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
    camera.position = body.position + radial * offset.length()
    camera.look_at(body.position, Vector3.UP)
    navigation.sync_from_camera()
    if unified_rendering_active and paused:
        _update_unified_meshes()

func _adjust_arrival_view(event: InputEventMouse) -> bool:
    var body: MeshInstance3D = unified_meshes[travel.destination_id]
    var offset := camera.position - body.position
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        _orbit_around(body, event.relative)
        return true
    if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
        var factor := navigation.zoom_factor(event,0.9)
        var radius := body.scale.x
        offset = offset.normalized() * clampf(offset.length() * factor, radius * 1.1, radius * 30.0)
    else:
        return false
    camera.position = body.position + offset
    camera.look_at(body.position, Vector3.UP)
    navigation.sync_from_camera()
    _update_unified_meshes()
    return true

func _refresh_belt() -> void:
    var jd := _flight_jd()
    belt_field.refresh(navigation,simulation,jd)
    belt_sky.refresh(navigation,jd,belt_field.strength,belt_field.reach)
    kuiper_field.refresh(navigation,simulation,jd)
    kuiper_sky.refresh(navigation,jd,kuiper_field.strength,kuiper_field.reach)

func _flight_jd() -> float:
    return 2440587.5 + simulation.observation_unix_seconds()/86400.0 if dated else 2461200.5 + day

func travel_to_selected() -> void:
    if earth_mode or travel.is_traveling() or not Catalog.BODIES.has(selected_destination_id):
        return
    if watching and not unified_rendering_active:
        _prepare_perspective()
    if not travel.begin(selected_destination_id):
        return
    watching = true
    if not travel.belt_zone.times.is_empty():
        belt_field.prepare(_flight_jd())
    navigation.set_target_body(Catalog.ids().find(selected_destination_id))
    unified_rendering_active = true
    _set_unified_mesh_visibility(true)
    _update_unified_meshes()

func select_destination(body_id: String) -> void:
    if Catalog.BODIES.has(body_id):
        selected_destination_id = body_id

func travel_destination(body_id: String) -> void:
    if travel.is_traveling():
        return
    if ui.solar_image.visible:
        ui.toggle_image()
    select_destination(body_id)
    travel_to_selected()

func _travel_target(body_id: String) -> Dictionary:
    if not Catalog.BODIES.has(body_id):
        return {}
    var body: Dictionary = Catalog.get_body(body_id)
    var physical: Dictionary = body.get("physical", {})
    var result: Dictionary = {
        "id": body_id,
        "name": body.get("name", body_id),
        "position_km": simulation.position_of(body_id),
        "radius_km": float(physical.get("radius_km", 1.0))}
    if body_id in PlanetLight.Planets.HAZE or body_id in Catalog.Moons.FLIGHTS \
            or body.get("classification") in ["dwarf_planet", "asteroid"]:
        var light: Vector3 = -result.position_km.to_vector3().normalized()
        result.arrival_axis = PlanetLight.Planets.arrival_axis(body_id,light)
    # Account for the perspective silhouette above the time bar. Only the
    # arrival range changes. Leave manual zoom and the sandbox untouched.
    if dated:
        result.framing_scale = 1.08
    if body_id == "saturn":
        result.framing_scale = 1.88
    return result

func _unified_navigation_bodies() -> Array[Dictionary]:
    # Navigation only needs catalog metadata and current coordinates. Compute
    # cinematic approach angles separately for the selected destination.
    if _body_records.is_empty():
        for id in Catalog.ids():
            var body: Dictionary = Catalog.get_body(id)
            _body_records.append({"id":id,"name":body.name,"radius_km":body.physical.radius_km})
    for record in _body_records:
        record.position_km = simulation.positions[record.id]
    return _body_records

func _create_unified_meshes() -> void:
    for body_id in Catalog.ids():
        var id: String = str(body_id)
        var body: MeshInstance3D = MeshInstance3D.new()
        body.name = "Unified_" + id
        var sphere := SphereMesh.new()
        sphere.radius = 1.0
        sphere.height = 2.0
        sphere.radial_segments = 96 if id in ["sun", "earth", "jupiter", "saturn"] else 64
        sphere.rings = 48 if id in ["sun", "earth", "jupiter", "saturn"] else 32
        var material := StandardMaterial3D.new()
        var texture_path: String = str(Catalog.get_body(id).get("rendering", {}).get("texture", ""))
        if texture_path != "":
            material.albedo_texture = load(texture_path)
        if id == "sun":
            material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.roughness = 1.0
        material.metallic_specular = 0.0
        sphere.material = material
        body.mesh = sphere
        body.visible = false
        add_child(body)
        PlanetLight.setup(body,id)
        var model: String = Catalog.get_body(id).rendering.get("model","")
        if not model.is_empty():
            body.mesh = load(model)
        unified_meshes[id] = body

func _set_unified_mesh_visibility(enabled: bool) -> void:
    if not enabled and belt_field.is_inside_tree():
        belt_field.clear_view()
        belt_sky.hide()
        kuiper_field.clear_view()
        kuiper_sky.hide()
    for body in unified_meshes.values():
        body.visible = enabled
    planet.visible = not enabled and not earth_mode
    for moon in moons:
        moon.visible = not enabled and not earth_mode

func _update_unified_meshes() -> void:
    var closest_surface := INF
    active_mesh_count = 0
    # Subpixel bodies still participate in navigation, orbits and eclipses.
    # Use full viewport resolution and include rings and the outer corona.
    var focal_px := get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(camera.fov)*0.5))
    for record in _body_records:
        var id: String = record.id
        var mesh: MeshInstance3D = unified_meshes[id]
        mesh.position = navigation.coordinate_to_scene(simulation.positions[id])
        var radius: float = record.radius_km / navigation.render_scale_km
        var distance := camera.position.distance_to(mesh.position)
        closest_surface = minf(closest_surface, maxf(distance-radius,0.0))
        var extent := 2.34 if id == "saturn" else (1.63 if id == "sun" else 1.03)
        var show_body := id == selected_destination_id or radius * extent * focal_px >= 0.15 * distance
        if mesh.visible != show_body:
            mesh.visible = show_body
        if show_body:
            if _enhanced:
                var nearby := radius * focal_px >= 60.0 * distance
                _smooth_body(mesh,nearby)
                if id == "earth": _smooth_body(mesh.get_node("Atmosphere"),nearby)
            active_mesh_count += 1
            if id == "sun" and mesh.has_node("Plasma"):
                mesh.get_node("Plasma").visible = _weather.enabled and radius * focal_px >= 36.0 * distance
            PlanetLight.update(mesh,id,day,simulation)
            var body: Dictionary = Catalog.get_body(id)
            var shape_values: Array = body.get("rendering", {}).get("shape_scale", [1.0, 1.0, 1.0])
            var shape := Vector3(float(shape_values[0]), float(shape_values[1]), float(shape_values[2]))
            mesh.scale = shape * radius
    # A system-wide far plane becomes infinite at moon scale on float32
    # projections. Keep a local depth range even when the Sun is far away.
    # During a long flight the destination is at most 20 render units away.
    # Let the near plane contract beside the departure body and expand in space.
    var near_z := clampf(0.05 * closest_surface, 0.000001, maxf(0.003, 0.001 * closest_surface))
    # At a small moon the parent can be thousands of moon radii away.
    # Expand both planes together to preserve the finite projection ratio.
    if selected_destination_id in Catalog.Moons.FLIGHTS and can_orbit_arrival() and not travel.is_traveling():
        var parent_id: String = Catalog.get_body(selected_destination_id).parent_id
        var parent: MeshInstance3D = unified_meshes[parent_id]
        var reach := camera.position.distance_to(parent.position) + 2.4 * parent.scale.x
        near_z = maxf(near_z,minf(closest_surface * 0.3,reach * 1.15 / 500000.0))
    var far_z := near_z * 500000.0
    if camera.near != near_z or camera.far != far_z:
        camera.set_perspective(camera.fov, near_z, far_z)

func _update_travel_render_frame(position: Coordinates.Coordinate,
        target: Coordinates.Coordinate, radius_km: float) -> void:
    var distance: float = position.subtract(target).length()
    var scale: float = maxf(radius_km / 0.85, distance / 20.0)
    navigation.set_render_frame(position, scale)
    _update_unified_meshes()

func toggle_observatory() -> void:
    if earth_mode or ephemeris.series.is_empty():
        return
    ui.solar_image.visible = false
    atlas_console.clear_context()
    _clear_eclipse_return()
    if dated:
        dated = false
        day = previous_state.day
        rate = previous_state.rate
        paused = previous_state.paused
        selected_destination_id = previous_state.destination
        replay = previous_state.replay
        simulation.set_observation_context(previous_state.context)
        simulation.set_time(day * Simulation.SECONDS_PER_DAY)
        observe()
        update_bodies()
    else:
        previous_state = {"day":day,"rate":rate,"paused":paused,"replay":replay,
            "destination":selected_destination_id, "context":simulation.context}
        var history := Observation.new()
        history.mode = Modes.Mode.HISTORICAL
        history.epoch_unix_seconds = Time.get_unix_time_from_datetime_string(ephemeris.date+"T00:00:00")
        history.requested_unix_seconds = history.epoch_unix_seconds
        history.epoch_label = "JPL Horizons / " + ephemeris.date
        history.offline_fallback = false
        simulation.set_observation_context(history)
        replay = {}
        dated = true
        ui.visible = true
        rate = 1
        frame_observation("earth",0.0)
    ui.show_mode()
    ui.refresh()

func view_shadow() -> void:
    if dated and not ephemeris.best.is_empty():
        frame_observation("jupiter",ephemeris.best.day)
        paused = true

func _clear_eclipse_return() -> void:
    eclipse_return_state = {}
    directory.has_eclipse_return = false
    directory.return_button.hide()

func frame_eclipse(id: String, epoch_day: float) -> void:
    if not dated or travel.is_traveling() or not Catalog.BODIES.has(id):
        return
    # Keep the local camera and the double-precision frame together. A new
    # approach to the same body would lose the user's orbit angle and zoom.
    eclipse_return_state = capture_view()
    directory.has_eclipse_return = true
    frame_observation(id,epoch_day)
    paused = true

func capture_view() -> Dictionary:
    return {
        "day":day, "destination":selected_destination_id, "paused":paused, "rate":rate,
        "pose":camera.transform, "origin":navigation.render_origin_km,
        "scale":navigation.render_scale_km, "eye":navigation.position_km,
        "free":not watching, "anchored":travel.progress >= 1.0,
        "captured":Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or
            (atlas_console.visible and atlas_console.mouse_mode == Input.MOUSE_MODE_CAPTURED)}

func return_from_eclipse() -> void:
    if not dated or eclipse_return_state.is_empty():
        return
    var saved := eclipse_return_state
    _clear_eclipse_return()
    restore_view(saved)

func restore_view(saved: Dictionary) -> void:
    frame_observation(saved.destination,saved.day)
    paused = saved.paused
    rate = saved.rate
    if not saved.anchored:
        travel.cancel()
    navigation.set_render_frame(saved.origin,saved.scale)
    navigation.position_km = saved.eye
    camera.transform = saved.pose
    navigation.update_bodies(_unified_navigation_bodies())
    navigation.select_context_speed()
    if saved.free:
        enter_flight()
        if not saved.captured:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    navigation.stop()
    _update_unified_meshes()
    ui.refresh()

func frame_observation(id: String, epoch_day: float) -> void:
    belt_field.clear_view()
    kuiper_field.clear_view()
    # A discrete epoch change needs a new local frame. Normal destination
    # buttons still use continuous camera travel within that epoch.
    travel.cancel()
    navigation.exit_free()
    if ui.solar_image.visible:
        ui.toggle_image()
    day = clampf(epoch_day,0.0,1.0)
    paused = false
    simulation.time_seconds = day * Simulation.SECONDS_PER_DAY
    ephemeris.apply(simulation,day)
    var center: Coordinates.Coordinate = simulation.position_of(id)
    var radius: float = Catalog.get_body(id).physical.radius_km
    var light_dir := Vector3.BACK if id == "sun" else -center.to_vector3().normalized()
    var angle := 1.08 if id == "earth" else (0.29 if id == "jupiter" else 0.65)
    var normal := light_dir.rotated(Vector3.UP, angle)
    camera.set_perspective(56.0,0.003,350.0)
    var target := _travel_target(id)
    normal = target.get("arrival_axis",normal)
    camera.position = normal * travel.arrival_distance_for_radius(1.0,56.0) * float(target.get("framing_scale",1.0))
    camera.look_at(Vector3.ZERO,Vector3.UP)
    navigation.configure_frame(camera,radius,camera.position,center,_unified_navigation_bodies())
    unified_rendering_active = true
    watching = true
    travel_destination(id)
    travel.tick(travel.duration_seconds)
    navigation.update_bodies(_unified_navigation_bodies())
    navigation.select_context_speed()
    update_bodies()
    _refresh_belt()
