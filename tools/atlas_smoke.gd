extends SceneTree
## Optional live check. Requires a local Ollama server and qwen3:1.7b.
func _init() -> void:
    call_deferred("run")

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    var c = app.atlas_console
    app.frame_observation("moon",0.0127)
    c.open()
    c.toggle_ai()
    c.submit("Why does Saturn have rings?")
    c.submit("cancel")
    var failures := 0
    if c.model.request != null or not "Local request cancelled" in c.history.get_parsed_text(): failures += 1
    for prompt in ["Why does the Moon have phases?", "Why does Saturn have rings?", "Why is Io so volcanic?", "research what are the lakes on Titan made of?", "research what is the GDP of Mars?", "Could you point the ship toward Neptune?", "How big is Europa compared to Io?", "Can you slow the simulation down a little?",
            "show me the dark side", "let me see its far side", "spin 70 degrees around this world",
            "Give me a view with equal parts sunlight and shadow"]:
        var before: int = c.history.get_parsed_text().length()
        var start := Time.get_ticks_msec()
        c.submit(prompt)
        while c.model.request != null: await process_frame
        var reply: String = c.history.get_parsed_text().substr(before)
        print(Time.get_ticks_msec()-start," ms    ",reply)
        var ok: bool = c.visible and not app.travel.is_traveling() and not c.pilot.watching
        if "phases" in prompt: ok = ok and "% of the disk" in reply and c.proposal.is_empty()
        elif "GDP" in prompt: ok = ok and "couldn’t find" in reply and c.proposal.is_empty()
        elif prompt.begins_with("Why") or prompt.begins_with("research"):
            var expected := "methane" if "Titan" in prompt else ("gravity" if "Saturn" in prompt else "jupiter")
            ok = ok and "QWEN3" in reply and "NASA" in reply and "Read note" in reply and expected in reply.to_lower() and c.proposal.is_empty()
        elif prompt.begins_with("Can"): ok = ok and c.proposal.get("tool") == "slower"
        elif prompt.begins_with("Could"): ok = ok and c.proposal.get("tool") == "fly" and c.proposal.get("id") == "neptune"
        elif prompt.begins_with("How"): ok = ok and "1560.80" in reply and c.proposal.is_empty()
        else:
            var ref := "parent" if "far" in prompt else ("camera" if "spin" in prompt else "sun")
            var degrees := 70 if ref == "camera" else (90 if "equal" in prompt else 180)
            ok = ok and c.proposal.get("tool") == "plan" and c.angle_row.visible and c.proposal.steps[0].reference == ref and c.angle_slider.value == degrees
        if not ok:
            failures += 1
            printerr("FAILED: ",prompt)
    print("13 local AI checks, ",failures," failures")
    quit(1 if failures else 0)
