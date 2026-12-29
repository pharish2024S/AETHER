extends RefCounted
## Only these tools can change the simulation. Keep text parsing separate from execution.
const Catalog = preload("res://world/celestial_catalog.gd")
const Scout = preload("res://atlas/eclipse_scout.gd")
const HELP := "Try “Where am I?”, “Compare Ceres and Vesta”, “Fly to Titan” or “Find eclipses around Jupiter”. Use “Show it” after a search and “Return” after viewing."
var app
var changed_view := false
var job: Scout.Job
var best: Dictionary = {}
var comparison: Array[String] = []
var scan_day := 0.0
var scan_date := ""
var auto_view := false

func _init(explorer) -> void:
    app = explorer

static func parse(text: String) -> Dictionary:
    var q := " ".join(text.strip_edges().to_lower().trim_suffix("?").trim_suffix(".").split(" ",false))
    match q:
        "where am i", "status", "what am i looking at": return {"tool":"status"}
        "show it", "view eclipse", "take me there": return {"tool":"view"}
        "fly to the larger one", "fly to the bigger one": return {"tool":"relative","larger":true}
        "fly to the smaller one": return {"tool":"relative","larger":false}
        "return", "go back", "return to previous": return {"tool":"return"}
        "cancel", "cancel scan": return {"tool":"cancel"}
    if q.begins_with("compare "):
        var names := q.trim_prefix("compare ").replace(" with "," and ").split(" and ")
        if names.size() == 2:
            return {"tool":"compare","a":names[0],"b":names[1]}
    for prefix in ["fly to ","take me to "]:
        if q.begins_with(prefix):
            return {"tool":"fly","id":q.trim_prefix(prefix).trim_prefix("the ")}
    var parts := q.split(" around ",true,1)
    if parts[0] in ["find eclipses","scan eclipses","find the best eclipse","show me the best eclipse"]:
        return {"tool":"scan","parent":parts[1] if parts.size()==2 else "", "view":q.begins_with("show")}
    return {"tool":"help"}

static func stamp(day: float) -> String:
    var seconds := clampi(roundi(day * 86400.0),0,86400)
    return "%02d:%02d:%02d UT" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]

func available(id: String) -> bool:
    return Catalog.BODIES.has(id) and (id == "sun" or app.ephemeris.series.has(id))

func cancel() -> void:
    if job != null:
        job.cancel()
        job = null
    auto_view = false

func execute(request: Dictionary) -> String:
    changed_view = false
    if not app.dated or app.earth_mode or app.travel.is_traveling():
        return "Open ATLAS in the JPL observatory after arrival."
    var tool := str(request.get("tool",""))
    if job != null and tool != "cancel":
        return "A scan is running. Finish it or type “cancel”."
    match tool:
        "status":
            var nav = app.navigation
            var status := "Target  /  %s. You're %.1f km above its reference surface." % [
                nav.target_name, nav.target_surface_distance_km]
            if nav.nearest_name != nav.target_name:
                status += "\nNearest surface  /  %s, %.1f km away." % [nav.nearest_name, nav.nearest_surface_distance_km]
            return status + "\nJPL Horizons  /  %s  %s" % [app.ephemeris.date,stamp(app.day)]
        "compare":
            comparison.clear()
            var a := str(request.get("a",""))
            var b := str(request.get("b",""))
            if not available(a) or not available(b) or a == b:
                return "Choose two different flyable bodies by name."
            var first: Dictionary = Catalog.get_body(a)
            var second: Dictionary = Catalog.get_body(b)
            comparison.assign([a,b])
            var distance: float = app.ephemeris.position(a,app.day).subtract(app.ephemeris.position(b,app.day)).length()
            return "Reference radii from the catalog  /  %s %.2f km  •  %s %.2f km\nTheir centers are %.0f km apart at %s %s (JPL Horizons). Try “Fly to the smaller one”." % [
                first.name,first.physical.radius_km,second.name,second.physical.radius_km,distance,app.ephemeris.date,stamp(app.day)]
        "relative":
            if comparison.size() != 2 or typeof(request.get("larger")) != TYPE_BOOL:
                return "Compare two bodies first."
            var radii: Array[float] = []
            for id in comparison:
                radii.append(float(Catalog.get_body(id).physical.radius_km))
            if is_equal_approx(radii[0],radii[1]):
                return "Their reference radii match. Choose a destination by name."
            var index := 0 if (radii[0] > radii[1]) == bool(request.larger) else 1
            return execute({"tool":"fly","id":comparison[index]})
        "fly":
            var id := str(request.get("id",""))
            if not available(id):
                return "I can't fly there with the available records. Try a planet, a flyable moon, Ceres or Vesta."
            app.travel_destination(id)
            return "Flying to %s." % Catalog.get_body(id).name if app.travel.is_traveling() else "Flight could not start."
        "scan":
            best.clear()
            var parent := str(request.get("parent",""))
            var ids: Array[String] = []
            for id in Catalog.ids():
                var body: Dictionary = Catalog.get_body(id)
                if body.classification != "natural_satellite" or not available(id) or not available(body.parent_id):
                    continue
                if parent.is_empty() or body.parent_id == parent:
                    ids.append(id)
            if ids.is_empty():
                return "No flyable moons for this parent. Try Jupiter or Saturn."
            if app.day >= 1.0:
                return "The bundled day has ended. Reset the clock to scan again."
            scan_day = app.day
            scan_date = app.ephemeris.date
            auto_view = request.get("view",false) == true
            job = Scout.Job.new(ids,scan_day,1.0,app.ephemeris.position)
            return "Checking %d moons through the end of %s UT. Ranking by coverage, then duration." % [ids.size(), scan_date]
        "cancel":
            if job == null: return "No scan is running."
            cancel()
            return "Scan cancelled."
        "view":
            if best.is_empty() or not current():
                return "Run a new eclipse search at this time first."
            app.frame_eclipse(best.moon_id,best.peak_day)
            changed_view = true
            best.clear()
            return "Paused at peak. Type “Return” to restore your destination and time."
        "return":
            if app.eclipse_return_state.is_empty():
                return "Current target is %s. No saved eclipse view. Try “Find eclipses”." % app.navigation.target_name
            app.return_from_eclipse()
            changed_view = true
            return "Back at %s at %s. Your camera view and clock are restored." % [
                app.navigation.target_name,stamp(app.day)]
    return HELP

func current() -> bool:
    return app.dated and app.ephemeris.date == scan_date and app.day == scan_day

func advance() -> String:
    if job == null: return ""
    if not current():
        cancel()
        return "The simulation changed. Please scan again."
    if not job.step(72): return ""
    var matches := job.results()
    job = null
    if matches.is_empty():
        return "No eclipse found at two-minute intervals in the remaining data. Short events can be missed."
    best = matches[0]
    var message := "%s  /  %s eclipse by %s. Estimated %.1f%% coverage at %s, %.1f min%s.\n" % [
        Catalog.get_body(best.moon_id).name,best.kind,Catalog.get_body(best.parent_id).name,
        float(best.coverage)*100.0,stamp(best.peak_day),float(best.duration_seconds)/60.0,
        " inside the scan window (clipped)" if best.clipped_start or best.clipped_end else ""]
    if auto_view:
        auto_view = false
        return message + execute({"tool":"view"})
    return message + "Type “Show it” to pause at peak."
