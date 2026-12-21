extends RefCounted
class_name AetherEventDetector

## ATLAS and future monitors implement this pure snapshot contract. Retrieval
## belongs to providers; detectors only inspect completed data.
var detector_id := "detector"

func detect(_snapshot: Dictionary, _context) -> Array:
    return []
