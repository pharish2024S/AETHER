extends RefCounted
class_name AetherNavigationController

const Coordinates = preload("res://world/precision.gd")
const LIGHT_SPEED_KM_S := 299792.458
const MIN_SPEED_KM_S := 0.001
const MAX_SPEED_KM_S := LIGHT_SPEED_KM_S * 1000.0
const LATERAL_SPEED_FACTOR := 0.5
const VERTICAL_SPEED_FACTOR := 0.5
const MOVEMENT_ACCELERATION_SECONDS := 0.15
const MOVEMENT_DECELERATION_SECONDS := 0.12
const BOOST_MULTIPLIER := 10.0
const PRECISION_MULTIPLIER := 0.1

enum Mode { ORBIT, FREE }

var camera: Camera3D
var mode: int = Mode.ORBIT
var render_scale_km: float = 1.0
var position_km: Coordinates.Coordinate = Coordinates.Coordinate.new()
var render_origin_km: Coordinates.Coordinate = Coordinates.Coordinate.new()
var velocity_km_s := Vector3.ZERO
var selected_speed_km_s: float = 1.0
var current_speed_km_s: float = 0.0
var inertia_seconds: float = MOVEMENT_ACCELERATION_SECONDS
var deceleration_seconds: float = MOVEMENT_DECELERATION_SECONDS
var movement_speed_multiplier: float = 1.0
var lateral_speed_multiplier: float = LATERAL_SPEED_FACTOR
var vertical_speed_multiplier: float = VERTICAL_SPEED_FACTOR
var mouse_sensitivity: float = 0.0025
var scroll_sensitivity: float = 1.0
var boost_multiplier: float = BOOST_MULTIPLIER
var precision_multiplier: float = PRECISION_MULTIPLIER
var auto_speed_enabled := true
var manual_speed_override := false
var auto_brake_enabled := true
var auto_approach_seconds: float = 7.0
var auto_brake_seconds: float = 2.0
var target_body_index := 0
var last_displacement_km: float = 0.0
var last_frame_fps: float = 0.0
var nearest_name := "Unknown"
var nearest_surface_distance_km: float = INF
var target_name := "Unknown"
var target_center_distance_km: float = INF
var target_surface_distance_km: float = INF
var _bodies: Array[Dictionary] = []
var _movement_cancelled_until_release := false

func configure(target_camera: Camera3D, scale_km: float, scene_position: Vector3,
        body_data: Array[Dictionary]) -> void:
    camera = target_camera
    render_scale_km = maxf(scale_km, 1e-12)
    position_km = Coordinates.Coordinate.new(scene_position.x * render_scale_km,
        scene_position.y * render_scale_km, scene_position.z * render_scale_km)
    render_origin_km = Coordinates.Coordinate.new()
    velocity_km_s = Vector3.ZERO
    current_speed_km_s = 0.0
    _movement_cancelled_until_release = false
    _bodies = body_data
    target_body_index = 0
    _update_target_metrics()
    _update_nearest_body()

func configure_frame(target_camera: Camera3D, scale_km: float, scene_position: Vector3,
        origin_km: Coordinates.Coordinate, body_data: Array[Dictionary]) -> void:
    configure(target_camera, scale_km, scene_position, body_data)
    render_origin_km = Coordinates.Coordinate.new(origin_km.x, origin_km.y, origin_km.z)
    position_km = scene_to_coordinate(scene_position)
    _update_target_metrics()
    _update_nearest_body()

func update_bodies(body_data: Array[Dictionary]) -> void:
    _bodies = body_data
    _update_target_metrics()
    _update_nearest_body()

func set_target_body(index: int) -> void:
    if index < 0 or index >= _bodies.size():
        return
    target_body_index = index
    _update_target_metrics()
    if mode == Mode.FREE and auto_speed_enabled and not manual_speed_override:
        select_context_speed()

func select_context_speed() -> void:
    if not auto_speed_enabled or manual_speed_override:
        return
    var distance: float = maxf(target_surface_distance_km, 1.0)
    selected_speed_km_s = clampf(distance / maxf(auto_approach_seconds, 0.1),
        MIN_SPEED_KM_S, MAX_SPEED_KM_S)

func set_manual_speed(speed_km_s: float) -> void:
    selected_speed_km_s = clampf(speed_km_s, MIN_SPEED_KM_S, MAX_SPEED_KM_S)
    auto_speed_enabled = false
    manual_speed_override = true

func set_auto_speed_enabled(enabled: bool) -> void:
    auto_speed_enabled = enabled
    if enabled:
        manual_speed_override = false
        select_context_speed()

func apply_settings(settings: Dictionary) -> void:
    movement_speed_multiplier = maxf(float(settings.get("movement_speed_multiplier",
        movement_speed_multiplier)), 0.01)
    lateral_speed_multiplier = maxf(float(settings.get("lateral_speed_multiplier",
        lateral_speed_multiplier)), 0.0)
    vertical_speed_multiplier = maxf(float(settings.get("vertical_speed_multiplier",
        vertical_speed_multiplier)), 0.0)
    inertia_seconds = maxf(float(settings.get("acceleration_seconds", inertia_seconds)), 0.001)
    deceleration_seconds = maxf(float(settings.get("deceleration_seconds", deceleration_seconds)), 0.001)
    mouse_sensitivity = maxf(float(settings.get("mouse_sensitivity", mouse_sensitivity)), 0.00001)
    scroll_sensitivity = maxf(float(settings.get("scroll_sensitivity", scroll_sensitivity)), 0.01)

func update_body_position_scene(index: int, scene_position: Vector3) -> void:
    if index < 0 or index >= _bodies.size():
        return
    _bodies[index]["position_km"] = scene_to_coordinate(scene_position)
    if index == target_body_index:
        _update_target_metrics()
    _update_nearest_body()

func enter_free() -> void:
    if camera == null:
        return
    mode = Mode.FREE
    velocity_km_s = Vector3.ZERO
    current_speed_km_s = 0.0
    _movement_cancelled_until_release = false
    select_context_speed()
    last_displacement_km = 0.0
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func exit_free() -> void:
    mode = Mode.ORBIT
    velocity_km_s = Vector3.ZERO
    current_speed_km_s = 0.0
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_mode() -> void:
    if mode == Mode.FREE:
        exit_free()
    else:
        enter_free()

# Inverse of coordinate_to_scene(). Only the displacement is a Vector3.
# Keep the large heliocentric offset in double-precision scalars.
func scene_to_coordinate(local: Vector3) -> Coordinates.Coordinate:
    return Coordinates.Coordinate.new(
        render_origin_km.x + local.x * render_scale_km,
        render_origin_km.y + local.y * render_scale_km,
        render_origin_km.z + local.z * render_scale_km)

func sync_from_camera() -> void:
    if camera == null:
        return
    position_km = scene_to_coordinate(camera.position)
    _update_target_metrics()
    _update_nearest_body()

func sync_to_camera() -> void:
    if camera != null:
        camera.position = coordinate_to_scene(position_km)

func coordinate_to_scene(coordinate: Coordinates.Coordinate) -> Vector3:
    var local_position: Coordinates.Coordinate = coordinate.subtract(render_origin_km)
    return Vector3(local_position.x / render_scale_km, local_position.y / render_scale_km,
        local_position.z / render_scale_km)

func set_render_frame(origin: Coordinates.Coordinate, scale_km: float) -> void:
    render_origin_km = Coordinates.Coordinate.new(origin.x, origin.y, origin.z)
    render_scale_km = maxf(scale_km, 1e-12)
    sync_to_camera()

func tick(delta: float, movement: Vector3) -> void:
    if mode != Mode.FREE or camera == null or delta <= 0.0:
        return
    last_frame_fps = 1.0 / delta
    if _movement_cancelled_until_release:
        if movement.is_zero_approx():
            _movement_cancelled_until_release = false
        last_displacement_km = 0.0
        return

    var has_movement := not movement.is_zero_approx()
    if not has_movement and velocity_km_s == Vector3.ZERO:
        last_displacement_km = 0.0
        return
    # Forward/backward retain the selected speed. Strafe and vertical axes are
    # deliberately reduced, then the combined local vector is clamped so
    # diagonals can never exceed the selected speed.
    var local_movement := Vector3(
        movement.x * lateral_speed_multiplier,
        movement.y * vertical_speed_multiplier,
        movement.z)
    if local_movement.length_squared() > 1.0:
        local_movement = local_movement.normalized()
    var movement_scale: float = local_movement.length()
    var direction := Vector3.ZERO
    if not local_movement.is_zero_approx():
        direction = (camera.basis * local_movement).normalized()
    var multiplier: float = boost_multiplier if Input.is_key_pressed(KEY_SHIFT) else 1.0
    if Input.is_key_pressed(KEY_CTRL):
        multiplier *= precision_multiplier
    var target_speed: float = minf(selected_speed_km_s * movement_speed_multiplier * multiplier,
        MAX_SPEED_KM_S)
    if auto_brake_enabled and not movement.is_zero_approx() and _approaching_target(direction):
        target_speed = minf(target_speed, maxf(MIN_SPEED_KM_S,
            target_surface_distance_km / maxf(auto_brake_seconds, 0.1)))
    var target_velocity := direction * target_speed * movement_scale if has_movement else Vector3.ZERO
    var response_seconds: float = maxf(inertia_seconds, 0.001) / 3.0 if has_movement \
        else maxf(deceleration_seconds, 0.001) / 4.0
    var response: float = 1.0 - exp(-delta / response_seconds)
    # Integrate the exponential response over the whole frame. Using only
    # the final velocity overstates short taps, particularly at low FPS.
    var displacement := target_velocity * delta + (velocity_km_s - target_velocity) * (response_seconds * response)
    velocity_km_s = velocity_km_s.lerp(target_velocity, response)
    if not has_movement and velocity_km_s.length() <= maxf(MIN_SPEED_KM_S,
            selected_speed_km_s * 0.005):
        # Include the remaining sub-threshold coast exactly once.
        displacement += velocity_km_s * response_seconds
        velocity_km_s = Vector3.ZERO
    position_km.x += displacement.x
    position_km.y += displacement.y
    position_km.z += displacement.z
    current_speed_km_s = velocity_km_s.length()
    last_displacement_km = displacement.length()
    _update_target_metrics()
    _update_nearest_body()
    sync_to_camera()

func stop() -> void:
    velocity_km_s = Vector3.ZERO
    current_speed_km_s = 0.0
    last_displacement_km = 0.0
    _movement_cancelled_until_release = true

func adjust_speed(wheel_steps: float) -> void:
    if wheel_steps == 0:
        return
    selected_speed_km_s = clampf(selected_speed_km_s * pow(2.0,
        float(wheel_steps) * scroll_sensitivity),
        MIN_SPEED_KM_S, MAX_SPEED_KM_S)
    auto_speed_enabled = false
    manual_speed_override = true

func look(motion: Vector2) -> void:
    camera.rotation.y -= motion.x * mouse_sensitivity
    camera.rotation.x = clampf(camera.rotation.x - motion.y * mouse_sensitivity, -1.55, 1.55)

func wheel_amount(event: InputEventMouseButton) -> float:
    var amount := absf(event.factor) if event.factor != 0.0 else 1.0
    return amount if event.button_index == MOUSE_BUTTON_WHEEL_UP else -amount

func zoom_factor(event: InputEventMouseButton, step: float) -> float:
    return pow(step,wheel_amount(event) * scroll_sensitivity)

func handle_event(event: InputEvent) -> bool:
    if event is InputEventMouseMotion and mode == Mode.FREE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        look(event.relative)
        return true
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_RIGHT and mode == Mode.FREE:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            return true
        if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            adjust_speed(wheel_amount(event))
            return true
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_X:
            stop()
            return true
        if event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            return true
    return false

func _update_nearest_body() -> void:
    nearest_name = "Unknown"
    nearest_surface_distance_km = INF
    for body in _bodies:
        var body_position: Coordinates.Coordinate = body.get("position_km")
        if body_position == null:
            continue
        var radius: float = float(body.get("radius_km", 0.0))
        var dx := position_km.x - body_position.x
        var dy := position_km.y - body_position.y
        var dz := position_km.z - body_position.z
        var distance := sqrt(dx*dx + dy*dy + dz*dz)
        var surface_distance: float = maxf(0.0, distance - radius)
        if surface_distance < nearest_surface_distance_km:
            nearest_surface_distance_km = surface_distance
            nearest_name = str(body.get("name", "Unknown"))

func _update_target_metrics() -> void:
    if target_body_index < 0 or target_body_index >= _bodies.size():
        target_name = "Unknown"
        target_center_distance_km = INF
        target_surface_distance_km = INF
        return
    var body: Dictionary = _bodies[target_body_index]
    var body_position: Coordinates.Coordinate = body.get("position_km")
    if body_position == null:
        return
    var radius: float = float(body.get("radius_km", 0.0))
    target_name = str(body.get("name", "Unknown"))
    target_center_distance_km = position_km.subtract(body_position).length()
    target_surface_distance_km = maxf(0.0, target_center_distance_km - radius)

func _approaching_target(direction: Vector3) -> bool:
    if target_body_index < 0 or target_body_index >= _bodies.size():
        return false
    var body_position: Coordinates.Coordinate = _bodies[target_body_index].get("position_km")
    if body_position == null:
        return false
    var to_target: Coordinates.Coordinate = body_position.subtract(position_km)
    if to_target.length() <= 0.0:
        return false
    return direction.dot(Vector3(to_target.x, to_target.y, to_target.z).normalized()) > 0.05

func perspective_distance_for_orthographic(orthographic_height: float,
        vertical_fov_degrees: float, viewport_aspect: float) -> float:
    var aspect: float = maxf(viewport_aspect, 0.01)
    var vertical_fov: float = deg_to_rad(vertical_fov_degrees)
    var horizontal_fov: float = 2.0 * atan(tan(vertical_fov * 0.5) * aspect)
    var orthographic_width: float = orthographic_height * aspect
    var vertical_distance: float = orthographic_height / (2.0 * tan(vertical_fov * 0.5))
    var horizontal_distance: float = orthographic_width / (2.0 * tan(horizontal_fov * 0.5))
    return (vertical_distance + horizontal_distance) * 0.5

static func format_speed(speed_km_s: float) -> String:
    if speed_km_s >= LIGHT_SPEED_KM_S * 0.01:
        return "%.3fc" % (speed_km_s / LIGHT_SPEED_KM_S)
    if speed_km_s >= 1.0:
        return "%.2f km/s" % speed_km_s
    return "%.1f m/s" % (speed_km_s * 1000.0)

static func format_distance(distance_km: float) -> String:
    if not is_finite(distance_km):
        return "—"
    if distance_km >= 149597870.7:
        return "%.3f AU" % (distance_km / 149597870.7)
    return "%.1f km" % distance_km
