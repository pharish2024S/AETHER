extends RefCounted
class_name AetherSimulationMode

enum Mode { LIVE, HISTORICAL, SANDBOX }

static func label(mode: int) -> String:
    match mode:
        Mode.LIVE: return "LIVE"
        Mode.HISTORICAL: return "HISTORICAL"
        _: return "SANDBOX"

static func is_valid(mode: int) -> bool:
    return mode >= Mode.LIVE and mode <= Mode.SANDBOX
