extends "res://world/observatory_start.gd"
## Separate launch scene. The two passes never write the user's F4 settings.
const PHASES := ["Earth orbit","Flight to Saturn","Saturn orbit","Flight to Jupiter","Jupiter orbit"]
const DURATIONS := [4.0,6.0,4.0,6.0,4.0]
const WARMUP := 2.0
const REPORT := "user://flight_benchmark.json"
var phase_index := -1
var elapsed := 0.0
var previous_us := 0
var intervals: Array[float] = []
var runs: Array[Dictionary] = []
var stage_label: Label
var meter: ColorRect
var finished := false
var overlay := Control.new()
var options := ["Full","Light"]

static func summarize(samples: Array[float]) -> Dictionary:
    if samples.is_empty():
        return {}
    var ordered := samples.duplicate()
    ordered.sort()
    var sum := 0.0
    var slow := 0
    for ms in samples:
        sum += ms
        if ms > 50.0:
            slow += 1
    return {"frames":samples.size(), "fps":1000.0*samples.size()/maxf(sum,0.001),
        "p95_ms":ordered[ceili(ordered.size()*0.95)-1],"over_50_ms":slow}

func _benchmark_mode() -> bool:
    return true

func _ready() -> void:
    super._ready()
    if not dated:
        get_tree().quit(1)
        return
    get_window().title = "AETHER 2.3-preview   /   Flight benchmark"
    layer.add_child(overlay)
    overlay.size = Vector2(1200,750)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var strip := ColorRect.new()
    strip.color = Color("07121b")
    strip.size = Vector2(1200,46)
    strip.position.y = 704
    overlay.add_child(strip)
    meter = ColorRect.new()
    meter.color = ui.MINT
    meter.position.y = 704
    overlay.add_child(meter)
    stage_label = caption(35,717,"",15,ui.MINT)
    caption(1030,717,"Esc    End test",15,ui.SOFT)
    navigation.mouse_sensitivity = 0.0025
    travel.minimum_duration_seconds = 6.0
    travel.maximum_duration_seconds = 6.0
    _begin_pass()

func caption(x: float,y: float,words: String,px: int,tint: Color) -> Label:
    var label := Label.new()
    label.position = Vector2(x,y)
    label.text = words
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",tint)
    overlay.add_child(label)
    return label

func _begin_pass() -> void:
    var full := runs.is_empty()
    get_viewport().scaling_3d_scale = 1.0 if full else 0.8
    _set_detail(full)
    frame_observation("earth",0.0)
    phase_index = -1
    elapsed = 0.0
    intervals.clear()
    previous_us = 0
    runs.append({"preset":options[runs.size()],"segments":[]})
    stage_label.text = "%s    /    Warming up" % runs.back().preset

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
        get_tree().quit()

func _process(_delta: float) -> void:
    if finished:
        return
    var now := Time.get_ticks_usec()
    var ms := (now - previous_us) / 1000.0 if previous_us > 0 else 0.0
    previous_us = now
    # Wall-clock samples include render stalls. Drive the route from the
    # same clock, independently of the engine's cap on simulation delta.
    advance(ms)

func advance(ms: float) -> void:
    if finished or ms <= 0.0:
        return
    var dt := ms / 1000.0
    elapsed += dt
    if phase_index < 0:
        super._process(dt)
        if elapsed >= WARMUP:
            frame_observation("earth",0.0)
            _begin_phase(0)
        return
    var duration: float = DURATIONS[phase_index]
    var step := minf(dt,maxf(0.0,duration-elapsed+dt))
    if phase_index % 2 == 0:
        _orbit_around(unified_meshes[selected_destination_id],Vector2(32.0*step,0.0))
    super._process(step)
    intervals.append(ms)
    meter.size = Vector2(1200.0*((runs.size()-1)*5+phase_index+minf(1.0,elapsed/duration))/10.0,3)
    if elapsed + 0.000001 < duration:
        return
    if travel.is_traveling():
        super._process(0.00001)
    var record := summarize(intervals)
    record["name"] = PHASES[phase_index]
    runs.back().segments.append(record)
    if phase_index+1 < PHASES.size():
        _begin_phase(phase_index+1)
    elif runs.size() < options.size():
        _begin_pass()
    else:
        _finish()

func _begin_phase(index: int) -> void:
    phase_index = index
    elapsed = 0.0
    intervals.clear()
    if index in [1,3]:
        travel_destination("saturn" if index == 1 else "jupiter")
    stage_label.text = "%s    /    %s      ·      %d of 10" % [
        runs.back().preset,PHASES[index],(runs.size()-1)*5+index+1]

func _finish() -> void:
    finished = true
    var headless := DisplayServer.get_name() == "headless"
    if headless:
        print("Headless benchmark route complete. No graphics results recorded.")
        return
    var report := {"version":"2.3-preview","date":ephemeris.date,"renderer":RenderingServer.get_current_rendering_method(),
        "gpu":RenderingServer.get_video_adapter_name(),"fps_cap":Engine.max_fps,"viewport":str(get_viewport().get_visible_rect().size),
        "runs":runs}
    var data := JSON.stringify(report,"  ")
    var output := FileAccess.open(REPORT,FileAccess.WRITE)
    var saved := false
    if output:
        output.store_string(data)
        output.flush()
        saved = output.get_error() == OK
        output.close()
    print(data)
    if saved:
        print(ProjectSettings.globalize_path(REPORT))
    show_results(data,report,saved)

func show_results(data: String,report: Dictionary,saved: bool) -> void:
    var shade := ColorRect.new()
    shade.color = Color("030915f7")
    shade.size = overlay.size
    overlay.add_child(shade)
    caption(126,75,"A E T H E R    /    FLIGHT BENCHMARK",16,ui.MINT)
    caption(126,111,"Full detail vs. light rendering",34,ui.INK)
    caption(126,168,"%s    ·    %d FPS cap" % [report.gpu,Engine.max_fps],16,ui.SOFT)
    caption(126,235,"Route",18,ui.SOFT)
    caption(435,235,"Full    /    100%",18,ui.MINT)
    caption(778,235,"Light    /    80%",18,ui.MINT)
    for i in PHASES.size():
        caption(126,285+46*i,PHASES[i],19,ui.INK)
        for j in 2:
            var row: Dictionary = runs[j].segments[i]
            caption(435+343*j,285+46*i,"%.1f FPS     ·     %.1f ms p95" % [row.fps,row.p95_ms],18,ui.INK)
    caption(126,540,"p95 is the time 95% of frames finished within. Lower is better. Light also disables fine detail.",16,ui.SOFT)
    caption(126,572,"To keep Light, set F4 to 80% and turn off fine terrain in the main app.",16,ui.SOFT)
    var copy := ui.button_at(126,628,188,44,"Copy results",func(): DisplayServer.clipboard_set(data),true)
    copy.reparent(overlay,false)
    copy.pressed.connect(func(): copy.text = "Copied")
    var close := ui.button_at(328,628,142,44,"Close",func(): get_tree().quit())
    close.reparent(overlay,false)
    caption(510,641,"Saved to "+REPORT if saved else "Could not save. Use Copy results.",15,ui.SOFT)
