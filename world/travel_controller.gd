extends RefCounted
class_name AetherTravelController

const Coordinates = preload("res://world/precision.gd")
const Navigation = preload("res://world/navigation_controller.gd")

enum State { IDLE, TRAVELING }

var navigation: AetherNavigationController
var camera: Camera3D
var target_provider: Callable
var bodies_provider: Callable
var frame_provider: Callable
var belt_zone := preload("res://world/belt_zone.gd").new()
var state: State = State.IDLE
var destination_id := ""
var destination_name := ""
var elapsed_seconds: float = 0.0
var duration_seconds: float = 0.0
var remaining_distance_km: float = 0.0
var current_travel_speed_km_s: float = 0.0
var progress: float = 0.0
var estimated_arrival_seconds: float = 0.0
var minimum_duration_seconds: float = 2.0
var maximum_duration_seconds: float = 30.0
var duration_reference_distance_km: float = 384400.0
var duration_log_scale: float = 1.15
var arrival_vertical_fraction: float = 0.65
var collision_clearance_multiplier: float = 2.5
var _start_position: Coordinates.Coordinate
var _previous_position: Coordinates.Coordinate
var _start_rotation: Quaternion
var _launch_body := ""
var _launch_offset: Coordinates.Coordinate
var _launch_range: float
var _arrival_range: float
var _arrival_axis := Vector3.ZERO
var _yaw_change := 0.0
var _travel_span: float
var _initial_look: Quaternion
var _detour: Coordinates.Coordinate
var _destination_radius_km: float = 0.0

func configure(target_navigation: AetherNavigationController, target_camera: Camera3D,
        target_lookup: Callable, body_lookup: Callable, render_frame_lookup: Callable = Callable()) -> void:
    navigation = target_navigation
    camera = target_camera
    target_provider = target_lookup
    bodies_provider = body_lookup
    frame_provider = render_frame_lookup

func is_traveling() -> bool:
    return state == State.TRAVELING

func begin(target_id: String) -> bool:
    if navigation == null or camera == null or not target_provider.is_valid():
        return false
    var target: Dictionary = target_provider.call(target_id)
    var target_position: Coordinates.Coordinate = target.get("position_km")
    if target.is_empty() or target_position == null:
        return false
    destination_id = target_id
    destination_name = str(target.get("name", target_id))
    _destination_radius_km = float(target.get("radius_km", 1.0))
    _start_position = Coordinates.Coordinate.new(navigation.position_km.x,
        navigation.position_km.y, navigation.position_km.z)
    _previous_position = Coordinates.Coordinate.new(_start_position.x,
        _start_position.y, _start_position.z)
    _start_rotation = camera.quaternion
    var initial_distance: float = _start_position.subtract(target_position).length()
    _travel_span = initial_distance
    remaining_distance_km = initial_distance
    current_travel_speed_km_s = 0.0
    _initial_look = _look_at_body(_start_position, target_position)
    _arrival_range = arrival_distance_for_radius(_destination_radius_km, camera.fov)
    _arrival_range *= float(target.get("framing_scale",1.0))
    _arrival_axis = target.get("arrival_axis",Vector3.ZERO)
    var start_dir := _start_position.subtract(target_position).to_vector3()
    _yaw_change = angle_difference(atan2(start_dir.x,start_dir.z),atan2(_arrival_axis.x,_arrival_axis.z))
    _launch_range = maxf(initial_distance, 1.0)
    _launch_body = ""
    # Depart with the current body, so its own orbit cannot sweep through us.
    if bodies_provider.is_valid():
        for body in bodies_provider.call():
            var center: Coordinates.Coordinate = body.get("position_km")
            if center == null:
                continue
            var offset := _start_position.subtract(center)
            var distance := offset.length()
            if distance <= _launch_range:
                _launch_range = maxf(distance, 1.0)
                _launch_offset = offset
                _launch_body = str(body.get("id", ""))
    _detour = _route_offset(_start_position, _arrival_position(target_position))
    duration_seconds = duration_for_distance(initial_distance)
    var end := _arrival_position(target_position)
    duration_seconds = belt_zone.plan(_start_position,end,_route_point.bind(target_position,end),
        duration_seconds,maximum_duration_seconds)
    elapsed_seconds = 0.0
    progress = 0.0
    estimated_arrival_seconds = duration_seconds
    # Automatic travel never owns mouse look, even when launched from flight.
    navigation.exit_free()
    state = State.TRAVELING
    return true

func cancel() -> void:
    if navigation != null:
        navigation.velocity_km_s = Vector3.ZERO
        navigation.current_speed_km_s = 0.0
        navigation.last_displacement_km = 0.0
    current_travel_speed_km_s = 0.0
    state = State.IDLE
    progress = 0.0
    destination_id = ""
    destination_name = ""

func handle_event(event: InputEvent) -> bool:
    if not is_traveling():
        return false
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_X:
            cancel()
            if navigation != null:
                navigation.stop()
            return true
        if event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]:
            cancel()
            navigation.enter_free()
            return true
    return false

func tick(delta: float) -> void:
    if not is_traveling() or delta <= 0.0:
        return
    var target: Dictionary = target_provider.call(destination_id)
    var target_position: Coordinates.Coordinate = target.get("position_km")
    if target_position == null:
        cancel()
        return
    elapsed_seconds += delta
    progress = clampf(elapsed_seconds / maxf(duration_seconds, 0.001), 0.0, 1.0)
    estimated_arrival_seconds = maxf(0.0, duration_seconds - elapsed_seconds)
    if not _launch_body.is_empty():
        var source: Dictionary = target_provider.call(_launch_body)
        var origin: Coordinates.Coordinate = source.get("position_km")
        if origin != null:
            _start_position = origin.add(_launch_offset)
    var arrival_position: Coordinates.Coordinate = _arrival_position(target_position)
    var phase := belt_zone.path_time(progress)
    var position := _route_point(phase,target_position,arrival_position)
    var previous: Coordinates.Coordinate = _previous_position
    navigation.position_km = position
    if frame_provider.is_valid():
        frame_provider.call(position, target_position, _destination_radius_km)
    navigation.sync_to_camera()
    _orient_camera(target_position, phase)
    var displacement: Coordinates.Coordinate = position.subtract(previous)
    current_travel_speed_km_s = displacement.length() / delta
    remaining_distance_km = position.subtract(target_position).length()
    navigation.velocity_km_s = Vector3(displacement.x / delta, displacement.y / delta,
        displacement.z / delta)
    navigation.current_speed_km_s = current_travel_speed_km_s
    navigation.last_displacement_km = displacement.length()
    navigation.last_frame_fps = 1.0 / delta
    _previous_position = Coordinates.Coordinate.new(position.x, position.y, position.z)
    if progress >= 1.0:
        navigation.velocity_km_s = Vector3.ZERO
        navigation.current_speed_km_s = 0.0
        navigation.last_displacement_km = 0.0
        navigation.sync_to_camera()
        remaining_distance_km = position.subtract(target_position).length()
        current_travel_speed_km_s = 0.0
        state = State.IDLE

func _route_point(phase: float, target_position: Coordinates.Coordinate,
        arrival_position: Coordinates.Coordinate) -> Coordinates.Coordinate:
    var control := Coordinates.Coordinate.new(
        (_start_position.x + arrival_position.x) * 0.5,
        (_start_position.y + arrival_position.y) * 0.5,
        (_start_position.z + arrival_position.z) * 0.5).add(_detour)
    var position := _quadratic(_start_position, control, arrival_position, _path_fraction(phase))
    # Turn around the target at constant range for this frame. A straight
    # line to a sunlit viewpoint can pass through the planet from behind.
    if _arrival_axis != Vector3.ZERO and phase > 0.5:
        var offset := position.subtract(target_position)
        var dir := offset.to_vector3().normalized()
        var weight := _smoothstep(2.0 * phase - 1.0)
        var yaw := atan2(dir.x,dir.z)
        var turn := angle_difference(yaw,atan2(_arrival_axis.x,_arrival_axis.z))
        turn += TAU * roundf((_yaw_change - turn) / TAU)
        yaw += turn * weight
        var pitch := lerpf(asin(clampf(dir.y,-1.0,1.0)),asin(_arrival_axis.y),weight)
        var radius := offset.length()
        position = target_position.add(Coordinates.Coordinate.new(
            sin(yaw)*cos(pitch)*radius,sin(pitch)*radius,cos(yaw)*cos(pitch)*radius))
    return position

func _path_fraction(time: float) -> float:
    # Interpolate the log ratio of distance from departure to distance left.
    # This gives both close-ups time on screen, even across hundreds of millions of km.
    if time >= 1.0:
        return 1.0
    var t := _smoothstep(time)
    var span := maxf(_travel_span, 1.0)
    var a := minf(_launch_range, span) / span
    var b := minf(_arrival_range, span) / span
    var ratio := exp(lerpf(log(a / (1.0 + b)), log((1.0 + a) / b), t))
    return clampf((ratio * (1.0 + b) - a) / (1.0 + ratio), 0.0, 1.0)

func duration_for_distance(distance_km: float) -> float:
    var ratio: float = maxf(distance_km, 1.0) / maxf(duration_reference_distance_km, 1.0)
    return clampf(4.0 + log(ratio) / log(10.0) * duration_log_scale,
        minimum_duration_seconds, maximum_duration_seconds)

func arrival_distance_for_radius(radius_km: float, vertical_fov_degrees: float) -> float:
    var half_fov: float = deg_to_rad(vertical_fov_degrees) * 0.5
    return maxf(radius_km * 1.15,
        radius_km / maxf(arrival_vertical_fraction * tan(half_fov), 0.001))

func _arrival_position(target_position: Coordinates.Coordinate) -> Coordinates.Coordinate:
    var away := target_position.subtract(_start_position)
    if away.length() <= 0.0:
        var forward := -Basis(_start_rotation).z
        away = Coordinates.Coordinate.new(forward.x, forward.y, forward.z)
    var direction := Vector3(away.x, away.y, away.z).normalized()
    var distance := _arrival_range
    return Coordinates.Coordinate.new(target_position.x - direction.x * distance,
        target_position.y - direction.y * distance, target_position.z - direction.z * distance)

func _route_offset(start: Coordinates.Coordinate, finish: Coordinates.Coordinate) -> Coordinates.Coordinate:
    # Plan the bend once. Re-selecting the obstacle every frame can snap the path.
    var control := Coordinates.Coordinate.new()
    if not bodies_provider.is_valid():
        return control
    var segment := finish.subtract(start)
    var segment_length_squared: float = segment.x * segment.x + segment.y * segment.y + segment.z * segment.z
    if segment_length_squared <= 0.0:
        return control
    for body in bodies_provider.call():
        var body_position: Coordinates.Coordinate = body.get("position_km")
        var body_id: String = str(body.get("id", ""))
        if body_position == null or body_id == destination_id:
            continue
        var offset := body_position.subtract(start)
        var projection: float = clampf((offset.x * segment.x + offset.y * segment.y + offset.z * segment.z) /
            segment_length_squared, 0.0, 1.0)
        var closest := Coordinates.Coordinate.new(start.x + segment.x * projection,
            start.y + segment.y * projection, start.z + segment.z * projection)
        var radius: float = float(body.get("radius_km", 0.0))
        var clearance := radius * collision_clearance_multiplier
        var gap := closest.subtract(body_position)
        if gap.length() < clearance and projection > 0.0 and projection < 1.0:
            var side := gap.to_vector3().normalized()
            if gap.length() < radius * 0.01:
                var path := segment.to_vector3().normalized()
                side = path.cross(Vector3.UP if absf(path.y) < 0.99 else Vector3.RIGHT).normalized()
            var weight := 2.0 * projection * (1.0 - projection)
            var bend := minf(sqrt(segment_length_squared), (clearance - gap.length()) / weight)
            control = Coordinates.Coordinate.new(side.x * bend, side.y * bend, side.z * bend)
            break
    return control

func _look_at_body(eye: Coordinates.Coordinate, target: Coordinates.Coordinate) -> Quaternion:
    var direction := target.subtract(eye).to_vector3().normalized()
    if direction.is_zero_approx():
        return _start_rotation
    var up := Vector3.UP if absf(direction.y) < 0.999 else Vector3.BACK
    return Basis.looking_at(direction, up).get_rotation_quaternion()

func _orient_camera(target_position: Coordinates.Coordinate, amount: float) -> void:
    # Turn early, then track the target through the zoom. Keep the initial
    # turn direction fixed even if the moving target crosses the 180-degree line.
    var aim := _look_at_body(navigation.position_km, target_position)
    var turn_seconds := minf(duration_seconds * 0.65, maxf(2.0, duration_seconds * 0.36))
    var turn := _smoothstep(amount * duration_seconds / turn_seconds)
    var pan := _start_rotation.slerp(_initial_look, turn)
    var tracking := Quaternion.IDENTITY.slerp(aim * _initial_look.inverse(), turn)
    camera.quaternion = (tracking * pan).normalized()

func _quadratic(a: Coordinates.Coordinate, b: Coordinates.Coordinate,
        c: Coordinates.Coordinate, t: float) -> Coordinates.Coordinate:
    var one_minus: float = 1.0 - t
    return Coordinates.Coordinate.new(one_minus * one_minus * a.x + 2.0 * one_minus * t * b.x + t * t * c.x,
        one_minus * one_minus * a.y + 2.0 * one_minus * t * b.y + t * t * c.y,
        one_minus * one_minus * a.z + 2.0 * one_minus * t * b.z + t * t * c.z)

func _smoothstep(value: float) -> float:
    var t: float = clampf(value, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)
