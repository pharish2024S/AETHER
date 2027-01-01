extends RefCounted
## Public command vocabulary. No text is ever evaluated as a method name.
const Tools = preload("res://atlas/mission_tools.gd")
const LABELS := {
    "fly":"Fly to", "tour":"Plan a tour", "scan":"Find an eclipse", "watch":"Watch eclipses",
    "closer":"Zoom in", "farther":"Zoom out", "daylight":"Show the day side",
    "pause":"Pause time", "resume":"Resume time", "slower":"Slow time", "faster":"Speed up time",
    "map":"Open the system map", "inner":"Show inner planets", "outer_map":"Show the Kuiper Belt",
    "belt_map":"Show the asteroid belt", "directory":"Open the moon directory",
    "solar":"View the solar disk", "stars":"Show star names", "no_stars":"Hide star names",
    "belt_view":"Frame the asteroid belt", "back":"Restore previous view",
    "status":"Where am I?", "facts":"Describe", "nearest":"Find the nearest planet",
    "save":"Save destination", "unwatch":"Stop watching", "relative":"Fly by size",
    "event":"Play eclipse", "compare":"Compare", "stop_plan":"Stop plan"
}
const TARGETED := ["fly","facts","save","nearest"]
const SCOPED := ["tour","scan","watch"]
const STEPS := ["orbit","fly","closer","farther","daylight","pause","resume","slower","faster",
    "stars","no_stars","belt_view","relative","compare","event"]
const GROUPS := {
    "CAMERA":["closer","farther","daylight","belt_view","back"],
    "CLOCK":["pause","resume","slower","faster"],
    "EXPLORE":["map","inner","outer_map","belt_map","directory","solar","stars","no_stars"],
    "OBSERVE":["status","watch","unwatch","scan"]
}
const ALIASES := {
    "closer":["zoom in","get closer","bring me closer","move closer","go closer","closer"],
    "farther":["zoom out","back up","move away","pull back","move farther away","back away"],
    "slower":["slow down","slow time","slow down time","slow time down","slow everything down","slow it down","slow the clock","slower","slow down the simulation"],
    "faster":["speed up","speed up time","speed time up","speed everything up","speed it up","faster","fast forward"],
    "pause":["pause","pause time","freeze time","hold the clock","pause the simulation","stop time","pause it"],
    "resume":["resume","resume time","play","play time","unpause","start time","resume the simulation"],
    "daylight":["show the day side","show me the day side","day side","daylight","show me the sunny side","let me see the illuminated side","show me the illuminated side","show the lit side","go to the day side"],
    "stars":["show star names","turn on star names","label the stars"],
    "no_stars":["hide star names","turn off star names","hide the star labels"],
    "directory":["open the moon directory","show me the moons","open moons","moon directory"],
    "solar":["view the solar disk","show the solar disk","open the solar imager","show me the solar image"],
    "map":["open the system map","open system map","open the map","show me the solar system","system map","show the map"],
    "outer_map":["show me what's beyond neptune","show me what’s beyond neptune","show me what is beyond neptune","show me the kuiper belt","show the kuiper belt","open the outer map","show the outer solar system"],
    "inner":["show inner planets","show me the inner planets","show me the inner solar system"],
    "belt_map":["show the asteroid belt","show me the asteroid belt","open the main belt","show me the main belt"],
    "belt_view":["frame the asteroid belt","show the belt from here","belt view"],
    "back":["restore previous view","go back to my previous view","take me back","take me back to where i was earlier","take me back to where i was","undo","previous view"],
    "stop_plan":["cancel plan","stop plan","stop mission","cancel mission","abort mission"]
}

static func describe(cmd: Dictionary) -> String:
    var key := str(cmd.tool)
    var label := str(LABELS.get(key,key.capitalize()))
    if key == "relative": return "Fly to the larger one" if cmd.larger else "Fly to the smaller one"
    if key == "compare": return "Compare %s and %s" % [str(cmd.a).capitalize(),str(cmd.b).capitalize()]
    if key == "event":
        return "Scan %s, play a complete eclipse%s and wait for contact to end" % [
            str(cmd.parent).capitalize() if cmd.parent else "all systems"," at slow speed" if cmd.slow else ""]
    if key in TARGETED: return label + " " + str(cmd.get("id","")).capitalize()
    if key in SCOPED and cmd.get("parent","") != "": return label + " · " + str(cmd.parent).capitalize()
    return label

static func clean(text: String) -> String:
    var q := " ".join(text.to_lower().strip_edges().split(" ",false)).rstrip(".!? ")
    return q.trim_prefix("please, ").trim_prefix("please ").trim_suffix(", please").trim_suffix(" please")

static func atomic(q: String) -> Dictionary:
    for key in ALIASES:
        if q in ALIASES[key]: return {"tool":key}
    var cmd := Tools.parse(q)
    if cmd.tool in ["fly","relative","compare"]: return cmd
    for prefix in ["go to ","visit ","bring me to ","travel to ","head to "]:
        if q.begins_with(prefix): return Tools.parse("fly to " + q.trim_prefix(prefix))
    return {}

static func blocked(q: String) -> bool:
    var tokens := q.replace("’","'").split(" ")
    for word in ["never","don't","dont","not","avoid","won't","can't","cannot","instead"]:
        if word in tokens: return true
    return false

static func model_request(q: String) -> bool:
    if blocked(q): return false
    if q.get_slice(" ",0) in ["why","where","when","who","what","which","how","explain","did","is","does","do","are","wouldn't"]:
        return false
    return true

static func parse(text: String, pilot) -> Dictionary:
    var q := clean(text)
    if blocked(q): return {"tool":"unknown"}
    if q in ["go back","return","return to previous"] and pilot.app.eclipse_return_state.is_empty() and not pilot.control.history.is_empty():
        return {"tool":"back"}
    for prefix in ["can you ","could you ","would you "]:
        if q.begins_with(prefix):
            var candidate := atomic(clean(q.trim_prefix(prefix)))
            if candidate.get("tool") in ["relative","fly"]:
                return {"tool":"plan","steps":[candidate]}
    if q in ["take me through the belt","fly through the belt","take me through the asteroid belt","fly through the asteroid belt","fly me through the belt","take me through the main belt","fly me through the asteroid belt"]:
        var r: float = pilot.app.navigation.position_km.length()/pilot.AU
        var destination := "jupiter" if r < 2.7 else "mars"
        return {"tool":"plan","steps":[{"tool":"fly","id":destination},{"tool":"belt_view"}],"belt":true}
    for prefix in ["bring me closer to ","zoom in on ","get me closer to ","move closer to "]:
        if q.begins_with(prefix):
            var id := q.trim_prefix(prefix).trim_prefix("the ")
            if id == pilot.app.selected_destination_id: return {"tool":"closer"}
            return {"tool":"plan","steps":[{"tool":"fly","id":id},{"tool":"closer"}]}
    if q.begins_with("find something interesting ") and " and " not in q:
        var systems: Array[String] = pilot.mentions(pilot.words(q))
        if systems.size() == 1: return {"tool":"scan","parent":systems[0],"view":false}
        return {"tool":"clarify"}
    if q.begins_with("let me know when") and "eclipse" in q:
        var ids: Array[String] = pilot.mentions(pilot.words(q))
        if ids.size() > 1 or (ids.is_empty() and ("around" in q or " on " in q)): return {"tool":"clarify"}
        return {"tool":"watch","parent":ids[0] if ids else ""}
    if q.begins_with("give me a tour of the most interesting moons"):
        return {"tool":"tour","parent":""}
    if "eclipse" in q and (q.begins_with("find ") or q.begins_with("play ") or q.begins_with("show ")) and ("return" in q or "bring me back" in q or "slow down" in q or q.begins_with("play ")):
        return eclipse_plan(q,pilot)
    if "eclipse" in q and (q.ends_with(" and take me there") or q.ends_with(" and show it") or q.ends_with(" then show it")): return {}
    # Split only at action boundaries. Preserve pairs such as “compare Io and Europa”.
    var line := q.replace(", and then "," then ").replace(" and then "," then ").replace(", then "," then ")
    for verb in ["fly","take","go","zoom","pause","resume","speed","slow","show","hide","visit"]:
        line = line.replace(" and " + verb + " "," then " + verb + " ").replace(", " + verb + " "," then " + verb + " ")
        if line.ends_with(" and " + verb): line = line.trim_suffix(" and " + verb) + " then " + verb
    if " then " in line and not ("eclipse" in q and line.ends_with(" then show it")):
        var steps: Array[Dictionary] = []
        for part in line.split(" then "):
            var step := atomic(clean(part))
            if step.is_empty() or step.tool not in STEPS: return {"tool":"invalid_plan"}
            steps.append(step)
        return {"tool":"plan","steps":steps}
    return atomic(q)

static func eclipse_plan(q: String, pilot) -> Dictionary:
    var exit_id := ""
    for marker in ["return me to ","return to ","bring me back to ","take me back to ","fly back to "]:
        if marker in q:
            var parts := q.split(marker,true,1)
            var tail := parts[1].trim_prefix("the ")
            exit_id = tail.get_slice(" ",0)
            var suffix := tail.trim_prefix(exit_id).strip_edges()
            if suffix not in ["","afterwards","afterward","when it's over","when it’s over","when it is over","when it ends","after the eclipse","once it's over","when the eclipse ends"]:
                return {"tool":"invalid_plan"}
            if not pilot.tools.available(exit_id): return {"tool":"invalid_plan"}
            q = parts[0]
            break
    if exit_id.is_empty() and ("return" in q or "back" in q): return {"tool":"invalid_plan"}
    var ids: Array[String] = pilot.mentions(pilot.words(q))
    if ids.size() > 1 or (not ids and ("around" in q or " on " in q or " near " in q)): return {"tool":"clarify"}
    var steps: Array[Dictionary] = [{"tool":"event","parent":ids[0] if ids else "","slow":"slow" in q,"next":"next" in q}]
    if exit_id: steps.append({"tool":"fly","id":exit_id})
    return {"tool":"plan","steps":steps}
