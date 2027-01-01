extends RefCounted
## Real frame intervals in milliseconds, independent of the simulation rate.
## Each step is a percentage of the original 1200 x 750 image per axis.
const LEVELS := [70,80,90,100,115,130,150,175,200]
const BASE := 3
var level := BASE
var mean_ms := 0.0
var p95_ms := 0.0
var _frames: Array[float] = []
var _elapsed := 0.0
var _cooldown := 0.0
var _settle := 850.0
var _fast := 0
var _slow := 0
var _severe := 0
var _last_drop := -1

func percent() -> int:
    return LEVELS[level]

func fine() -> bool:
    return level >= 2

func enhanced() -> bool:
    return level >= BASE

func reset() -> void:
    level = BASE
    mean_ms = 0.0
    p95_ms = 0.0
    _cooldown = 0.0
    _last_drop = -1
    suspend()

func suspend() -> void:
    _settle = 850.0
    _elapsed = 0.0
    _frames.clear()
    _fast = 0
    _slow = 0
    _severe = 0

func _change(next: int) -> bool:
    if next == level: return false
    if next < level:
        _cooldown = 120000.0 if _last_drop == level else 40000.0
        _last_drop = level
    level = next
    suspend()
    return true

func sample(ms: float) -> bool:
    if not is_finite(ms) or ms <= 0.0: return false
    _cooldown = maxf(0.0,_cooldown-minf(ms,100.0))
    # Never let a single slow frame trigger a reallocation. Respond quickly
    # to sustained stalls, including during the warmup after a resize.
    _severe = _severe + 1 if ms >= 45.0 else 0
    if _severe >= 4 and level > 0:
        return _change(BASE if level > BASE else maxi(0,level-2))
    if _settle > 0.0:
        _settle -= minf(ms,100.0)
        return false
    _frames.append(minf(ms,100.0))
    _elapsed += _frames.back()
    if _elapsed < 1200.0 and _frames.size() < 240: return false
    _frames.sort()
    p95_ms = _frames[ceili(0.95*_frames.size())-1]
    mean_ms = _elapsed / _frames.size()
    _frames.clear()
    _elapsed = 0.0
    var slow := p95_ms > 23.0 or mean_ms > 18.6
    var fast := p95_ms <= 20.5 and mean_ms <= 17.55
    _slow = _slow + 1 if slow else 0
    _fast = _fast + 1 if fast and _cooldown<=0.0 else 0
    if level>0 and (_slow>=2 or mean_ms>=26.0):
        return _change(level-1)
    if level<LEVELS.size()-1 and _fast>=5:
        return _change(level+1)
    return false
