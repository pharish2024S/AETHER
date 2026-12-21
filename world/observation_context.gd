extends RefCounted
class_name AetherObservationContext

const Modes = preload("res://world/simulation_mode.gd")

var mode: int = Modes.Mode.SANDBOX
## Unix seconds in UTC. Fractional seconds are retained for simulation work.
var epoch_unix_seconds: float = 0.0
var requested_unix_seconds: float = 0.0
var freshness_seconds: float = -1.0
var offline_fallback := true
var epoch_label := "synthetic epoch"

static func sandbox(epoch_seconds: float = 0.0) -> AetherObservationContext:
    var context: AetherObservationContext = AetherObservationContext.new()
    context.mode = Modes.Mode.SANDBOX
    context.epoch_unix_seconds = epoch_seconds
    context.requested_unix_seconds = epoch_seconds
    context.epoch_label = "synthetic epoch"
    return context

func utc_timestamp(unix_seconds: float = -INF) -> String:
    var value: float = epoch_unix_seconds if is_inf(unix_seconds) else unix_seconds
    # Godot's second argument controls separator style; Unix timestamps are
    # interpreted as UTC by this conversion.
    return Time.get_datetime_string_from_unix_time(int(value), false)

func metadata() -> Dictionary:
    return {"mode": Modes.label(mode), "epoch_unix_seconds": epoch_unix_seconds,
        "epoch_utc": utc_timestamp(), "requested_unix_seconds": requested_unix_seconds,
        "freshness_seconds": freshness_seconds, "offline_fallback": offline_fallback,
        "epoch_label": epoch_label}
