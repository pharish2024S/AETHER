extends ColorRect

const Chart = preload("res://world/orbit_chart.gd")
const Belt = preload("res://world/belt_snapshot.gd")
const IDS := ["sun","mercury","venus","earth","mars","jupiter","saturn","uranus","neptune"]
const OUTER_IDS := ["pluto","haumea","makemake","eris"]
const ASTEROID_IDS := ["ceres", "vesta"]
const COLORS := ["ffca70","c5b7ab","eab37c","74c0ff","fc8866","e6bb97","edce91","86e1e5","7895ff"]
const MINT := Color("79e6cf")
const INK := Color("ecf3fc")
const SOFT := Color("a9bed6")
const AU := 149597870.7
var app
var chart := Chart.new()
var belt := Belt.new()
var kuiper := Belt.new()
var outer := false
var outer_button: Button
var scout_heading: Label
var sample_set: Belt:
    get: return kuiper if outer else belt
var reference_id: String:
    get: return "neptune" if outer else "mars"
var positions: Dictionary = {}
var trace := PackedVector3Array()
var paths: Dictionary = {}
var world_points: Dictionary = {}
var fits: Dictionary = {}
var play: Button
var back: Button
var tilt_button: Button
var preview_days := 0.0
var playing := false
var accumulated := 0.0
var base_label := ""
var snapshot: Dictionary = {}
var featured: Dictionary = {}
var buttons: Dictionary = {}
var selected := "earth"
var rock := -1
var fly: Button
var scout: Button
var source: Label
var clock_note: Label
var title: Label
var info: Label
var badge: Label
var scout_info: Label
var restore_mouse := false

func _label(x: int,y: int,caption: String,px: int,tint: Color) -> Label:
    var label := Label.new()
    label.position = Vector2(x,y)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.text = caption
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",tint)
    add_child(label)
    return label

func _button(x:int,y:int,w:int,h:int,caption:String,action:Callable,primary:=false) -> Button:
    var button := Button.new()
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size",15)
    for state in ["normal","hover","pressed","disabled"]:
        var bg := Color("122137") if state=="normal" else Color("243e55")
        if primary:
            bg = MINT if state=="normal" else Color("b2f5e7")
        if state=="disabled":
            bg = Color("17283b")
        button.add_theme_stylebox_override(state,app.ui.block(bg))
    for key in ["font_color","font_hover_color","font_pressed_color"]:
        button.add_theme_color_override(key,Color("09201f") if primary else INK)
    button.add_theme_color_override("font_disabled_color",SOFT)
    button.position = Vector2(x,y)
    button.size = Vector2(w,h)
    button.text = caption
    button.pressed.connect(action)
    add_child(button)
    return button

func setup(explorer) -> void:
    app = explorer
    kuiper.source_file = "res://assets/nasa/kuiper.json"
    size = Vector2(1200,750)
    color = Color("070f1d")
    hide()
    _label(34,20,"A E T H E R    /    SOLAR SYSTEM",16,MINT)
    source = _label(34,48,"",14,SOFT)
    tilt_button = _button(338,24,96,40,"Tilt    R",toggle_tilt)
    _button(443,24,108,40,"Planets",preset.bind(7.0))
    _button(560,24,78,40,"Inner",preset.bind(142.0))
    _button(647,24,108,40,"Main belt",preset.bind(67.0))
    outer_button = _button(764,24,110,40,"Outer",show_outer)
    _button(884,24,48,40,"−",chart.zoom_center.bind(0.67))
    _button(942,24,48,40,"+",chart.zoom_center.bind(1.5))
    _button(1016,24,150,40,"Close    Esc",close)
    _label(34,96,"D E S T I N A T I O N S",12,SOFT)
    for i in IDS.size():
        var id: String = IDS[i]
        var b := _button(32,126+41*i,208,35,"    "+id.capitalize(),choose.bind(id))
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        buttons[id] = b
        _label(44,130+41*i,"●",16,Color(COLORS[i]))
    scout_heading = _label(34,520,"A T L A S   /   M A R S",13,MINT)
    scout_info = _label(34,547,"",14,SOFT)
    scout = _button(32,596,208,38,"Locate nearest",_locate)
    chart.position = Vector2(262,88)
    chart.size = Vector2(904,500)
    chart.clip_contents = true
    chart.map = self
    add_child(chart)
    play = _button(262,599,124,36,"Play   5 d/s",toggle_play)
    back = _button(394,599,84,36,"Reset",reset_time)
    for name in ["Ceres","Pallas","Vesta","Hygiea"]:
        var x := 486+172*featured.size()
        featured[name] = _button(x,599,164,36,name,_feature_pressed.bind(featured.size()))
    _label(34,668,"Wheel to zoom   /   Drag to pan",13,SOFT)
    _label(34,696,"Right drag to rotate",13,SOFT)
    clock_note = _label(640,719,"",12,MINT)
    badge = _label(282,660,"",12,MINT)
    title = _label(282,684,"",23,INK)
    info = _label(640,664,"",15,SOFT)
    fly = _button(952,666,214,50,"Fly",launch,true)

func _feature_pressed(index: int) -> void:
    inspect_name(featured.keys()[index])

func _set_outer(value: bool) -> void:
    if outer==value:
        return
    outer = value
    var row := featured.values()
    featured.clear()
    var labels := ["Pluto","Haumea","Makemake","Eris"] if outer else ["Ceres","Pallas","Vesta","Hygiea"]
    for i in labels.size():
        var button: Button = row[i]
        button.text = labels[i]
        button.disabled = not outer and labels[i].to_lower() not in ASTEROID_IDS and not belt.feature_index.has(labels[i])
        featured[labels[i]] = button
    outer_button.add_theme_color_override("font_color",MINT if outer else INK)
    scout_heading.text = "A T L A S   /   N E P T U N E" if outer else "A T L A S   /   M A R S"
    _refresh_scout()

func _refresh_scout() -> void:
    scout.disabled = sample_set.nearest<0
    var caption := "Estimated nearest" if preview_days>0.0 else "Nearest in this sample"
    scout_info.text = "No belt data" if scout.disabled else "%s\n%.4f AU from %s" % [caption,sample_set.distance,reference_id.capitalize()]

func show_outer() -> void:
    choose("pluto",false)
    chart.frame(Vector2.ZERO,3.8)

func open() -> void:
    if visible or app.directory.visible or app.earth_mode or app.travel.is_traveling() or app.navigation_settings.visible or app.ui.solar_image.visible:
        return
    restore_mouse = Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
    app.navigation.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _set_outer(false)
    fits.clear()
    paths.clear()
    for id in IDS + ASTEROID_IDS + OUTER_IDS:
        var point = app.simulation.position_of(id)
        world_points[id] = Vector3(point.x/AU,point.y/AU,point.z/AU)
        if id!="sun":
            var fit := preload("res://world/map_orbit.gd").new()
            fit.setup(app,id)
            fits[id] = fit
            paths[id] = fit.outline()
    snapshot = world_points.duplicate()
    var jd := 2461200.5 + float(app.day)
    source.text = "Sandbox    /    Simulated day %.2f" % app.day
    if app.dated:
        jd = 2440587.5 + app.simulation.observation_unix_seconds()/86400.0
        source.text = "JPL Horizons    /    "+app.simulation.context.utc_timestamp(app.simulation.observation_unix_seconds()).replace("T"," ")+" UT"
    belt.sample(jd,app.simulation.position_of("mars"))
    kuiper.sample(jd,app.simulation.position_of("neptune"))
    kuiper.prepare_preview()
    base_label = source.text
    preview_days = 0.0
    accumulated = 0.0
    back.disabled = true
    belt.prepare_preview()
    for label in featured:
        featured[label].disabled = false if label.to_lower() in ASTEROID_IDS else not belt.feature_index.has(label)
    _refresh_scout()
    var id: String = app.selected_destination_id
    if id not in IDS and id not in ASTEROID_IDS and id not in OUTER_IDS:
        id = app.Catalog.get_body(id).get("parent_id","sun")
    chart.reset()
    chart.orient(0.0,0.0)
    show()
    choose(id if id in IDS or id in ASTEROID_IDS or id in OUTER_IDS else "sun",id in OUTER_IDS)
    playing = true
    play.text = "Pause"
    _update_time_label()

func close() -> void:
    reset_time()
    if restore_mouse:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    hide()

func _input(event: InputEvent) -> void:
    if not visible or not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode in [KEY_ESCAPE,KEY_B]:
        close()
    elif event.keycode == KEY_R:
        toggle_tilt()
    elif event.keycode == KEY_SPACE:
        toggle_play()
    elif event.keycode == KEY_ENTER:
        launch()
    get_viewport().set_input_as_handled()

func preset(px:float) -> void:
    if outer:
        _set_outer(false)
        choose("sun",false)
    chart.frame(Vector2.ZERO,px)

func choose(id:String,reveal:=true) -> void:
    if id not in IDS and id not in ASTEROID_IDS and id not in OUTER_IDS:
        return
    if id in OUTER_IDS:
        _set_outer(true)
    elif id in ASTEROID_IDS or reveal:
        _set_outer(false)
    selected = id
    rock = -1
    title.text = id.capitalize()
    _update_details()
    fly.text = "Fly to "+id.capitalize()
    fly.disabled = false
    _highlight(id.capitalize())
    if reveal:
        var px := clampf(205.0/maxf(world_points[id].length(),1.5),1.8 if outer else 7.0,145.0)
        chart.frame(Vector2.ZERO,px)
    chart.queue_redraw()

func _highlight(label: String) -> void:
    for key in buttons:
        buttons[key].add_theme_color_override("font_color",MINT if key==label.to_lower() else INK)
    for key in featured:
        featured[key].add_theme_color_override("font_color",MINT if key==label else INK)

func _update_details() -> void:
    if rock >= 0:
        badge.text = "MAP ONLY    /    JPL SBDB"
        info.text = "Period    %.1f days\nSun distance    %.3f AU" % [
            sample_set.orbits[rock].orbital_period_seconds / 86400.0, sample_set.points[rock].length()]
    else:
        var radius: float = app.Catalog.get_body(selected).physical.radius_km
        badge.text = "FLIGHT DESTINATION"
        if selected in OUTER_IDS:
            badge.text = "NEW HORIZONS   /   SOUTH CAP ESTIMATED" if selected=="pluto" else "ILLUSTRATED SURFACE"
        info.text = "Radius    %d km\nSun distance    %.3f AU" % [roundi(radius),world_points[selected].length()]
    clock_note.text = "Flights use the original time" if preview_days > 0.0 and rock < 0 else ""

func _update_time_label() -> void:
    if preview_days == 0.0:
        source.text = base_label
        return
    var state := "5 d/s" if playing else "Paused"
    source.text = "Estimate    /    +%.2f days    /    %s" % [preview_days,state]

func rock_xy(index:int) -> Vector2:
    var p: Vector3 = sample_set.points[index]
    return chart.flatten(p)

func select_rock(index:int) -> void:
    if index<0 or index>=sample_set.points.size():
        return
    rock = index
    chart.queue_redraw()
    _highlight(sample_set.names[index].get_slice(" ",1))
    title.text = sample_set.names[index]
    var orbit: Dictionary = sample_set.orbits[index]
    trace.clear()
    # Draw the selected orbital ellipse, projected along the ecliptic pole.
    for step in 181:
        var p = Belt.Math.orbit_position(orbit,orbit.orbital_period_seconds*step/180.0)
        trace.append(Vector3(p.x/AU,p.y/AU,p.z/AU))
    _update_details()
    fly.text = "Map only"
    fly.disabled = true

func inspect_name(label:String) -> void:
    var body_id := label.to_lower()
    if body_id in OUTER_IDS:
        choose(body_id)
        return
    if body_id in ASTEROID_IDS:
        choose(body_id)
        chart.frame(Vector2.ZERO,62.0)
        return
    if not belt.feature_index.has(label):
        return
    select_rock(belt.feature_index[label])
    chart.frame(Vector2.ZERO,62.0)

func _locate() -> void:
    if sample_set.nearest<0:
        return
    select_rock(sample_set.nearest)
    var a := rock_xy(rock)
    var b: Vector2 = positions[reference_id]
    # Fit both endpoints in the smaller dimension, even when tilted.
    chart.frame((a+b)*0.5,clampf(350.0/maxf(a.distance_to(b),0.01),1.8,680.0))

func launch() -> void:
    if not visible or rock>=0:
        return
    close()
    app.ui.visible = true
    app.travel_destination(selected)

func toggle_tilt() -> void:
    if chart.tilt!=0 or chart.yaw!=0:
        chart.orient(0,0)
    else:
        chart.orient(0,deg_to_rad(58.0))

func update_projection() -> void:
    positions.clear()
    # The chart projects flyable asteroids separately from the nine primary bodies.
    for id in IDS:
        positions[id] = chart.flatten(world_points[id])
    tilt_button.text = "Top    R" if chart.tilt!=0 or chart.yaw!=0 else "Tilt    R"
    chart.queue_redraw()

func toggle_play() -> void:
    if preview_days==0 and not playing:
        belt.prepare_preview()
    playing = not playing
    play.text = "Pause" if playing else "Play   5 d/s"
    if playing and preview_days==0.0:
        advance_preview(0.01)
    _update_time_label()

func reset_time() -> void:
    playing = false
    accumulated = 0.0
    play.text = "Play   5 d/s"
    if preview_days<=0.0:
        return
    preview_days = 0.0
    belt.preview(0.0,Vector3(snapshot.mars.x*AU,snapshot.mars.y*AU,snapshot.mars.z*AU))
    kuiper.preview(0.0,snapshot.neptune*AU)
    world_points = snapshot.duplicate()
    source.text = base_label
    back.disabled = true
    _refresh_scout()
    update_projection()
    if rock>=0:
        select_rock(rock)
    else:
        choose(selected,false)

func advance_preview(days:float) -> void:
    preview_days += days
    for id in fits:
        world_points[id] = fits[id].at(preview_days)
    var displayed_mars: Vector3 = Vector3(world_points.mars.x*AU,world_points.mars.y*AU,world_points.mars.z*AU)
    belt.preview(preview_days,displayed_mars)
    _update_time_label()
    kuiper.preview(preview_days,world_points.neptune*AU)
    _refresh_scout()
    back.disabled = false
    _update_details()
    update_projection()

func _process(delta:float) -> void:
    if not visible or not playing:
        return
    accumulated += delta
    if accumulated>=1.0/20.0:
        advance_preview(5.0*accumulated)
        accumulated = 0.0
