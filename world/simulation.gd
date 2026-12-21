extends RefCounted
class_name CelestialSimulation

const Catalog = preload("res://world/celestial_catalog.gd")
const Math = preload("res://world/orbital_math.gd")
const Coordinates = preload("res://world/precision.gd")
const ObservationContext = preload("res://world/observation_context.gd")
const SECONDS_PER_DAY := 86400.0
var time_seconds: float = 0.0
var time_scale: float = 1.0
var paused := false
var positions: Dictionary = {}
var context: AetherObservationContext

func _init(simulation_context = null) -> void:
    context = simulation_context if simulation_context != null else ObservationContext.sandbox()
    var validation: Dictionary = Catalog.validate()
    assert(validation.valid, str(validation.errors))
    recompute()

func advance(real_seconds: float) -> void:
    if not paused:
        time_seconds += real_seconds * time_scale
        recompute()

func set_time(seconds: float) -> void:
    time_seconds = seconds
    recompute()

func set_observation_context(simulation_context) -> void:
    context = simulation_context

func observation_unix_seconds() -> float:
    return context.epoch_unix_seconds + time_seconds

func set_time_scale(scale: float) -> void:
    time_scale = scale

func reverse() -> void:
    time_scale = -time_scale if not is_zero_approx(time_scale) else -1.0

func position_of(body_id: String):
    return positions.get(body_id, Coordinates.Coordinate.new())

func recompute() -> void:
    positions.clear()
    for body_id in Catalog.ids():
        _position_recursive(str(body_id), {})

func _position_recursive(body_id: String, visiting: Dictionary):
    if positions.has(body_id):
        return positions[body_id]
    if visiting.has(body_id):
        return Coordinates.Coordinate.new()
    visiting[body_id] = true
    var body: Dictionary = Catalog.get_body(body_id)
    var result := Coordinates.Coordinate.new()
    if not body.orbit.is_empty():
        result = Math.orbit_position(body.orbit, time_seconds)
    var parent_id: String = str(body.get("parent_id", ""))
    if parent_id != "":
        result = result.add(_position_recursive(parent_id, visiting))
    positions[body_id] = result
    visiting.erase(body_id)
    return result
