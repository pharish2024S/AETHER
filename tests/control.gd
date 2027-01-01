extends SceneTree
var failures := 0
var checks := 0

func _init() -> void:
    call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("FAIL ",label)

func run() -> void:
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    app.set_process(false)
    app.frame_observation("earth",0.0)
    var c = app.atlas_console
    c.set_process(false)
    c.open()
    c.submit("Slow everything down")
    check(app.rate == 0,"natural clock control")
    if failures == 0: await exercise(app,c)
    print(checks," ATLAS control checks, ",failures," failures")
    quit(1 if failures else 0)

func exercise(app,c) -> void:
    await process_frame
    check(not c.visible,"release clock after action")
    c.open()
    c.submit("Show me what's beyond Neptune")
    check(app.system_map.visible and app.system_map.outer,"open outer chart")
    app.system_map.close()
    c.open()
    c.submit("Bring me closer to Saturn")
    check(c.visible and not app.travel.is_traveling() and c.action.visible,"preview approach")
    c.action.pressed.emit()
    check(app.travel.is_traveling() and app.travel.destination_id == "saturn","travel before zoom")
    app._process(app.travel.duration_seconds+0.01)
    var before: float = app.navigation.target_surface_distance_km
    c._process(0.01)
    app._process(0.0)
    check(app.can_orbit_arrival() and app.navigation.target_surface_distance_km < before,"zoom on arrival")
    c.open()
    c.submit("Take me back to where I was earlier")
    check(app.selected_destination_id == "earth" and app.day == 0.0,"restore prior view and clock")
    var plan = c.pilot.control
    var registry = preload("res://atlas/registry.gd")
    var ai = preload("res://atlas/local_model.gd")
    c.open()
    c.switch_tab("Tools")
    await process_frame
    await process_frame
    check(Rect2(0,0,1200,750).encloses(c.card.get_global_rect()),"tools fit display")
    for group in registry.GROUPS:
        for key in registry.GROUPS[group]:
            check(c.pilot.classify(registry.LABELS[key]).tool == key,"button dispatch "+key)
    c.switch_tab("Chat")
    for phrase in ["Don't take me through the asteroid belt","Why would I fly to Mars?","Fly to Mercury then delete everything","Fly to Pluto then go to Narnia","Fly to Mars then pause then resume then zoom out then zoom in then pause then resume"]:
        c.submit(phrase)
        check(c.proposal.is_empty() and c.visible and not app.travel.is_traveling(),"reject "+phrase)
    c.submit("Compare Europa and Titan then fly me to the larger one")
    check(c.action.text == "Start plan","comparison preview")
    c.action.pressed.emit()
    check(app.travel.is_traveling() and app.travel.destination_id == "titan","resolve within plan")
    var x := InputEventKey.new()
    x.pressed = true
    x.keycode = KEY_X
    app._unhandled_input(x)
    c._process(0.1)
    check(not plan.active and not app.travel.is_traveling(),"X aborts")
    app.frame_observation("earth",0.0)
    c.open()
    c.submit("Take me through the asteroid belt")
    check(c.proposal.get("belt",false),"belt confirmation")
    c.action.pressed.emit()
    check(plan.active and not app.travel.belt_zone.times.is_empty(),"belt crossed")
    app._process(app.travel.duration_seconds+0.01)
    c._process(0.01)
    check(not plan.active and app.selected_destination_id == "jupiter" and app.can_orbit_arrival(),"belt exit")
    app.frame_observation("earth",0.0)
    c.open()
    c.submit("Let me see the illuminated side")
    check(not c.visible and app.can_orbit_arrival(),"day side")
    c.open()
    c.submit("Pause time")
    check(app.paused and not c.visible,"pause")
    c.open()
    c.submit("Resume")
    check(not app.paused and not c.visible,"resume")
    c.open()
    c.submit("Show star names")
    check(app.ui.stars_enabled and not c.visible,"labels")
    c.open()
    c.submit("Open the moon directory")
    check(app.directory.visible and not c.visible,"directory")
    app.directory.close()
    c.open()
    c.submit("Let me know when an eclipse happens")
    check(c.pilot.watching,"monitor alias")
    c.submit("Could you please fly me to the larger one?")
    check(c.proposal.get("tool") == "plan" and not app.travel.is_traveling(),"polite follow-up")
    c.submit("cancel")
    check(c.pilot.watching and c.proposal.is_empty(),"cancel proposal preserves watch")
    c.submit("Stop watching")
    check(c.pilot.classify("Find something interesting around Saturn").get("parent") == "saturn","scan other parents")
    app.rate = 2
    var trip := "Find an interesting eclipse around Jupiter, take me there, slow down time so I can watch it, and return me to Earth when it's over."
    c.submit(trip)
    check(c.action.text == "Start plan" and not plan.active,"mission preview")
    c.action.pressed.emit()
    check(plan.search != null and not c.visible,"background plan")
    app._process(0.2)
    check(app.day == 0.0,"scan holds epoch")
    for i in 90:
        c._process(0.02)
        if plan.playing: break
    check(plan.playing and app.rate == 0 and not app.paused,"slow playback")
    if plan.playing:
        check(app.selected_destination_id == plan.event.moon_id and app.day <= plan.event.start_day,"lead-in")
        check(not plan.event.clipped_end and not plan.event.clipped_start,"complete contacts")
        c.open()
        var clock: float = app.day
        app._process(10.0)
        check(app.day == clock and c.action.text == "Stop plan","chat holds playback")
        c.close()
        app._process((plan.event.end_day-app.day)/app.SPEEDS[app.rate]+0.01)
        c._process(0.016)
        check(app.travel.is_traveling() and app.travel.destination_id == "earth" and app.rate == 2,"return after eclipse")
        app._process(app.travel.duration_seconds+0.01)
        c._process(0.02)
        check(not plan.active and app.can_orbit_arrival(),"complete mission")
        c.open()
        c.submit("undo")
        check(app.day == 0.0 and app.rate == 2 and app.selected_destination_id == "earth","undo mission")
    app.frame_observation("earth",0.0)
    c.open()
    c.submit(trip)
    c.action.pressed.emit()
    app._unhandled_input(x)
    for i in 90: c._process(0.02)
    check(not plan.active and not plan.playing and app.day == 0.0,"cancel while scanning")
    c.open()
    c.submit(trip)
    c.action.pressed.emit()
    for i in 90:
        c._process(0.02)
        if plan.playing: break
    app._unhandled_input(x)
    check(not plan.active and app.paused and app.rate == 2,"cancel playback restores speed")
    c.open()
    c.submit("undo")
    check(app.selected_destination_id == "earth" and app.day == 0.0,"undo interrupted mission")
    app.frame_observation("earth",0.9999)
    c.open()
    c.submit(trip)
    c.action.pressed.emit()
    for i in 10: c._process(0.01)
    check(not plan.active and not app.travel.is_traveling() and app.day == 0.9999,"no event no flight")
    app.frame_observation("earth",0.0)
    c.open()
    c.toggle_ai()
    var reply := JSON.stringify({"done":true,"message":{"content":'{"intent":"faster"}'}}).to_utf8_buffer()
    c.on_result(ai.decode(reply,"*"))
    check(c.proposal.get("tool") == "faster" and app.rate == 2,"AI proposes only")
    c.action.pressed.emit()
    check(app.rate == 3 and not c.visible,"confirmed speed change")
    var invalid := JSON.stringify({"done":true,"message":{"content":'{"intent":"fly"}'}}).to_utf8_buffer()
    check(ai.decode(invalid,"*").is_empty(),"no invented destination")
    app.toggle_observatory()
    check(not plan.active and plan.history.is_empty(),"clear on sandbox")
