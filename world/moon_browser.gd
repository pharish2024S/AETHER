extends ColorRect

const Catalog = preload("res://world/celestial_catalog.gd")
const EclipseScout = preload("res://atlas/eclipse_scout.gd")
const INK := Color("ecf3fc")
const SOFT := Color("adbed3")
const MINT := Color("79e6cf")
const LINE := Color("283b52")
const PANEL := Color("0c1726")
const CARD := Color("121f32")
const SYSTEMS := ["All systems","Earth","Mars","Jupiter","Saturn","Uranus","Neptune","Pluto"]

var app
var records: Array = []
var query := LineEdit.new()
var system := OptionButton.new()
var flights := CheckButton.new()
var results := ItemList.new()
var count_label: Label
var title_label: Label
var detail: Label
var fly: Button
var scan: Button
var cancel: Button
var eclipse_results: VBoxContainer
var scan_status: Label
var return_button: Button
var tabs := TabContainer.new()
var scan_job: EclipseScout.Job
var scan_token := 0
var scan_key := ""
var scan_result_key := ""
var scan_results: Array[Dictionary] = []
var scan_cache: Dictionary = {}
var has_eclipse_return := false
var selected_id := ""
var restore_mouse := false

func _style_panel(panel: Control, color: Color = PANEL, radius: int = 12) -> void:
    panel.add_theme_stylebox_override("panel", app.ui.block(color, radius))

func _label(text: String, size: int, color: Color = INK) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return label

func _button(text: String, primary: bool = false) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0, 40)
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 14)
    var normal := MINT if primary else Color("19293e")
    var hover := Color("b2f5e7") if primary else Color("29405a")
    for state in ["normal", "hover", "pressed", "disabled"]:
        var color := normal
        if state == "hover" or state == "pressed": color = hover
        if state == "disabled": color = Color("162337")
        button.add_theme_stylebox_override(state, app.ui.block(color, 8))
    button.add_theme_color_override("font_color", Color("08211f") if primary else INK)
    button.add_theme_color_override("font_hover_color", Color("08211f") if primary else INK)
    button.add_theme_color_override("font_pressed_color", Color("08211f") if primary else INK)
    return button

func _margin(child: Control, horizontal: int = 14, vertical: int = 12) -> MarginContainer:
    var wrapper := MarginContainer.new()
    wrapper.add_theme_constant_override("margin_left", horizontal)
    wrapper.add_theme_constant_override("margin_right", horizontal)
    wrapper.add_theme_constant_override("margin_top", vertical)
    wrapper.add_theme_constant_override("margin_bottom", vertical)
    wrapper.add_child(child)
    return wrapper

func setup(explorer) -> void:
    app = explorer
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    color = Color("020813eb")
    hide()
    var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nasa/moons.json"))
    if data is Array: records = data

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(1000, 620)
    panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _style_panel(panel, Color("0c1726f8"), 16)
    center.add_child(panel)
    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 12)
    panel.add_child(_margin(page, 26, 22))

    var header := HBoxContainer.new()
    header.custom_minimum_size.y = 54
    header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var heading := VBoxContainer.new()
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_child(_label("A E T H E R   /   MOON DIRECTORY", 13, MINT))
    heading.add_child(_label("Explore the moons", 29, INK))
    header.add_child(heading)
    var close_button := _button("Close   Esc")
    close_button.custom_minimum_size = Vector2(126, 42)
    close_button.pressed.connect(close)
    header.add_child(close_button)
    page.add_child(header)

    var filters := HBoxContainer.new()
    filters.add_theme_constant_override("separation", 10)
    query.placeholder_text = "Search by name, planet or designation"
    query.clear_button_enabled = true
    query.custom_minimum_size.x = 300
    query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    query.add_theme_font_size_override("font_size", 14)
    query.add_theme_stylebox_override("normal", app.ui.block(Color("101d2f"), 8))
    query.add_theme_stylebox_override("focus", app.ui.block(Color("142740"), 8))
    filters.add_child(query)
    for parent in SYSTEMS: system.add_item(parent)
    system.custom_minimum_size.x = 160
    for state in ["normal", "hover", "pressed"]:
        system.add_theme_stylebox_override(state, app.ui.block(Color("19293e") if state == "normal" else Color("29405a"), 8))
    system.add_theme_color_override("font_color", INK)
    filters.add_child(system)
    flights.text = "Flyable only"
    flights.custom_minimum_size.x = 145
    flights.add_theme_color_override("font_color", SOFT)
    filters.add_child(flights)
    page.add_child(filters)

    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    tabs.custom_minimum_size.y = 390
    tabs.add_theme_color_override("font_selected_color", MINT)
    tabs.add_theme_color_override("font_unselected_color", SOFT)
    tabs.add_theme_color_override("font_hovered_color", INK)
    page.add_child(tabs)
    _build_overview_tab()
    _build_atlas_tab()

    query.text_changed.connect(func(_s): refresh())
    query.text_submitted.connect(func(_s): _launch())
    system.item_selected.connect(func(_i): refresh())
    flights.toggled.connect(func(_state): refresh())
    results.item_selected.connect(_select)
    results.item_activated.connect(func(i): _select(i); _launch())

func _build_overview_tab() -> void:
    var overview := VBoxContainer.new()
    overview.add_theme_constant_override("separation", 8)
    overview.name = "Overview"
    tabs.add_child(overview)
    count_label = _label("", 14, MINT)
    overview.add_child(count_label)
    var columns := HBoxContainer.new()
    columns.add_theme_constant_override("separation", 14)
    columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
    overview.add_child(columns)

    var list_panel := PanelContainer.new()
    list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_panel.size_flags_stretch_ratio = 1.05
    _style_panel(list_panel, CARD, 10)
    var list_margin := MarginContainer.new()
    for side in ["left", "right", "top", "bottom"]: list_margin.add_theme_constant_override("margin_" + side, 8)
    list_panel.add_child(list_margin)
    results.add_theme_constant_override("v_separation", 5)
    results.add_theme_color_override("font_color", INK)
    results.add_theme_stylebox_override("panel", app.ui.block(CARD))
    results.size_flags_vertical = Control.SIZE_EXPAND_FILL
    list_margin.add_child(results)
    columns.add_child(list_panel)

    var selected_panel := PanelContainer.new()
    selected_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    selected_panel.size_flags_stretch_ratio = 0.95
    _style_panel(selected_panel, PANEL, 10)
    var selected_margin := MarginContainer.new()
    selected_margin.add_theme_constant_override("margin_left", 18)
    selected_margin.add_theme_constant_override("margin_right", 18)
    selected_margin.add_theme_constant_override("margin_top", 16)
    selected_margin.add_theme_constant_override("margin_bottom", 14)
    selected_panel.add_child(selected_margin)
    var selected_box := VBoxContainer.new()
    selected_box.add_theme_constant_override("separation", 8)
    selected_margin.add_child(selected_box)
    selected_box.add_child(_label("SELECTED  /  JPL", 12, MINT))
    title_label = _label("", 26, INK)
    selected_box.add_child(title_label)
    detail = _label("", 15, SOFT)
    detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
    selected_box.add_child(detail)
    fly = _button("Fly to selected", true)
    fly.pressed.connect(_launch)
    selected_box.add_child(fly)
    columns.add_child(selected_panel)

func _build_atlas_tab() -> void:
    var atlas := VBoxContainer.new()
    atlas.add_theme_constant_override("separation", 10)
    atlas.name = "ATLAS Eclipses"
    tabs.add_child(atlas)
    var intro := VBoxContainer.new()
    intro.add_child(_label("ATLAS ECLIPSE SCOUT", 12, MINT))
    intro.add_child(_label("Which moon should I visit to see its parent block the Sun?", 19, INK))
    intro.add_child(_label("Geometric estimates from the bundled Horizons day; flyable satellites only.", 13, SOFT))
    atlas.add_child(intro)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 8)
    scan = _button("Scan eclipses", true)
    scan.custom_minimum_size.x = 170
    scan.pressed.connect(_start_scan)
    actions.add_child(scan)
    cancel = _button("Cancel scan")
    cancel.custom_minimum_size.x = 150
    cancel.disabled = true
    cancel.pressed.connect(_cancel_scan)
    actions.add_child(cancel)
    scan_status = _label("Select a parent and scan the remaining day.", 13, SOFT)
    scan_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scan_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    actions.add_child(scan_status)
    atlas.add_child(actions)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    var card_list := VBoxContainer.new()
    card_list.add_theme_constant_override("separation", 8)
    card_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    eclipse_results = card_list
    scroll.add_child(card_list)
    atlas.add_child(scroll)
    var footer := HBoxContainer.new()
    return_button = _button("Return to previous")
    return_button.visible = has_eclipse_return
    return_button.pressed.connect(_return_from_eclipse)
    footer.add_child(return_button)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(spacer)
    atlas.add_child(footer)

func open() -> void:
    if visible or app.earth_mode or app.navigation_settings.visible or app.travel.is_traveling() or app.ui.solar_image.visible:
        return
    restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    app.navigation.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    query.text = ""
    system.select(0)
    flights.set_pressed_no_signal(false)
    tabs.current_tab = 0
    show()
    _cancel_scan()
    _clear_cards()
    scan.disabled = not app.dated
    scan_status.text = "Select a parent and scan the remaining day." if app.dated else "Switch to JPL mode to scan eclipses."
    return_button.visible = has_eclipse_return
    refresh()
    query.grab_focus()

func close() -> void:
    _cancel_scan()
    get_viewport().gui_release_focus()
    if restore_mouse: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    hide()

func _process(_delta: float) -> void:
    if not visible or scan_job == null: return
    if not app.dated:
        _cancel_scan()
        return
    if scan_job.step(72):
        var token: int = scan_token
        var completed: Array[Dictionary] = scan_job.results()
        scan_job = null
        cancel.disabled = true
        scan.disabled = false
        if token == scan_token:
            scan_results = completed
            scan_cache[scan_key] = completed
            scan_result_key = scan_key
            _show_eclipse_results(completed)
    else:
        scan_status.text = "Scanning %d moons    /    %d%%" % [scan_job.satellites.size(),scan_job.percent_complete()]

func _input(event: InputEvent) -> void:
    if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        close()
        get_viewport().set_input_as_handled()

func refresh() -> void:
    if not scan_result_key.is_empty() and scan_result_key != _current_scan_key():
        scan_result_key = ""
        scan_results = []
        _clear_cards()
        if scan_status: scan_status.text = "Previous scan discarded because the directory filter changed."
    if scan_job != null and scan_key != _current_scan_key():
        _cancel_scan()
        _clear_cards()
        scan_status.text = "Scan cancelled because the directory filter changed."
    results.clear()
    var needle := query.text.strip_edges().to_lower().replace(" ", "")
    var available := 0
    for ready in [true, false]:
        for row in records:
            var id: String = row[1].to_lower()
            if ready != Catalog.BODIES.has(id) or (not ready and flights.button_pressed): continue
            if system.selected > 0 and row[0] != SYSTEMS[system.selected]: continue
            var terms: String = "%s|%s|%s" % [row[0], row[1], row[2]]
            if not needle.is_empty() and not terms.to_lower().replace(" ", "").contains(needle): continue
            var idx := results.add_item("%s    /    %s" % [row[1], row[0]])
            results.set_item_metadata(idx, row)
            if ready:
                available += 1
                results.set_item_custom_fg_color(idx, MINT)
    count_label.text = "%d matches    /    %d flyable" % [results.item_count, available]
    if results.item_count:
        results.select(0)
        results.ensure_current_is_visible()
        _select(0)
    else:
        selected_id = ""
        title_label.text = "No matches"
        detail.text = "Try a different system or name."
        fly.text = "No destination"
        fly.disabled = true

func _current_scan_key() -> String:
    return "%s|%s|%s|%.6f" % [str(system.selected), flights.button_pressed, query.text.to_lower(), app.day]

func _scan_ids() -> Array[String]:
    var ids: Array[String] = []
    var needle := query.text.strip_edges().to_lower().replace(" ", "")
    for row in records:
        var id: String = str(row[1]).to_lower()
        if not Catalog.BODIES.has(id): continue
        if system.selected > 0 and row[0] != SYSTEMS[system.selected]: continue
        var terms: String = "%s|%s|%s" % [row[0], row[1], row[2]]
        if not needle.is_empty() and not terms.to_lower().replace(" ", "").contains(needle): continue
        ids.append(id)
    return ids

func _start_scan() -> void:
    if not app.dated or scan_job != null: return
    var ids := _scan_ids()
    scan_key = _current_scan_key()
    scan_token += 1
    _clear_cards()
    scan_results = []
    if scan_cache.has(scan_key):
        scan_results = scan_cache[scan_key]
        scan_result_key = scan_key
        _show_eclipse_results(scan_results)
        return
    if ids.is_empty() or app.day >= 1.0:
        scan_status.text = "No flyable moons in the remaining interval."
        return
    scan_job = EclipseScout.Job.new(ids, app.day, 1.0, Callable(app.ephemeris, "position"))
    scan.disabled = true
    cancel.disabled = false
    scan_status.text = "Scanning %d flyable moons at 2-minute cadence..." % ids.size()

func _cancel_scan() -> void:
    scan_token += 1
    if scan_job != null: scan_job.cancel()
    scan_job = null
    if is_instance_valid(cancel): cancel.disabled = true
    if is_instance_valid(scan): scan.disabled = not app.dated
    if is_instance_valid(scan_status) and visible and app.dated: scan_status.text = "Scan cancelled."

func _clear_cards() -> void:
    if not is_instance_valid(eclipse_results): return
    for child in eclipse_results.get_children(): child.queue_free()

func _show_eclipse_results(found: Array[Dictionary]) -> void:
    _clear_cards()
    if found.is_empty():
        scan_status.text = "No geometric eclipse matches before midnight UT."
        return
    scan_status.text = "Top %d geometric estimates; ranked by coverage, duration, then ID." % found.size()
    for event in found:
        var moon: String = str(Catalog.get_body(str(event.moon_id)).get("name", event.moon_id))
        var parent: String = str(Catalog.get_body(str(event.parent_id)).get("name", event.parent_id))
        var card := PanelContainer.new()
        card.custom_minimum_size.y = 88
        _style_panel(card, CARD, 9)
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        card.add_child(_margin(row, 14, 10))
        var copy := VBoxContainer.new()
        copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        copy.add_child(_label("%s  /  %s" % [moon, parent], 17, INK))
        var kind: String = str(event.kind).to_upper() + " COVERAGE"
        var duration: float = float(event.duration_seconds)
        var span := "%dm" % roundi(duration / 60.0) if duration < 3600.0 else "%0.1fh" % (duration / 3600.0)
        copy.add_child(_label("%s eclipse   •   %.0f%% coverage   •   Peak %s   •   Duration %s" % [kind.capitalize(),
            float(event.coverage) * 100.0, _ut(float(event.peak_day)), span], 13, MINT))
        copy.add_child(_label("Geometric estimate  •  %s" % str(event.reason), 12, SOFT))
        row.add_child(copy)
        var view := _button("View Eclipse", true)
        view.custom_minimum_size = Vector2(126, 38)
        view.pressed.connect(_view_eclipse.bind(event))
        row.add_child(view)
        eclipse_results.add_child(card)

func _ut(day_value: float) -> String:
    var total := clampi(roundi(day_value * 86400.0), 0, 86400)
    return "%02d:%02d UT" % [total / 3600, (total / 60) % 60]

func _view_eclipse(event: Dictionary) -> void:
    close()
    app.frame_eclipse(str(event.moon_id), float(event.peak_day))

func _select_eclipse(index: int) -> void:
    if index >= 0 and index < scan_results.size(): _view_eclipse(scan_results[index])

func _return_from_eclipse() -> void:
    close()
    app.return_from_eclipse()

func _select(index: int) -> void:
    var row: Array = results.get_item_metadata(index)
    title_label.text = row[1]
    selected_id = row[1].to_lower()
    detail.text = "Orbits %s" % row[0]
    if not row[3].is_empty(): detail.text += "    /    Discovered %s" % row[3]
    if not row[2].is_empty() and row[1] != row[2]: detail.text += "\n" + row[2]
    var body: Dictionary = Catalog.get_body(selected_id)
    fly.disabled = body.is_empty()
    if fly.disabled:
        detail.text += "\n\nCatalog entry only.\nNo flight data in this build."
        fly.text = "Catalog only"
        return
    var art := "Existing AETHER map"
    if selected_id in Catalog.Moons.FLIGHTS:
        art = "Illustrated surface" if body.rendering.illustrated else "NASA model artwork"
    detail.text += "\n\nRadius    %.2f km\nOrbit    %.3f days\n%s" % [
        body.physical.radius_km, body.orbit.orbital_period_seconds / 86400.0, art]
    fly.text = "Fly to " + row[1]

func _launch() -> void:
    if visible and not fly.disabled and Catalog.BODIES.has(selected_id):
        close()
        app.travel_destination(selected_id)
