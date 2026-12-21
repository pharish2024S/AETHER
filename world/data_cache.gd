extends RefCounted
class_name AetherLocalDataCache

const Provenance = preload("res://world/data_provenance.gd")

## Small JSON cache contract. Binary imagery can be added later without
## changing provider APIs; this Phase 3A cache stores metadata and JSON-safe
## fallback payloads only.
var entries: Dictionary = {}
var cache_path := "user://aether_data_cache.json"

func put(key: String, payload, provenance: Dictionary) -> void:
    entries[key] = {"payload": payload, "provenance": provenance}

func get_entry(key: String, now_unix_seconds: float = 0.0) -> Dictionary:
    if not entries.has(key):
        return {"ok": false, "stale": true, "payload": null}
    var entry: Dictionary = entries[key]
    var fresh: bool = Provenance.is_fresh(entry.provenance, now_unix_seconds)
    return {"ok": true, "stale": not fresh, "payload": entry.payload, "provenance": entry.provenance}

func save() -> bool:
    var file := FileAccess.open(cache_path, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(entries))
    return file.get_error() == OK

func load() -> bool:
    if not FileAccess.file_exists(cache_path):
        return false
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(cache_path))
    if not parsed is Dictionary:
        return false
    entries = parsed
    return true
