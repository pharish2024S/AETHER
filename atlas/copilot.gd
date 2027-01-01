extends RefCounted
const Tools = preload("res://atlas/mission_tools.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
const Scout = preload("res://atlas/eclipse_scout.gd")
const AU := 149597870.7
const PLANETS := ["mercury","venus","earth","mars","jupiter","saturn","uranus","neptune"]
const GUIDE := "Try “Bring me closer to Saturn” or “Find an eclipse around Jupiter and return to Earth when it ends”. Open Tools for camera, clock and map controls."
const Registry = preload("res://atlas/registry.gd")
var control := preload("res://atlas/control.gd").new()
var app
var tools: Tools
var store_path := "user://atlas_places.json"
var pins: Array[String] = []
var activity: Array[String] = []
var route: Array[String] = []
var touring := false
var stop_index := 0
var dwell := -1.0
var watching := false
var scope := ""
var watch_date := ""
var previous_day := 0.0
var search: Scout.Job
var events: Array[Dictionary] = []
var cursor := 0
var notice := ""
var notice_left := 0.0
var focus := ""
var revision := 0

func _init(explorer, executor: Tools) -> void:
    app = explorer
    tools = executor

func reset() -> void:
    control.reset()
    stop_watch()
    touring = false
    route.clear()
    activity.clear()
    notice_left = 0.0
    focus = ""

func log_event(message: String, alert := false) -> void:
    activity.push_front(Tools.stamp(app.day) + "   " + message)
    if activity.size() > 35: activity.pop_back()
    revision += 1
    if alert:
        notice = message
        notice_left = 7.0

func load_places() -> void:
    pins.clear()
    if not FileAccess.file_exists(store_path): return
    var file := FileAccess.open(store_path,FileAccess.READ)
    if file == null or file.get_length() > 8192: return
    var json := JSON.new()
    if json.parse(file.get_as_text()) != OK or not json.data is Array: return
    for id in json.data:
        if id is String and tools.available(id) and id not in pins: pins.append(id)

func pin(id: String, remove: bool) -> String:
    if not tools.available(id): return "Name one flyable destination."
    var updated := pins.duplicate()
    if remove: updated.erase(id)
    elif id not in updated: updated.append(id)
    var file := FileAccess.open(store_path,FileAccess.WRITE)
    if file == null or not file.store_string(JSON.stringify(updated)): return "Could not save your places."
    pins = updated
    revision += 1
    return ("Removed " if remove else "Saved ") + id.capitalize() + ". See Memory for your places."

static func words(text: String) -> String:
    var q := text.to_lower().replace("’s","").replace("'s","")
    for mark in [".",",","?","!",":","-","/","’","'","\n","\t"]:
        q = q.replace(mark," ")
    return " ".join(q.split(" ",false))

func mentions(q: String) -> Array[String]:
    var result: Array[String] = []
    for word in q.split(" ",false):
        if tools.available(word) and word not in result: result.append(word)
    return result

func facts(id: String) -> String:
    if not tools.available(id): return ""
    var b: Dictionary = Catalog.get_body(id)
    var info := "%s  •  %s\nCatalog radius %.2f km." % [b.name,str(b.classification).replace("_"," "),b.physical.radius_km]
    var period := float(b.get("orbit",{}).get("orbital_period_seconds",0.0))
    if period > 0.0:
        info += " Orbits %s in %.2f days." % [str(b.parent_id).capitalize(),period/86400.0]
    if id != "sun":
        info += " %.3f AU from the Sun at this JPL time." % (distance("sun",id)/AU)
    return info

func context(ids: Array[String]) -> String:
    var target := str(app.selected_destination_id)
    var result := "Selected target: %s. JPL sample %s %s. " % [target,app.ephemeris.date,Tools.stamp(app.day)]
    result += facts(target)
    if tools.comparison.size() == 2: result += "\nCompared " + " and ".join(tools.comparison)
    if not focus.is_empty(): result += "\nLast discussed: " + facts(focus)
    for id in ids.slice(0,3):
        if id != target and id != focus: result += "\n" + facts(id)
    return result

static func route_candidate(q: String) -> bool:
    var first := q.get_slice(" ",0)
    if first in ["what","when","where","how","why","which","explain","who","is","does","do","did"]: return false
    for word in ["point","turn","go","visit","bring","zoom","watch","fly","travel","show","tour","scan","take","focus"]:
        if word in q.split(" "): return true
    return false

func classify(text: String) -> Dictionary:
    var q := words(text)
    var ids := mentions(q)
    var single := ids[0] if ids.size() == 1 else ""
    var target := str(app.selected_destination_id)
    var direct := Registry.parse(text,self)
    if direct.get("tool") == "focused_flight": return {"tool":"fly","id":focus}
    if not direct.is_empty(): return direct
    if ("moon" in q.split(" ") or "lunar" in q) and ("phase" in q or "illuminated" in q or "lit up" in q):
        return {"tool":"phase"}
    if "moon" in q and ("largest" in q or "biggest" in q or "smallest" in q):
        var systems := ids.duplicate()
        systems.erase("moon")
        if systems.size() == 1: return {"tool":"rank","parent":systems[0],"small":"smallest" in q}
        return {"tool":"clarify"}
    for ending in [" and take me there"," and show it"," and show me"," then show it"]:
        if q.begins_with("find") and "eclipse" in q and q.ends_with(ending):
            if ids.size() > 1 or (ids.is_empty() and "around" in q): return {"tool":"clarify"}
            return {"tool":"scan","parent":single,"view":true,"next":"next" in q}
    var cmd := Tools.parse(text)
    if cmd.tool == "focused_flight" or q == "fly there": return {"tool":"fly","id":focus}
    if cmd.tool != "help": return cmd
    if q in ["surprise me","show me something cool","find something interesting","what should i see"]:
        return {"tool":"scan","parent":"","view":false}
    if q in ["end watch","stop watch","stop watching","stop monitoring","stop watching eclipses","stop alerts"]:
        return {"tool":"unwatch"}
    if q in ["start tour","begin tour","start the tour"]: return {"tool":"start"}
    if q in ["stop tour","end tour","cancel tour"]: return {"tool":"stop"}
    if q in ["saved places","favorites","list favorites"]: return {"tool":"places"}
    if q in ["save","save this","save this place","save here","bookmark this","save current destination"]:
        return {"tool":"save","id":target}
    if q in ["save it","bookmark it"]: return {"tool":"save","id":focus}
    if q.get_slice(" ",0) in ["save","bookmark","forget","remove"] and not single.is_empty():
        return {"tool":"remove" if q.get_slice(" ",0) in ["forget","remove"] else "save","id":single}
    if q.begins_with("what if") and "earth" in ids and ids.size() == 2:
        var other := ids[1] if ids[0] == "earth" else ids[0]
        if other in PLANETS and ("orbit" in q or "distance" in q or "where" in q or "moved" in q):
            return {"tool":"sunlight","id":other}
    if "nearest planet" in q or "closest planet" in q:
        return {"tool":"nearest","id":single if not single.is_empty() else target}
    if q.begins_with("tour") or q.begins_with("plan a tour") or q.begins_with("give me a tour") or q.begins_with("take me on a tour"):
        return {"tool":"tour","parent":single,"saved":"saved" in q or "favorite" in q,"list":ids,"outer":"outer" in q or "kuiper" in q}
    if "eclipse" in q and (q.begins_with("watch") or q.begins_with("monitor") or q.begins_with("alert me") or q.begins_with("keep an eye") or q.begins_with("notify me")):
        if ids.size() > 1 or (ids.is_empty() and ("around" in q or " on " in q or " for " in q and "for eclipse" not in q)):
            return {"tool":"clarify"}
        return {"tool":"watch","parent":single}
    if "eclipse" in q and (q.begins_with("find") or q.begins_with("scan") or q.begins_with("when is") or q.begins_with("next eclipse")):
        if ids.size() > 1 or (ids.is_empty() and ("around" in q or " on " in q)): return {"tool":"clarify"}
        return {"tool":"scan","parent":single,"view":false,"next":"next" in q}
    if ids.size() == 2:
        for phrase in ["how far","distance","compare","bigger","smaller","larger"," vs ","light travel","light take"]:
            if phrase in q: return {"tool":"compare","a":ids[0],"b":ids[1]}
    if q in ["how far apart are they","which is bigger","which is larger","which is smaller"] and tools.comparison.size() == 2:
        return {"tool":"compare","a":tools.comparison[0],"b":tools.comparison[1]}
    if q in ["tell me about it","how big is it","what is its radius","how long is its year"]:
        return {"tool":"facts","id":focus if not focus.is_empty() else target}
    if not single.is_empty():
        for phrase in ["tell me about ","how big is ","facts about ","what is the radius of ","describe ","how large is "]:
            if q.begins_with(phrase): return {"tool":"facts","id":single}
        if q.begins_with("how far") and single != target:
            return {"tool":"compare","a":target,"b":single}
    return {"tool":"help" if q in ["help","commands","hi","hello"] else "unknown"}

func distance(a: String, b: String) -> float:
    return app.ephemeris.position(a,app.day).subtract(app.ephemeris.position(b,app.day)).length()

func execute(cmd: Dictionary) -> String:
    tools.changed_view = false
    var op := str(cmd.tool)
    var id := str(cmd.get("id",""))
    if op in ["tour","start"]: tools.best.clear()
    if tools.job != null and op != "cancel": return "A scan is running. Type cancel to stop it."
    if op in ["invalid_plan","plan"]: return "I can’t verify every step. Try “Fly to Saturn then zoom in” or name a flyable target."
    if op == "stop_plan" or (op == "cancel" and control.active):
        if not control.active: return "No plan is running."
        control.stop(self)
        return "Remaining steps cancelled."
    if control.active and op not in ["status","help","facts","compare","phase","places","save","remove","nearest","rank","sunlight","unknown","clarify"]:
        return "A plan is running. Choose Stop plan before switching tasks."
    if op in control.SIMPLE:
        if touring: interrupt()
        return control.direct(op,self)
    match op:
        "phase":
            focus = "moon"
            var moon = app.ephemeris.position("moon",app.day)
            var sun = app.ephemeris.position("sun",app.day).subtract(moon)
            var earth = app.ephemeris.position("earth",app.day).subtract(moon)
            var cosine: float = (sun.x*earth.x + sun.y*earth.y + sun.z*earth.z)/(sun.length()*earth.length())
            var percent := 50.0*(1.0+clampf(cosine,-1.0,1.0))
            return "The Sun lights half the Moon. As the Moon orbits Earth, we see different amounts of that lit half. Earth’s shadow only comes into play during a lunar eclipse.\nAt %s on %s, about %.1f%% of the disk faces sunlight as seen from Earth (JPL geometry, ignoring eclipses)." % [Tools.stamp(app.day),app.ephemeris.date,percent]
        "rank":
            var moons := tools.satellites(cmd.parent)
            if moons.is_empty(): return "No flyable moons for this system."
            moons.sort_custom(func(a: String,b: String) -> bool:
                return float(Catalog.get_body(a).physical.radius_km) < float(Catalog.get_body(b).physical.radius_km))
            focus = moons.front() if cmd.small else moons.back()
            return "Of the %d flyable moons here, %s has the %s radius. Try “Fly there”.\n%s" % [moons.size(),focus.capitalize(),"smallest" if cmd.small else "largest",facts(focus)]
        "clarify": return "Which system or moon? Try Jupiter, Saturn or Europa."
        "save","remove": return pin(id,op == "remove")
        "places": return "Saved places  /  " + (", ".join(pins).capitalize() if pins else "None yet. Type “save this”.")
        "watch": return start_watch(str(cmd.parent))
        "unwatch":
            stop_watch()
            return "Eclipse watch stopped."
        "tour": return plan(cmd)
        "start": return start()
        "stop":
            interrupt()
            route.clear()
            return "Tour cleared. Manual control is yours."
        "facts":
            focus = id
            return facts(id)
        "nearest":
            var pool := PLANETS.duplicate()
            pool.erase(id)
            var best := closest(id,pool)
            focus = best
            return "%s is the closest other planet to %s at this JPL time (%.3f AU between centers)." % [best.capitalize(),id.capitalize(),distance(best,id)/AU]
        "sunlight":
            var au := float(Catalog.get_body(id).orbit.semi_major_axis_km)/AU
            return "At %s’s mean orbital distance (%.3f AU), Earth would receive about %.2f%% of its usual sunlight. A circular year there would last %.2f Earth years. This uses inverse-square light and Kepler’s law. Your simulation is unchanged." % [id.capitalize(),au,100.0/(au*au),pow(au,1.5)]
        "compare":
            focus = ""
            var reply := tools.execute(cmd)
            if tools.comparison.size() < 2: return reply
            var a := str(cmd.a)
            var b := str(cmd.b)
            if float(Catalog.get_body(a).physical.radius_km) < float(Catalog.get_body(b).physical.radius_km):
                a = str(cmd.b)
                b = str(cmd.a)
            var ratio := float(Catalog.get_body(a).physical.radius_km)/float(Catalog.get_body(b).physical.radius_km)
            return reply + "\n%s has %.2f× the radius of %s. Light would take about %.2f s between their current positions." % [a.capitalize(),ratio,b.capitalize(),distance(a,b)/299792.458]
        "help": return GUIDE + "\n" + Tools.HELP + "\nTry “Tour saved”, “Stop tour”, “Stop watching”, or “Forget Mars”."
        "unknown": return "I’m not sure what you meant. Try “help”, or enable Local AI for astronomy questions."
        "cancel":
            if tools.job == null and touring:
                interrupt()
                return "Tour stopped."
            if tools.job == null and watching:
                stop_watch()
                return "Watch stopped."
        "fly","relative","view","return":
            if touring: interrupt()
    var prior: Dictionary = app.capture_view() if op in ["fly","relative"] else {}
    var reply := tools.execute(cmd)
    if app.travel.is_traveling():
        if not prior.is_empty(): control.remember(prior)
        focus = str(app.selected_destination_id)
    return reply

func closest(origin: String, pool: Array) -> String:
    var best := ""
    var km := INF
    for id in pool:
        if not tools.available(id): continue
        var d := distance(origin,id)
        if d < km:
            km = d
            best = id
    return best

func plan(cmd: Dictionary) -> String:
    if touring: interrupt()
    route.clear()
    var pool: Array = ["io","europa","titan","triton"]
    var parent := str(cmd.get("parent",""))
    if cmd.get("saved",false): pool = pins.duplicate()
    elif cmd.get("outer",false): pool = ["pluto","haumea","makemake","eris"]
    elif cmd.get("list",[]).size() > 1: pool = cmd.list.duplicate()
    elif parent != "": pool = tools.satellites(parent)
    var origin := str(app.selected_destination_id)
    pool.erase(origin)
    while not pool.is_empty() and route.size() < 4:
        var next := closest(origin,pool)
        if next.is_empty(): break
        route.append(next)
        pool.erase(next)
        origin = next
    if route.is_empty(): return "No other flyable stops. Try “Tour Jupiter’s moons” or save another place."
    var result := " → ".join(route).capitalize()
    log_event("Planned " + result)
    return result + "\nNearest next stop at this JPL time. Each stop lasts 8 seconds. Start tour to launch. X ends the tour."

func start() -> String:
    if route.is_empty(): return "Plan a route first. Try “Tour moons”."
    stop_index = 0
    touring = true
    return launch()

func launch() -> String:
    dwell = -1.0
    var reply := tools.execute({"tool":"fly","id":route[stop_index]})
    if not app.travel.is_traveling(): interrupt()
    else: log_event(reply)
    return reply

func interrupt() -> void:
    if touring: log_event("Tour stopped.")
    touring = false
    notice_left = 0.0

func start_watch(parent: String) -> String:
    var ids := tools.satellites(parent)
    if ids.is_empty(): return "No flyable moons in that selection."
    if app.day >= 1.0: return "The sample has ended. Reset time before starting a watch."
    stop_watch()
    watching = true
    watch_date = app.ephemeris.date
    previous_day = app.day
    scope = parent
    search = Scout.Job.new(ids,app.day,1.0,app.ephemeris.position)
    var result := "Watching %d moons through the end of the JPL day." % ids.size()
    log_event(result)
    return result + " Close chat and explore. I’ll flag peaks within 5 simulated minutes. See Discoveries for results."

func stop_watch() -> void:
    if search != null: search.cancel()
    search = null
    watching = false
    cursor = 0
    events.clear()
    notice_left = 0.0
    revision += 1

func watch_tick() -> void:
    if app.day >= 1.0 or watch_date != app.ephemeris.date:
        stop_watch()
        log_event("Watch ended at the sample boundary.",true)
        return
    if app.day < previous_day:
        start_watch(scope)
        return
    previous_day = app.day
    if search != null:
        if not search.step(32): return
        events = search.timeline()
        search = null
        log_event("%d estimated eclipses found. Open Discoveries." % events.size(),true)
    while cursor < events.size() and float(events[cursor].peak_day) <= app.day + 5.0/1440.0:
        var event: Dictionary = events[cursor]
        cursor += 1
        var caption := "%s  •  %s eclipse  •  peak %s" % [str(event.moon_id).capitalize(),event.kind,Tools.stamp(event.peak_day)]
        log_event(caption,app.day <= float(event.end_day))

func tick(delta: float, blocked: bool) -> void:
    if not app.dated or app.earth_mode:
        if watching or touring or control.active: reset()
        return
    control.tick(self,blocked)
    if not blocked and not app.travel.is_traveling(): notice_left = maxf(0.0,notice_left-delta)
    if watching: watch_tick()
    if not touring: return
    if app.travel.destination_id != route[stop_index] or not app.watching or app.selected_destination_id != route[stop_index]:
        interrupt()
        return
    if blocked or app.travel.is_traveling(): return
    if not app.can_orbit_arrival():
        interrupt()
        return
    if dwell < 0.0:
        dwell = 8.0
        focus = route[stop_index]
        log_event("%d / %d     %s" % [stop_index+1,route.size(),facts(focus)],true)
        return
    dwell -= delta
    if dwell > 0.0: return
    stop_index += 1
    if stop_index >= route.size():
        touring = false
        log_event("Tour complete. You have the controls.",true)
    else: launch()
