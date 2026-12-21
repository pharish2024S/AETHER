extends RefCounted
class_name AetherDataProvider

## Providers are deliberately pull-based and asynchronous. Rendering code must
## consume completed results; it must never perform retrieval in _process().
const Provenance = preload("res://world/data_provenance.gd")
var provider_id := "offline-unavailable"
var domain := "physical"
var enabled := true

func supports(_query: Dictionary, _context) -> bool:
    return false

func request_async(request_id: String, _query: Dictionary, _context, on_complete: Callable) -> void:
    # The default provider is an offline-safe extension point, not a network
    # client. A future adapter can override this and perform I/O off-thread.
    call_deferred("_complete_unavailable", request_id, on_complete)

func _complete_unavailable(request_id: String, on_complete: Callable) -> void:
    if on_complete.is_valid():
        on_complete.call({"ok": false, "request_id": request_id,
            "error": "provider unavailable", "provider_id": provider_id,
            "domain": domain, "payload": null,
            "provenance": Provenance.create(provider_id, Provenance.InformationKind.PROCEDURAL, 0.0, 0.0)})
