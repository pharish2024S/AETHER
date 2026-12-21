extends RefCounted
class_name AetherDataProvenance

enum InformationKind { MEASURED, CALCULATED, FORECASTED, PROCEDURAL }

static func kind_label(kind: int) -> String:
    match kind:
        InformationKind.MEASURED: return "measured"
        InformationKind.CALCULATED: return "calculated"
        InformationKind.FORECASTED: return "forecasted"
        _: return "procedural"

static func create(source_id: String, kind: int, observation_unix_seconds: float,
        retrieved_unix_seconds: float, valid_for_seconds: float = -1.0,
        source_uri: String = "") -> Dictionary:
    return {"source_id": source_id, "kind": kind_label(kind), "kind_code": kind,
        "observation_unix_seconds": observation_unix_seconds,
        "retrieved_unix_seconds": retrieved_unix_seconds,
        "valid_for_seconds": valid_for_seconds, "source_uri": source_uri}

static func age_seconds(provenance: Dictionary, now_unix_seconds: float) -> float:
    return maxf(0.0, now_unix_seconds - float(provenance.get("retrieved_unix_seconds", now_unix_seconds)))

static func is_fresh(provenance: Dictionary, now_unix_seconds: float) -> bool:
    var lifetime: float = float(provenance.get("valid_for_seconds", -1.0))
    return lifetime < 0.0 or age_seconds(provenance, now_unix_seconds) <= lifetime
