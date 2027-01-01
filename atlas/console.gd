extends ColorRect

const Tools = preload("res://atlas/mission_tools.gd")
const HUD = preload("res://world/hud.gd")
var app
var tools: Tools
var entry := LineEdit.new()
var history := RichTextLabel.new()
var context := Label.new()
var progress := Label.new()
var mouse_mode := Input.MOUSE_MODE_VISIBLE
var card := PanelContainer.new()
var cancel_button: Button
var action: Button

const Registry = preload("res://atlas/registry.gd")
const Pilot = preload("res://atlas/copilot.gd")
var pilot: Pilot
var model := preload("res://atlas/local_model.gd").new()
var ai: Button
var proposal := {}
var retry_text := ""
var angle_row := HBoxContainer.new()
var axis_menu := OptionButton.new()
var angle_slider := HSlider.new()
var angle_label := Label.new()
var chat := VBoxContainer.new()
var pages := ScrollContainer.new()
var content := VBoxContainer.new()
var banner := Label.new()
var tab := "Chat"
var tabs := HBoxContainer.new()
var revision := -1

func setup(explorer) -> void:
    app = explorer
    tools = Tools.new(app)
    name = "AtlasConsole"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pilot = Pilot.new(explorer,tools)
    add_child(model)
    model.completed.connect(on_result)
    model.researched.connect(_evidence)
    history.meta_clicked.connect(_source)
    color = Color("02081242")
    hide()
    app.ui.add_child(banner)
    banner.position = Vector2(309,527)
    banner.size = Vector2(582,74)
    banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    banner.add_theme_color_override("font_color",HUD.MINT)
    banner.add_theme_font_size_override("font_size",15)
    banner.add_theme_stylebox_override("normal",app.ui.block(Color("091626f0"),12))
    banner.hide()
    add_child(card)
    card.position = Vector2(736,20)
    card.size = Vector2(444,710)
    var frame := app.ui.block(Color("0c1726"),16) as StyleBoxFlat
    frame.content_margin_top = 16
    frame.content_margin_bottom = 16
    frame.content_margin_left = 16
    frame.content_margin_right = 16
    card.add_theme_stylebox_override("panel",frame)
    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation",12)
    card.add_child(page)
    var header := HBoxContainer.new()
    page.add_child(header)
    var title := Label.new()
    title.text = "A T L A S"
    title.add_theme_color_override("font_color",HUD.MINT)
    title.add_theme_font_size_override("font_size",21)
    title.size_flags_horizontal = SIZE_EXPAND_FILL
    header.add_child(title)
    ai = button("AI off",toggle_ai)
    ai.tooltip_text = "Optional local Qwen3 via Ollama on this PC"
    header.add_child(ai)
    header.add_child(button("Close    Esc",close))
    context.add_theme_color_override("font_color",HUD.SOFT)
    context.add_theme_font_size_override("font_size",14)
    page.add_child(context)
    page.add_child(tabs)
    for label in ["Chat","Tools","Activity","Discoveries","Memory"]:
        var choice := button(label,switch_tab.bind(label))
        choice.add_theme_font_size_override("font_size",13)
        choice.size_flags_horizontal = SIZE_EXPAND_FILL
        tabs.add_child(choice)
    pages.size_flags_vertical = SIZE_EXPAND_FILL
    pages.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(pages)
    content.size_flags_horizontal = SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation",10)
    pages.add_child(content)
    chat.size_flags_vertical = SIZE_EXPAND_FILL
    chat.add_theme_constant_override("separation",9)
    page.add_child(chat)
    history.size_flags_vertical = SIZE_EXPAND_FILL
    history.scroll_following = true
    history.selection_enabled = true
    history.add_theme_font_size_override("normal_font_size",17)
    history.add_theme_constant_override("line_separation",4)
    var background := app.ui.block(Color("060f1e")) as StyleBoxFlat
    background.content_margin_top = 14
    background.content_margin_bottom = 14
    history.add_theme_stylebox_override("normal",background)
    chat.add_child(history)
    var shortcuts := HBoxContainer.new()
    chat.add_child(shortcuts)
    for hint in ["Surprise me", "Tour moons", "Watch eclipses"]:
        var hint_button := button(hint,submit.bind(hint))
        hint_button.size_flags_horizontal = SIZE_EXPAND_FILL
        shortcuts.add_child(hint_button)
    chat.add_child(angle_row)
    angle_row.add_child(axis_menu)
    axis_menu.custom_minimum_size = Vector2(128,34)
    axis_menu.add_theme_font_size_override("font_size",14)
    axis_menu.item_selected.connect(_edit_angle)
    angle_row.add_child(angle_slider)
    angle_slider.max_value = 180.0
    angle_slider.step = 1.0
    angle_slider.size_flags_horizontal = SIZE_EXPAND_FILL
    angle_slider.value_changed.connect(_edit_angle)
    angle_row.add_child(angle_label)
    angle_label.custom_minimum_size.x = 46
    angle_label.add_theme_color_override("font_color",HUD.MINT)
    angle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    angle_row.hide()
    action = button("Show it",follow_up)
    chat.add_child(action)
    cancel_button = button("Cancel",submit.bind("Cancel"))
    chat.add_child(cancel_button)
    progress.add_theme_font_size_override("font_size",14)
    progress.add_theme_color_override("font_color",HUD.SOFT)
    chat.add_child(progress)
    var input_row := HBoxContainer.new()
    chat.add_child(input_row)
    entry.size_flags_horizontal = SIZE_EXPAND_FILL
    entry.max_length = 400
    entry.custom_minimum_size.y = 44
    entry.placeholder_text = "Try “What is a black hole?” or “library”"
    entry.add_theme_stylebox_override("normal",app.ui.block(Color("172941")))
    var focus_ring := app.ui.block(Color.TRANSPARENT) as StyleBoxFlat
    focus_ring.set_border_width_all(1)
    focus_ring.border_color = HUD.MINT
    entry.add_theme_stylebox_override("focus",focus_ring)
    entry.text_submitted.connect(submit)
    input_row.add_child(entry)
    input_row.add_child(button("Send",func() -> void: submit(entry.text),true))
    clear_context()

func button(text: String, callback: Callable, primary := false) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size.y = 36
    b.add_theme_font_size_override("font_size",14)
    b.focus_mode = FOCUS_NONE
    b.add_theme_stylebox_override("normal",app.ui.block(HUD.MINT if primary else Color("192d44")))
    b.add_theme_stylebox_override("hover",app.ui.block(Color("b2f5e7") if primary else Color("284462")))
    for key in ["font_color","font_hover_color","font_pressed_color"]:
        b.add_theme_color_override(key,Color("08211f") if primary else HUD.INK)
    b.pressed.connect(callback)
    return b

func clear_context() -> void:
    retry_text = ""
    pilot.reset()
    model.reset()
    proposal.clear()
    tools.cancel()
    tools.best.clear()
    tools.comparison.clear()
    history.clear()
    print_line("ATLAS",Pilot.GUIDE)

func print_line(speaker: String, message: String) -> void:
    if history.get_parsed_text().length() > 12000:
        history.clear()
    history.push_color(HUD.MINT if speaker != "YOU" else HUD.GOLD)
    history.add_text(speaker + "    ")
    history.pop()
    history.add_text(message + "\n\n")

func open() -> void:
    if visible or not app.dated or app.earth_mode or app.navigation_settings.visible or app.travel.is_traveling() \
            or app.directory.visible or app.system_map.visible or app.ui.solar_image.visible:
        return
    tools.changed_view = false
    mouse_mode = Input.mouse_mode
    app.navigation.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    pilot.load_places()
    context.text = "JPL   /   %s   %s     •     Clock held" % [app.ephemeris.date,Tools.stamp(app.day)]
    show()
    switch_tab("Chat")

func close() -> void:
    if not visible: return
    if model.request != null:
        model.cancel()
        print_line("ATLAS","Local request cancelled.")
    retry_text = ""
    proposal.clear()
    if tools.job != null:
        tools.cancel()
        print_line("ATLAS","Scan cancelled when you closed the panel.")
    entry.clear()
    get_viewport().gui_release_focus()
    hide()
    if not app.watching and not app.system_map.visible and not app.directory.visible and not app.ui.solar_image.visible:
        if not tools.changed_view or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = mouse_mode

func _input(event: InputEvent) -> void:
    if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        close()

func switch_tab(label: String) -> void:
    tab = label
    chat.visible = tab == "Chat"
    pages.visible = not chat.visible
    for b in tabs.get_children():
        b.add_theme_color_override("font_color",HUD.MINT if b.text == tab else HUD.SOFT)
    if chat.visible:
        refresh()
        entry.grab_focus()
    else:
        pages.scroll_vertical = 0
        render_page()

func note(message: String, accent := false) -> void:
    var label := Label.new()
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_color_override("font_color",HUD.MINT if accent else HUD.INK)
    label.add_theme_font_size_override("font_size",15)
    label.text = message
    content.add_child(label)

func render_page() -> void:
    revision = pilot.revision
    for node in content.get_children():
        content.remove_child(node)
        node.queue_free()
    match tab:
        "Tools":
            note("Select a control or ask in your own words.")
            if app.can_orbit_arrival() and not pilot.control.active and tools.job == null:
                content.add_child(button("Choose a viewing angle",_manual_angle))
            for group in Registry.GROUPS:
                note(group,true)
                var grid := GridContainer.new()
                grid.columns = 2
                content.add_child(grid)
                for key in Registry.GROUPS[group]:
                    var b := button(Registry.LABELS[key],submit.bind(Registry.LABELS[key]))
                    b.size_flags_horizontal = SIZE_EXPAND_FILL
                    b.add_theme_font_size_override("font_size",13)
                    b.custom_minimum_size.x = 180
                    grid.add_child(b)
            note("PLANS",true)
            for hint in ["Fly through the asteroid belt","Tour outer","Play an eclipse around Jupiter"]:
                content.add_child(button(hint,submit.bind(hint)))
        "Activity":
            if pilot.control.active: content.add_child(button("Stop plan",submit.bind("Stop plan")))
            note("SESSION   /   JPL clock",true)
            if pilot.touring: content.add_child(button("Stop tour",submit.bind("Stop tour")))
            if pilot.watching: content.add_child(button("Stop watching",submit.bind("Stop watching")))
            if pilot.activity.is_empty(): note("Your scans, alerts and tour stops will appear here.")
            for line in pilot.activity: note(line)
        "Discoveries":
            if not pilot.watching:
                note("ECLIPSE WATCH",true)
                note("Let ATLAS look for eclipses while you explore. Only flyable moons in this JPL sample are included.")
                content.add_child(button("Watch eclipses",submit.bind("Watch eclipses"),true))
                return
            note("WATCHING   /   " + ("All systems" if pilot.scope.is_empty() else pilot.scope.capitalize()),true)
            content.add_child(button("Stop watching",submit.bind("Stop watching")))
            if pilot.search != null:
                note("Computing eclipse windows…")
                return
            note("Geometric estimates in this sample. Short events can be missed. Viewing a peak changes your clock. Type Return to go back.")
            if pilot.events.is_empty(): note("No eclipses found in the remaining data.")
            for event in pilot.events:
                note("%s    /    %s  •  %.1f%% at %s\n%.1f min%s" % [str(event.moon_id).capitalize(),event.kind,
                    float(event.coverage)*100.0,Tools.stamp(event.peak_day),float(event.duration_seconds)/60.0,
                    " in window (clipped)" if event.clipped_start or event.clipped_end else ""],true)
                content.add_child(button("View peak  ·  " + str(event.moon_id).capitalize(),view_peak.bind(event)))
        "Memory":
            note("SAVED PLACES   /   On this device",true)
            content.add_child(button("Save " + str(app.selected_destination_id).capitalize(),submit.bind("Save this")))
            if pilot.pins.is_empty(): note("Save a destination to build a personal tour.")
            else: content.add_child(button("Plan tour of saved places",submit.bind("Tour saved"),true))
            for id in pilot.pins:
                var row := HBoxContainer.new()
                content.add_child(row)
                var fly := button("Fly to " + id.capitalize(),submit.bind("Fly to " + id))
                fly.size_flags_horizontal = SIZE_EXPAND_FILL
                row.add_child(fly)
                row.add_child(button("Remove",submit.bind("Forget " + id)))

func view_peak(event: Dictionary) -> void:
    if not pilot.watching or event not in pilot.events or pilot.watch_date != app.ephemeris.date: return
    switch_tab("Chat")
    if tools.job != null or model.request != null:
        print_line("ATLAS","Finish the current request or press Cancel first.")
        return
    pilot.control.stop(pilot)
    pilot.interrupt()
    tools.best.clear()
    tools.changed_view = true
    app.frame_eclipse(event.moon_id,event.peak_day)
    print_line("ATLAS","Paused at peak. Use Return to restore the previous view.")
    close()

func toggle_ai() -> void:
    retry_text = ""
    model.reset()
    proposal.clear()
    model.enabled = not model.enabled
    ai.text = "Local AI on" if model.enabled else "AI off"
    switch_tab("Chat")
    print_line("ATLAS","Local AI enabled. Questions go to Qwen3 on this PC. AI explanations can be wrong." if model.enabled else "AI off. Local model memory cleared. Observatory tools still work.")

func _source(meta: Variant) -> void:
    if not meta is String: return
    var id := str(meta).get_slice(":",1)
    var url := model.library.source_url(id)
    if url.is_empty(): return
    if meta == "web:"+id:
        OS.shell_open(url)
    elif meta == "note:"+id:
        var entry_note: Dictionary = model.library.notes.get(id,model.library.archive.notes.get(id,{}))
        if not entry_note.is_empty(): _evidence([entry_note],"","Saved note")

func _evidence(hits: Array[Dictionary], summary: String, mode: String) -> void:
    if not visible: return
    if hits.is_empty():
        print_line("ATLAS","I couldn’t find that in the local NASA notes. Try a topic and a body, like “Saturn’s rings”. With Local AI on, use “ask …” for an unsourced reply.")
    else:
        if not summary.is_empty():
            print_line("QWEN3  /  "+mode+" search",summary)
        elif mode == "No supported answer":
            print_line("ATLAS","The notes may be related, but I couldn’t verify an answer.")
        elif mode == "Local AI unavailable":
            print_line("ATLAS","Local AI unavailable. Here are the closest saved notes.")
        for hit in hits:
            if summary.is_empty():
                var excerpt := hit.has("checked") and not hit.has("starter")
                print_line("NASA EXCERPT" if excerpt else "LOCAL NOTE",hit.text)
            history.push_font_size(14)
            history.push_color(HUD.MINT)
            history.push_meta("web:"+str(hit.id))
            history.add_text("NASA ↗  "+str(hit.title))
            history.pop()
            if not summary.is_empty():
                history.add_text("  ·  ")
                history.push_meta("note:"+str(hit.id))
                history.add_text("Read note")
                history.pop()
            history.pop()
            if hit.has("checked"):
                var stamp := "Checked " + str(hit.checked)
                if hit.modified: stamp += "  ·  Updated " + str(hit.modified)
                elif hit.published: stamp += "  ·  Published " + str(hit.published)
                history.add_text("\n" + stamp)
            history.pop()
            history.add_text("\n\n")
    refresh()

func on_result(result: Dictionary) -> void:
    if not visible or not model.enabled: return
    if result.is_empty():
        print_line("ATLAS","No usable reply. Check that Ollama is running with qwen3:1.7b installed. Offline commands still work.")
    elif result.has("text"):
        print_line("QWEN3  /  Unsourced",result.text)
    elif result.get("tool") == "plan":
        var description := pilot.control.preview(result,pilot)
        if description.is_empty() or pilot.control.active or tools.job != null or not app.can_orbit_arrival():
            print_line("ATLAS","Enter orbit around a suitable target to change the viewing angle.")
        else:
            proposal = result
            print_line("ATLAS","Qwen3 suggestion  •  " + description)
    elif valid_proposal(result):
        proposal = result
        print_line("ATLAS","Suggested action  •  " + Registry.describe(result) + "\nConfirm below or type another request.")
    else:
        print_line("ATLAS","I need a clear target before I can do that.")
    refresh()

func valid_proposal(cmd: Dictionary) -> bool:
    var key := str(cmd.get("tool",""))
    if key in Registry.TARGETED: return tools.available(str(cmd.get("id","")))
    if key in Registry.SCOPED: return cmd.get("parent","") == "" or tools.available(str(cmd.parent))
    return key in pilot.control.SIMPLE or key in ["unwatch","status"]

func _manual_angle() -> void:
    model.cancel()
    retry_text = ""
    var ref := "sun" if app.selected_destination_id != "sun" else "camera"
    proposal = {"tool":"plan","steps":[{"tool":"orbit","reference":ref,"degrees":90.0}]}
    print_line("ATLAS","Choose a reference and angle. Start plan applies the view. Undo restores the previous view.")
    switch_tab("Chat")

func _show_angle(step: Dictionary) -> void:
    axis_menu.clear()
    var seen := {}
    for axis in ["sun","parent","camera"]:
        var ref := pilot.control.reference_for({"reference":axis},app.selected_destination_id,pilot)
        if ref.is_empty() or seen.has(ref): continue
        var index := axis_menu.item_count
        seen[ref] = index
        axis_menu.add_item("Current view" if axis == "camera" else ref.capitalize())
        axis_menu.set_item_metadata(index,axis)
    var selected := pilot.control.reference_for(step,app.selected_destination_id,pilot)
    if not seen.has(selected): return
    axis_menu.select(seen[selected])
    angle_slider.set_value_no_signal(step.degrees)
    angle_row.show()
    _edit_angle(0)

func _edit_angle(_unused: Variant) -> void:
    if not angle_row.visible or proposal.get("tool") != "plan": return
    var step: Dictionary = proposal.steps[0]
    step.reference = axis_menu.get_item_metadata(axis_menu.selected)
    step.degrees = angle_slider.value
    angle_label.text = "%d°" % int(step.degrees)
    var ref := pilot.control.reference_for(step,app.selected_destination_id,pilot)
    if ref == "sun":
        progress.text = "Estimated sunlit fraction  •  %.0f%%" % (50.0*(1.0+cos(deg_to_rad(step.degrees))))
    elif ref == "camera":
        progress.text = "Turn from your current position"
    else:
        progress.text = "0° faces %s   •   180° faces away" % ref.capitalize()

func follow_up() -> void:
    if not retry_text.is_empty() and not model.enabled:
        var previous := retry_text
        toggle_ai()
        submit(previous)
        return
    if not proposal.is_empty():
        var pending := proposal
        proposal = {}
        if pending.tool == "plan":
            if not pilot.control.active and tools.job == null:
                print_line("ATLAS",pilot.control.start(pending,pilot))
                close()
            return
        if model.enabled and valid_proposal(pending):
            print_line("YOU",action.text)
            run_tool(pending)
    else:
        submit(action.text)

func refresh() -> void:
    var scanning := tools.job != null
    var busy := scanning or model.request != null
    cancel_button.visible = busy
    var label := ""
    if proposal.get("tool") == "plan": label = "Start plan"
    elif not proposal.is_empty(): label = "Confirm  •  " + Registry.describe(proposal)
    elif pilot.control.active: label = "Stop plan"
    elif not retry_text.is_empty() and not model.enabled: label = "Enable Local AI and retry"
    elif not tools.best.is_empty() and tools.current(): label = "Show it"
    elif pilot.touring: label = "Stop tour"
    elif not app.eclipse_return_state.is_empty(): label = "Return"
    elif not pilot.route.is_empty(): label = "Start tour"
    action.text = label
    action.visible = not busy and not label.is_empty()
    progress.text = "Watching eclipses  •  See Discoveries" if pilot.watching else "Type help for commands  •  Enter to send"
    if scanning: progress.text = "Searching for eclipses…"
    if model.request != null: progress.text = "Waiting for Qwen3 on this PC…"
    angle_row.hide()
    if not busy and proposal.get("tool") == "plan" and proposal.steps.size() == 1 and proposal.steps[0].tool == "orbit":
        _show_angle(proposal.steps[0])

func submit(text: String) -> void:
    if not visible or text.strip_edges().is_empty(): return
    switch_tab("Chat")
    entry.clear()
    retry_text = ""
    print_line("YOU",text)
    if not proposal.is_empty() and Registry.clean(text) in ["cancel","cancel plan","no"]:
        proposal = {}
        print_line("ATLAS","Proposal dismissed.")
        refresh()
        return
    proposal = {}
    var cleaned := Registry.clean(text)
    var explicit := cleaned.begins_with("research ")
    var free_chat := cleaned.begins_with("ask ")
    var command := {"tool":"unknown"} if explicit or free_chat else pilot.classify(text)
    if model.request != null:
        model.cancel()
        if command.tool == "cancel":
            print_line("ATLAS","Local request cancelled.")
            refresh()
            return
    if cleaned == "library":
        print_line("ATLAS  /  Library","%d built-in notes. " % model.library.notes.size() + model.library.archive.status)
        refresh()
        return
    var question: bool = command.tool == "unknown" and (not Registry.model_request(cleaned) and not Registry.blocked(cleaned)
        or cleaned.begins_with("can i ") or cleaned.begins_with("can you explain "))
    if explicit or question:
        var query := cleaned.trim_prefix("research ") if explicit else text
        if explicit and not Registry.atomic(query).is_empty():
            _evidence([],"","Offline")
        else:
            model.research(query,str(app.selected_destination_id))
        refresh()
        return
    if free_chat and model.enabled:
        model.ask(cleaned.trim_prefix("ask "),pilot.context(pilot.mentions(Pilot.words(text))))
        refresh()
        return
    if command.tool == "plan" and tools.job == null and not pilot.control.active:
        var description := pilot.control.preview(command,pilot)
        if not description.is_empty():
            proposal = command
            print_line("ATLAS",description)
            refresh()
            return
    var unresolved: bool = command.tool in ["unknown","invalid_plan"] or (command.tool == "fly" and not tools.available(command.id))
    if command.tool == "unknown" and not model.enabled and tools.job == null and not pilot.control.active:
        retry_text = text
        print_line("ATLAS","Free-form requests use Qwen3 on this PC. Retry below to enable it for this session, or open Tools.")
        refresh()
        return
    if unresolved and model.enabled and tools.job == null:
        var q := Pilot.words(text)
        var ids := pilot.mentions(q)
        var target := ""
        if Registry.model_request(Registry.clean(text)) and ids.size() <= 1:
            target = ids[0] if ids else "*"
            if not ids and not pilot.focus.is_empty() and (" it " in (" "+q+" ") or q.ends_with(" there")):
                target = pilot.focus
        var current := str(app.selected_destination_id)
        var parent := str(pilot.Catalog.get_body(current).get("parent_id",""))
        var scene := "Current target %s, parent %s. Named body: %s." % [current,parent,target if target != "*" else "none"]
        model.ask(text,pilot.context(ids),target,scene)
        refresh()
        return
    run_tool(command)

func run_tool(command: Dictionary) -> void:
    var reply := pilot.execute(command)
    print_line("ATLAS",reply)
    if app.travel.is_traveling() or tools.changed_view:
        close()
        return
    refresh()
    entry.grab_focus()

func _process(delta: float) -> void:
    if pilot == null: return
    var blocked: bool = visible or app.directory.visible or app.system_map.visible or app.navigation_settings.visible or app.ui.solar_image.visible
    pilot.tick(delta,blocked)
    banner.visible = (pilot.notice_left > 0.0 or pilot.control.active) and not blocked and not app.travel.is_traveling() and app.dated and not app.earth_mode
    if banner.visible:
        # Keep the moon visible throughout playback. Longer notices are temporary.
        banner.text = pilot.control.status + "    •    X to stop" if pilot.control.active else pilot.notice
        banner.position.y = 603 if pilot.control.active else 527
        banner.size.y = 31 if pilot.control.active else 74
    if not visible: return
    if pages.visible and revision != pilot.revision: render_page()
    if tools.job == null: return
    var reply := tools.advance()
    if reply.is_empty():
        progress.text = "Scanning %d moons    /    %d%%    /    Esc to cancel" % [tools.job.satellites.size(),tools.job.percent_complete()]
        return
    print_line("ATLAS",reply)
    pilot.log_event(reply)
    if tools.changed_view: close()
    else: refresh()
