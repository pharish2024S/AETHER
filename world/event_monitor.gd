extends RefCounted
class_name AetherEventMonitor

signal events_detected(events: Array)
var detectors: Array[AetherEventDetector] = []
var enabled := true

func register(detector: AetherEventDetector) -> void:
    detectors.append(detector)

func submit_snapshot(snapshot: Dictionary, context) -> void:
    # Event evaluation is scheduled away from the renderer. A provider or
    # scheduler can call this when a complete snapshot becomes available.
    call_deferred("_evaluate", snapshot, context)

func _evaluate(snapshot: Dictionary, context) -> void:
    if not enabled:
        return
    var events: Array = []
    for detector in detectors:
        events.append_array(detector.detect(snapshot, context))
    events_detected.emit(events)
