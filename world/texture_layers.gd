extends RefCounted
class_name AetherTextureLayerStack

## Texture layers are replaceable independently from physical providers. A
## layer may point to a local resource now, or to a cache key supplied later.
var layers: Dictionary = {}

func replace_layer(body_id: String, layer_id: String, texture_reference: String,
        provenance: Dictionary, order: int = 0, enabled := true) -> void:
    if not layers.has(body_id):
        layers[body_id] = []
    var body_layers: Array = layers[body_id]
    for i in body_layers.size():
        if body_layers[i].layer_id == layer_id:
            body_layers[i] = {"layer_id": layer_id, "texture": texture_reference,
                "provenance": provenance, "order": order, "enabled": enabled}
            body_layers.sort_custom(func(a, b): return a.order < b.order)
            return
    body_layers.append({"layer_id": layer_id, "texture": texture_reference,
        "provenance": provenance, "order": order, "enabled": enabled})
    body_layers.sort_custom(func(a, b): return a.order < b.order)

func layers_for(body_id: String) -> Array:
    return layers.get(body_id, []).duplicate(true)

func remove_layer(body_id: String, layer_id: String) -> void:
    if not layers.has(body_id):
        return
    layers[body_id] = layers[body_id].filter(func(layer): return layer.layer_id != layer_id)
