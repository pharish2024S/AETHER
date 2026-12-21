extends RefCounted
class_name AetherProviderRegistry

const Cache = preload("res://world/data_cache.gd")
var physical_providers: Array[AetherDataProvider] = []
var visual_providers: Array[AetherDataProvider] = []
var cache := Cache.new()

func register(provider: AetherDataProvider, provider_domain: String = "") -> void:
    var selected: String = provider_domain if provider_domain != "" else provider.domain
    if selected == "visual":
        visual_providers.append(provider)
    else:
        physical_providers.append(provider)

func request_async(request_id: String, query: Dictionary, context, on_complete: Callable,
        provider_domain: String = "physical") -> void:
    var providers: Array[AetherDataProvider] = visual_providers if provider_domain == "visual" else physical_providers
    for provider in providers:
        if provider.enabled and provider.supports(query, context):
            provider.request_async(request_id, query, context, on_complete)
            return
    var cached: Dictionary = cache.get_entry(str(query.get("cache_key", request_id)), context.requested_unix_seconds)
    if cached.ok:
        cached["request_id"] = request_id
        cached["domain"] = provider_domain
        cached["offline_fallback"] = true
        call_deferred("_finish", on_complete, cached)
        return
    call_deferred("_finish", on_complete, {"ok": false, "request_id": request_id,
        "error": "no provider or cached fallback", "domain": provider_domain})

func _finish(on_complete: Callable, result: Dictionary) -> void:
    if on_complete.is_valid():
        on_complete.call(result)
