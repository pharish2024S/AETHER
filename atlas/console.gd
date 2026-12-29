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

func setup(explorer) -> void:
    app = explorer
    tools = Tools.new(app)
    name = "AtlasConsole"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    color = Color("020812d9")
    hide()
    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.add_child(card)
    card.custom_minimum_size = Vector2(744,0)
    var frame := app.ui.block(Color("0c1726"),16) as StyleBoxFlat
    frame.content_margin_top = 22
    frame.content_margin_bottom = 22
    frame.content_margin_left = 26
    frame.content_margin_right = 26
    card.add_theme_stylebox_override("panel",frame)
    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation",12)
    card.add_child(page)
    var header := HBoxContainer.new()
    page.add_child(header)
    var title := Label.new()
    title.text = "A T L A S    /    Observatory"
    title.add_theme_color_override("font_color",HUD.MINT)
    title.add_theme_font_size_override("font_size",21)
    title.size_flags_horizontal = SIZE_EXPAND_FILL
    header.add_child(title)
    header.add_child(button("Close    Esc",close))
    context.add_theme_color_override("font_color",HUD.SOFT)
    context.add_theme_font_size_override("font_size",14)
    page.add_child(context)
    history.custom_minimum_size = Vector2(0,260)
    history.scroll_following = true
    history.selection_enabled = true
    history.add_theme_font_size_override("normal_font_size",17)
    history.add_theme_constant_override("line_separation",4)
    var background := app.ui.block(Color("060f1e")) as StyleBoxFlat
    background.content_margin_top = 14
    background.content_margin_bottom = 14
    history.add_theme_stylebox_override("normal",background)
    page.add_child(history)
    var shortcuts := HBoxContainer.new()
    page.add_child(shortcuts)
    for hint in ["Where am I?", "Compare Ceres and Vesta", "Find eclipses"]:
        shortcuts.add_child(button(hint,submit.bind(hint)))
    action = button("Show it",follow_up)
    shortcuts.add_child(action)
    cancel_button = button("Cancel",submit.bind("Cancel"))
    shortcuts.add_child(cancel_button)
    progress.add_theme_font_size_override("font_size",14)
    progress.add_theme_color_override("font_color",HUD.SOFT)
    page.add_child(progress)
    var input_row := HBoxContainer.new()
    page.add_child(input_row)
    entry.size_flags_horizontal = SIZE_EXPAND_FILL
    entry.max_length = 160
    entry.custom_minimum_size.y = 44
    entry.placeholder_text = "Try “Fly to Ceres” or type “help”"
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
    tools.cancel()
    tools.best.clear()
    tools.comparison.clear()
    history.clear()
    print_line("ATLAS",Tools.HELP)

func print_line(speaker: String, message: String) -> void:
    if history.get_parsed_text().length() > 12000:
        history.clear()
    history.push_color(HUD.MINT if speaker == "ATLAS" else HUD.GOLD)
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
    context.text = "JPL Horizons   /   %s   %s     •     Clock held     •     Offline commands" % [
        app.ephemeris.date,Tools.stamp(app.day)]
    show()
    refresh()
    entry.grab_focus()

func close() -> void:
    if not visible: return
    if tools.job != null:
        tools.cancel()
        print_line("ATLAS","Scan cancelled when you closed the panel.")
    entry.clear()
    get_viewport().gui_release_focus()
    hide()
    if not app.watching and not tools.changed_view: Input.mouse_mode = mouse_mode

func _input(event: InputEvent) -> void:
    if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        close()

func follow_up() -> void:
    submit(action.text)

func refresh() -> void:
    var scanning := tools.job != null
    cancel_button.visible = scanning
    var view_ready := not tools.best.is_empty() and tools.current()
    action.text = "Show it" if view_ready else "Return"
    action.visible = not scanning and (view_ready or not app.eclipse_return_state.is_empty())
    progress.text = "Searching for eclipses…" if scanning else "Type a command and press Enter. Closing the panel cancels an unfinished scan."

func submit(text: String) -> void:
    if not visible or text.strip_edges().is_empty(): return
    entry.clear()
    print_line("YOU",text)
    var command := Tools.parse(text)
    var reply := tools.execute(command)
    print_line("ATLAS",reply)
    if app.travel.is_traveling() or tools.changed_view:
        close()
        return
    refresh()
    entry.grab_focus()

func _process(_delta: float) -> void:
    if not visible or tools.job == null: return
    var reply := tools.advance()
    if reply.is_empty():
        var job = tools.job
        progress.text = "Scanning %d moons    /    %d%%    /    Esc to cancel" % [
            job.satellites.size(), job.percent_complete()]
        return
    print_line("ATLAS",reply)
    if tools.changed_view:
        close()
    else:
        refresh()
