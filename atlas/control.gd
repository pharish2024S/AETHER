extends RefCounted
## Reversible JPL controls and a bounded, frame-driven mission runner.
const Registry = preload("res://atlas/registry.gd")
const Scout = preload("res://atlas/eclipse_scout.gd")
const Tools = preload("res://atlas/mission_tools.gd")
const SIMPLE := ["closer","farther","daylight","pause","resume","slower","faster","stars","no_stars",
    "belt_view","directory","solar","map","inner","outer_map","belt_map","back"]
var history: Array[Dictionary] = []
var pending: Array[Dictionary] = []
var active := false
var waiting_for := ""
var search: Scout.Job
var event: Dictionary = {}
var playing := false
var original_rate := 0
var original_pause := false
var date := ""
var scan_start := 0.0
var last_day := 0.0
var status := ""
var saved := {}
var belt := false

func reset() -> void:
    history.clear()
    clear_plan()

func clear_plan() -> void:
    if search != null: search.cancel()
    search = null
    pending.clear()
    event = {}
    playing = false
    active = false
    waiting_for = ""
    status = ""
    saved = {}
    belt = false

func remember(state: Dictionary) -> void:
    history.append(state)
    if history.size() > 8: history.pop_front()

func stop(pilot, reason := "Plan stopped.") -> void:
    if not active: return
    var app = pilot.app
    if playing and app.dated:
        app.rate = original_rate
        app.paused = true
    if not saved.is_empty() and (playing or not waiting_for.is_empty()):
        remember(saved)
    clear_plan()
    pilot.log_event(reason,true)

func preview(cmd: Dictionary, pilot) -> String:
    var steps: Array = cmd.get("steps",[])
    if steps.is_empty() or steps.size() > 6: return ""
    var text := "CAMERA PLAN" if steps.size() == 1 and steps[0].get("tool") == "orbit" else "FLIGHT PLAN"
    var subject := str(pilot.app.selected_destination_id)
    var comparison: bool = pilot.tools.comparison.size() == 2
    for i in steps.size():
        var step: Dictionary = steps[i]
        var key := str(step.get("tool",""))
        if key not in Registry.STEPS: return ""
        if key == "event" and (i != 0 or pilot.tools.satellites(step.parent).is_empty() or pilot.app.day >= 1.0): return ""
        if key == "fly":
            if not pilot.tools.available(step.id): return ""
            subject = step.id
        if key == "orbit":
            var ref := reference_for(step,subject,pilot)
            if ref.is_empty(): return ""
            var origin := ref.capitalize() if ref != "camera" else "current view"
            text += "\n%d   Orbit %s · %.0f° from %s" % [i+1,subject.capitalize(),step.degrees,origin]
            if ref == "sun":
                text += "\nApprox. %.0f%% sunlit disk" % (50.0*(1.0+cos(deg_to_rad(step.degrees))))
            elif ref != "camera":
                text += "\nView relative to %s, independent of lighting." % origin
            continue
        if key == "compare":
            if not pilot.tools.available(step.a) or not pilot.tools.available(step.b) or step.a == step.b: return ""
            comparison = true
        if key == "relative" and not comparison: return ""
        text += "\n%d   %s" % [i+1,Registry.describe(step)]
    if cmd.get("belt",false): text += "\nCross the main belt on the way."
    if steps.size() == 1 and steps[0].tool == "orbit":
        return text + "\nCheck the angle before starting. Type Undo to restore the view."
    return text + "\nReview before starting. X stops the plan."

func start(cmd: Dictionary, pilot) -> String:
    if active or pilot.tools.job != null or preview(cmd,pilot).is_empty(): return "That plan is unavailable. Check the targets and the JPL clock."
    pilot.interrupt()
    var app = pilot.app
    pilot.tools.best.clear()
    saved = app.capture_view()
    pending.assign(cmd.steps.duplicate(true))
    belt = cmd.get("belt",false)
    date = app.ephemeris.date
    active = true
    pilot.tools.changed_view = true
    advance(pilot)
    return status if active else "See Activity for the outcome."

static func reference_for(step: Dictionary, subject: String, pilot) -> String:
    if not pilot.tools.available(subject): return ""
    var ref := str(step.get("reference",""))
    if ref == "camera": return ref
    if ref == "parent": ref = str(pilot.Catalog.get_body(subject).parent_id)
    if ref == subject or ref.is_empty() or not pilot.tools.available(ref): return ""
    return ref

func apply_one(key: String, pilot, step: Dictionary = {}) -> String:
    var app = pilot.app
    var map = app.system_map
    match key:
        "orbit":
            var ref := reference_for(step,app.selected_destination_id,pilot)
            if ref.is_empty() or not app.orbit_from_reference(ref,step.degrees):
                return "Unable to change this view. Enter orbit and check the reference."
        "back":
            if history.is_empty(): return "No previous ATLAS view in this session."
            var prior: Dictionary = history.pop_back()
            app.restore_view(prior)
            pilot.focus = str(prior.destination)
        "closer","farther","daylight","belt_view":
            if not app.can_orbit_arrival(): return "Enter orbit before adjusting the view."
            if key == "daylight": app.sunlit_view()
            elif key == "belt_view": app._belt_view()
            else:
                var wheel := InputEventMouseButton.new()
                wheel.pressed = true
                wheel.button_index = MOUSE_BUTTON_WHEEL_UP if key == "closer" else MOUSE_BUTTON_WHEEL_DOWN
                wheel.factor = 2.0
                var before: Transform3D = app.camera.transform
                if not app._adjust_arrival_view(wheel) or before.is_equal_approx(app.camera.transform):
                    return "Zoom limit reached."
            if not app.can_orbit_arrival() or not app.camera.transform.is_finite(): return "Unable to verify the camera."
        "pause": app.paused = true
        "resume":
            if app.day >= 1.0: return "The JPL day has ended. Use Replay to restart it."
            app.paused = false
        "slower","faster":
            var old: int = app.rate
            app.change_rate(-1 if key == "slower" else 1)
            if old == app.rate: return "The clock is already at that speed limit."
        "stars","no_stars":
            if app.ui.stars_enabled != (key == "stars"): app.ui.toggle_stars()
        "directory":
            app.directory.open()
            if not app.directory.visible: return "Moon directory unavailable."
        "solar":
            if not app.ui.solar_image.visible: app.ui.toggle_image()
        "map","inner","outer_map","belt_map":
            map.open()
            if not map.visible: return "Map unavailable."
            if key == "outer_map": map.show_outer()
            elif key == "inner": map.preset(142.0)
            elif key == "belt_map": map.preset(67.0)
            else: map.preset(7.0)
        _: return "Unsupported control."
    return ""

func direct(key: String, pilot) -> String:
    var app = pilot.app
    var snapshot: Dictionary = app.capture_view()
    var error := apply_one(key,pilot)
    if not error.is_empty(): return error
    if key in ["closer","farther","daylight","belt_view","pause","resume","slower","faster"]: remember(snapshot)
    pilot.tools.changed_view = true
    var message := str(Registry.LABELS[key]) + "  •  Done"
    if key in ["slower","faster"]: message = "%.1f simulated seconds per second" % (app.SPEEDS[app.rate]*86400.0)
    pilot.log_event(message,true)
    return message

func advance(pilot) -> void:
    var app = pilot.app
    while active and not pending.is_empty():
        var step: Dictionary = pending.pop_front()
        var key := str(step.tool)
        status = Registry.describe(step)
        pilot.log_event(status)
        if key == "event":
            scan_start = app.day
            search = Scout.Job.new(pilot.tools.satellites(step.parent),scan_start,1.0,app.ephemeris.position)
            event = step
            return
        if key == "compare":
            var summary: String = pilot.execute(step)
            if pilot.tools.comparison.is_empty():
                stop(pilot,summary)
                return
            pilot.log_event(summary)
            continue
        if key in ["fly","relative"]:
            var reply: String = pilot.tools.execute(step)
            if not app.travel.is_traveling():
                stop(pilot,reply)
                return
            waiting_for = app.travel.destination_id
            if belt and app.travel.belt_zone.times.is_empty():
                app.travel.cancel()
                app.restore_view(saved)
                stop(pilot,"No belt crossing on this path. Try from Earth.")
            return
        var error := apply_one(key,pilot,step)
        if not error.is_empty():
            if not saved.is_empty(): remember(saved)
            stop(pilot,error)
            return
    if active:
        remember(saved)
        clear_plan()
        pilot.log_event("Plan complete  •  " + str(app.selected_destination_id).capitalize(),true)

func tick(pilot, blocked: bool) -> void:
    if not active: return
    var app = pilot.app
    if not app.dated or app.earth_mode or date != app.ephemeris.date:
        stop(pilot,"Plan stopped. The data source changed.")
        return
    if blocked: return
    if search != null:
        if app.day != scan_start or app.travel.is_traveling() or app.selected_destination_id != saved.destination:
            stop(pilot,"View changed during scan.")
            return
        if not search.step(64):
            status = "Scanning eclipses   %d%%" % search.percent_complete()
            return
        var options := search.timeline()
        search = null
        var choice := {}
        for item in options:
            if item.clipped_start or item.clipped_end: continue
            if choice.is_empty() or item.coverage > choice.coverage or (item.coverage == choice.coverage and item.duration_seconds > choice.duration_seconds):
                choice = item
            if event.next: break
        if choice.is_empty():
            stop(pilot,"No complete eclipse remaining in this JPL sample. No flight launched.")
            return
        var slow := bool(event.slow)
        event = choice
        original_rate = app.rate
        original_pause = app.paused
        last_day = maxf(scan_start,float(event.start_day)-60.0/86400.0)
        app.frame_observation(event.moon_id,last_day)
        if app.selected_destination_id != event.moon_id or not app.can_orbit_arrival():
            app.restore_view(saved)
            stop(pilot,"Could not frame the eclipse.")
            return
        playing = true
        app.rate = 0 if slow else mini(original_rate,1)
        app.paused = false
        pilot.focus = str(event.moon_id)
        status = "%s eclipse  •  ends %s" % [str(event.moon_id).capitalize(),Tools.stamp(event.end_day)]
        pilot.log_event(status)
        return
    if playing:
        if app.travel.is_traveling() or app.selected_destination_id != event.moon_id or not app.watching or app.day < last_day:
            stop(pilot,"Playback interrupted. Remaining flights cancelled.")
            return
        last_day = app.day
        if app.day < event.end_day: return
        playing = false
        app.rate = original_rate
        app.paused = original_pause
        advance(pilot)
        return
    if waiting_for != "":
        if app.travel.destination_id != waiting_for or app.selected_destination_id != waiting_for or not app.watching:
            stop(pilot,"Flight interrupted. Remaining steps cancelled.")
            return
        if app.travel.is_traveling(): return
        if not app.can_orbit_arrival():
            stop(pilot,"Arrival could not be verified.")
            return
        pilot.focus = waiting_for
        waiting_for = ""
        advance(pilot)
