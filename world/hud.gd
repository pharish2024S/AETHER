extends Control

const System = preload("res://world/jovian.gd")
const INK := Color("ecf3fc")
const SOFT := Color("adbed3")
const MINT := Color("79e6cf")
const GOLD := Color("ecbc82")
const LINE := Color("283b52")
var app
var time_label: Label
var speed_label: Label
var pause_button: Button
var mode_button: Button
var result_buttons: Array[Button] = []
var summary: Label
var status: Label
var replay_button: Button
var active: Label
var body_label: Label
var body_info: Label
var flight: Label
var instructions: Label
var map_labels: Array[Label] = []

func block(bg: Color, radius: int = 8) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.set_corner_radius_all(radius)
    s.content_margin_left = 13
    s.content_margin_right = 13
    return s

func panel(x: float, y: float, w: float, h: float) -> void:
    var c := Panel.new()
    c.position = Vector2(x, y)
    c.size = Vector2(w, h)
    c.add_theme_stylebox_override("panel", block(Color("0c1726f5"), 13))
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(c)

func label_at(x: float, y: float, title: String, px: int, tint: Color = INK) -> Label:
    var c := Label.new()
    c.position = Vector2(x, y)
    c.text = title
    c.add_theme_color_override("font_color", tint)
    c.add_theme_font_size_override("font_size", px)
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(c)
    return c

func button_at(x: int, y: int, w: int, h: int, title: String, action: Callable, primary: bool = false) -> Button:
    var b := Button.new()
    b.text = title
    b.size = Vector2(w,h)
    b.position = Vector2(x,y)
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 15)
    for state in ["normal","hover","pressed","disabled"]:
        var bg := Color("19293e")
        if state == "hover" or state == "pressed":
            bg = Color("29405a")
        if primary:
            bg = MINT if state == "normal" else Color("b2f5e7")
        b.add_theme_stylebox_override(state,block(bg))
    for key in ["font_color","font_hover_color","font_pressed_color"]:
        b.add_theme_color_override(key, Color("08211f") if primary else INK)
    b.pressed.connect(action)
    add_child(b)
    return b

func setup(sim) -> void:
    app = sim
    size = Vector2(1200,750)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    label_at(35,25,"A E T H E R",24)
    label_at(192,33,"01    /    JOVIAN SYSTEM",14,SOFT)
    button_at(505,20,190,43,"Earth and Moon    T",app.toggle_system)
    label_at(890,32,"SIMULATED ORBITS    /    NO REAL DATES",13,GOLD)
    label_at(35,118,"DESTINATIONS",13,MINT)
    body_label = label_at(35,148,"Jupiter",34)
    body_info = label_at(35,200,"Equatorial radius   71,492 km",14,SOFT)
    var names := ["Jupiter", "Io", "Europa", "Ganymede", "Callisto"]
    for i in names.size():
        var b := button_at(35,250+i*48,174,39,"Fly to   " + names[i],app.travel_focus.bind(i))
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    label_at(35,484,"INTERPLANETARY",11,SOFT)
    button_at(35,500,54,25,"Sun",app.travel_destination.bind("sun"))
    button_at(95,500,54,25,"Earth",app.travel_destination.bind("earth"))
    button_at(155,500,54,25,"Moon",app.travel_destination.bind("moon"))
    label_at(35,527,"CAMERA",13,MINT)
    flight = label_at(35,555,"",15)
    mode_button = button_at(35,589,174,39,"Free flight   F",app.toggle_view)
    panel(915,117,252,441)
    label_at(933,135,"A T L A S    /    SCOUT",14,MINT)
    label_at(933,164,"Double transits",23)
    summary = label_at(933,203,"",14,SOFT)
    for i in 3:
        var b := button_at(933,242+i*64,216,56,"",app.jump.bind(i))
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        result_buttons.append(b)
    button_at(933,445,216,42,"Scan from now   R",app.search,true)
    status = label_at(933,501,"",13,SOFT)
    active = label_at(0,546,"",17,MINT)
    active.size.x = 496
    active.position.x = 352
    active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    replay_button = button_at(510,581,180,41,"Replay transit   P",app.play_event,true)
    panel(251,636,698,69)
    time_label = label_at(274,656,"",20)
    button_at(443,650,49,40,"[",app.change_rate.bind(-1))
    pause_button = button_at(501,650,110,40,"Pause",app.toggle_pause)
    button_at(620,650,49,40,"]",app.change_rate.bind(1))
    speed_label = label_at(687,660,"",15,MINT)
    button_at(828,650,102,40,"Reset",app.home)
    instructions = label_at(100,716,"",14,SOFT)
    instructions.size.x = 1000
    instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    for m in System.MOONS:
        var tag := label_at(0,0,m.name,14)
        tag.add_theme_color_override("font_shadow_color",Color.BLACK)
        tag.add_theme_constant_override("shadow_offset_y",1)
        tag.add_theme_constant_override("shadow_outline_size",4)
        map_labels.append(tag)

func show_report(report: Dictionary, saved: bool) -> void:
    summary.text = "%d matches   /   %d days" % [report.events.size(),report.days]
    for i in 3:
        var b := result_buttons[i]
        b.visible = i < report.events.size()
        if b.visible:
            var event: Dictionary = report.events[i]
            b.text = "%d    %s\n      %s" % [i+1,event.pair,System.stamp(event.time)]
    status.text = "Best views ranked by\nspacing and duration." if saved else "Report save failed.\nViews still available."

func refresh() -> void:
    time_label.text = System.stamp(app.day)
    pause_button.text = "Play" if app.paused else "Pause"
    speed_label.text = "%.1f min / sec" % (app.SPEEDS[app.rate]*1440)
    flight.text = "Orbit camera" if app.watching else "Flight   /   %.2f radii/s" % app.fly_speed
    mode_button.text = "Free flight   F" if app.watching else "Observer   F"
    replay_button.visible = not app.replay.is_empty()
    active.text = "Select a match in ATLAS" if app.replay.is_empty() else app.replay.pair + "    /    " + System.stamp(app.replay.time)
    instructions.text = "Right drag   Orbit     /     Wheel   Zoom     /     F   Free flight     /     O   Recenter     /     1 – 3   Inspect match     /     H   Hide" if app.watching else "WASD   Fly      /      Q E   Down, up      /      Right drag   Look      /      Wheel   Speed      /      O   Observer"
    body_label.text = "Jupiter"
    body_info.text = "Equatorial radius   71,492 km"
    if app.unified_rendering_active:
        active.text = ""
        body_label.text = app.navigation.target_name
        body_info.text = "Selected destination"
        mode_button.text = "Free flight   F" if app.watching else "Hold view   F"
        if app.watching:
            flight.text = "View held"
            instructions.text = "G   Reframe      /      F   Free flight      /      O   Jupiter observer      /      H   Hide controls"
        if app.travel.is_traveling():
            flight.text = "Travelling"
            instructions.text = "X   Stop      /      F   Take control      /      O   Jupiter observer"
        elif app.can_orbit_arrival():
            flight.text = "Orbit camera"
            instructions.text = "Right drag   Orbit      /      Wheel   Zoom      /      F   Free flight      /      O   Jupiter observer"
    queue_redraw()

func _draw() -> void:
    if not is_instance_valid(app):
        return
    draw_line(Vector2(35,81),Vector2(1165,81),LINE)
    for i in map_labels.size():
        var tag := map_labels[i]
        tag.visible = false
        if not app.watching or app.unified_rendering_active:
            continue
        var p: Vector3 = app.moons[i].position
        var local: Vector3 = app.camera.basis.inverse() * (p - app.planet.position)
        if local.z < 0 and Vector2(local.x, local.y / 0.935).length() < 1.0:
            continue
        var point: Vector2 = app.camera.unproject_position(p)
        if point.x < 275 or point.x > 863:
            continue
        var dy := -1.0 if i%2==0 else 1.0
        if not app.replay.is_empty():
            if i == app.replay.a:
                dy = -1.0
            if i == app.replay.b:
                dy = 1.0
        var foot := point + Vector2(0,dy*54)
        draw_line(point+Vector2(0,dy*13), foot, MINT,1.25)
        draw_circle(foot,2,MINT)
        tag.position = foot + Vector2(-tag.size.x*0.5,-25 if dy < 0 else 4)
        tag.visible = true
