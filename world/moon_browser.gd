extends ColorRect

const Catalog = preload("res://world/celestial_catalog.gd")
const INK := Color("ecf3fc")
const SOFT := Color("adbed3")
const MINT := Color("79e6cf")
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
var fly := Button.new()
var selected_id := ""
var restore_mouse := false

func _place(control: Control, x: int, y: int, w: int, h: int) -> void:
    add_child(control)
    control.position = Vector2(x,y)
    control.size = Vector2(w,h)

func _label(x: int,y: int,caption: String,px: int,tint: Color) -> Label:
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",tint)
    _place(label,x,y,0,0)
    return label

func setup(explorer) -> void:
    app = explorer
    size = Vector2(1200,750)
    color = Color("020813eb")
    hide()
    var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nasa/moons.json"))
    if data is Array:
        records = data
    var panel := Panel.new()
    panel.add_theme_stylebox_override("panel",app.ui.block(Color("0c1726"),16))
    _place(panel,158,80,884,590)
    _label(194,111,"A E T H E R     /     M O O N   D I R E C T O R Y",14,MINT)
    _label(194,141,"Explore the moons",31,INK)
    var back := Button.new()
    back.text = "Close    Esc"
    back.pressed.connect(close)
    _place(back,878,112,128,40)
    query.placeholder_text = "Search by name, planet or designation"
    query.clear_button_enabled = true
    _place(query,194,205,410,42)
    for parent in SYSTEMS:
        system.add_item(parent)
    _place(system,616,205,180,42)
    flights.text = "Flyable only"
    _place(flights,816,205,190,42)
    count_label = _label(194,268,"",14,MINT)
    results.add_theme_constant_override("v_separation",9)
    results.add_theme_color_override("font_color",INK)
    results.add_theme_stylebox_override("panel",app.ui.block(Color("121f32")))
    _place(results,194,299,413,332)
    _label(647,307,"S E L E C T E D    /    J P L",13,MINT)
    title_label = _label(647,338,"",26,INK)
    detail = _label(647,390,"",16,SOFT)
    detail.add_theme_constant_override("line_spacing",6)
    _place(fly,647,580,350,50)
    fly.add_theme_stylebox_override("normal",app.ui.block(MINT))
    fly.add_theme_color_override("font_color",Color("08211f"))
    fly.pressed.connect(_launch)
    query.text_changed.connect(func(_s): refresh())
    query.text_submitted.connect(func(_s): _launch())
    system.item_selected.connect(func(_i): refresh())
    flights.toggled.connect(func(_state): refresh())
    results.item_selected.connect(_select)
    results.item_activated.connect(func(i): _select(i); _launch())

func open() -> void:
    if visible or app.earth_mode or app.navigation_settings.visible or app.travel.is_traveling() or app.ui.solar_image.visible:
        return
    restore_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    app.navigation.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    query.text = ""
    system.select(0)
    flights.set_pressed_no_signal(false)
    show()
    refresh()
    query.grab_focus()

func close() -> void:
    get_viewport().gui_release_focus()
    if restore_mouse:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    hide()

func _input(event: InputEvent) -> void:
    if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        close()
        get_viewport().set_input_as_handled()

func refresh() -> void:
    results.clear()
    var needle := query.text.strip_edges().to_lower().replace(" ","")
    var available := 0
    # Keep the directory separate from the set with positions and render assets.
    for ready in [true,false]:
        for row in records:
            var id: String = row[1].to_lower()
            if ready != Catalog.BODIES.has(id) or (not ready and flights.button_pressed):
                continue
            if system.selected > 0 and row[0] != SYSTEMS[system.selected]:
                continue
            var terms: String = "%s|%s|%s" % [row[0],row[1],row[2]]
            if not needle.is_empty() and not terms.to_lower().replace(" ","").contains(needle):
                continue
            var idx := results.add_item("%s    /    %s" % [row[1],row[0]])
            results.set_item_metadata(idx,row)
            if ready:
                available += 1
                results.set_item_custom_fg_color(idx,MINT)
    count_label.text = "%d matches    /    %d flyable" % [results.item_count,available]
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

func _select(index: int) -> void:
    var row: Array = results.get_item_metadata(index)
    title_label.text = row[1]
    selected_id = row[1].to_lower()
    detail.text = "Orbits %s" % row[0]
    if not row[3].is_empty():
        detail.text += "    /    Discovered %s" % row[3]
    if not row[2].is_empty() and row[1] != row[2]:
        detail.text += "\n"+row[2]
    var body := Catalog.get_body(selected_id)
    fly.disabled = body.is_empty()
    if fly.disabled:
        detail.text += "\n\nCatalog entry only.\nNo flight data in this build."
        fly.text = "Catalog only"
        return
    var art := "Existing AETHER map"
    if selected_id in Catalog.Moons.FLIGHTS:
        art = "Illustrated surface" if body.rendering.illustrated else "NASA model artwork"
    detail.text += "\n\nRadius    %.2f km\nOrbit    %.3f days\n%s" % [
        body.physical.radius_km,body.orbit.orbital_period_seconds/86400.0,art]
    fly.text = "Fly to "+row[1]

func _launch() -> void:
    if visible and not fly.disabled and Catalog.BODIES.has(selected_id):
        close()
        app.travel_destination(selected_id)
