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
var destinations: Dictionary = {}
var highlighted := ""
var flight: Label
var instructions: Label
var mode_title: Label
var clock_source: Label
var mode_button_nasa: Button
var scout_controls: Array[Node] = []
var nasa_controls: Array[Node] = []
var star_catalog = preload("res://world/star_names.gd").new()
var stars_enabled := false
var star_button: Button
var daylight: Button
var solar_image: TextureRect
var image_button: Button
var refresh_button: Button
var focus_title: Label
var focus_details: Label
var focus_button: Button
var focus_system := -1
var focus_id := ""
var focus_second := -1
var shadow_button: Button
var image_state: Label
var download: HTTPRequest
var cooldown_until := 0
var fetching := false
const SDO := "https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_0171.jpg"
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
    mode_title = label_at(192,33,"01    /    JOVIAN SYSTEM",14,SOFT)
    button_at(373,20,120,43,"Moons    M",app.directory.open,true)
    button_at(505,20,190,43,"Earth and Moon    T",app.toggle_system)
    mode_button_nasa = button_at(707,20,155,43,"NASA data    N",app.toggle_observatory,true)
    mode_button_nasa.disabled = app.ephemeris.series.is_empty()
    clock_source = label_at(890,32,"SIMULATED ORBITS    /    NO REAL DATES",13,GOLD)
    label_at(35,118,"DESTINATIONS",13,MINT)
    body_label = label_at(35,148,"Jupiter",34)
    body_info = label_at(35,200,"Equatorial radius   71,492 km",14,SOFT)
    label_at(35,226,"FLY TO",11,MINT)
    var ids := ["sun","moon","mercury","venus","earth","mars","jupiter","saturn",
        "uranus","neptune","io","europa","ganymede","callisto"]
    label_at(35,432,"GALILEAN MOONS",11,SOFT)
    for i in ids.size():
        var id: String = ids[i]
        var y := 246 + floori(i * 0.5) * 37 + (21 if i >= 10 else 0)
        var b := button_at(35+(i%2)*105,y,100,33,id.capitalize(),app.travel_destination.bind(id))
        b.add_theme_font_size_override("font_size",14)
        b.tooltip_text = "Fly to " + id.capitalize()
        destinations[id] = b
    label_at(35,527,"CAMERA",13,MINT)
    flight = label_at(35,555,"",15)
    mode_button = button_at(35,589,174,39,"Free flight   F",app.toggle_view)
    var first := get_child_count()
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
    scout_controls = get_children().slice(first)
    _setup_nasa()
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
    button_at(967,665,200,39,"System map    B",app.system_map.open,true)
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
    if app.dated:
        var seconds := floori(app.day * 86400.0)
        time_label.text = "%02d:%02d:%02d" % [seconds/3600, (seconds/60)%60, seconds%60]
    pause_button.text = "Replay" if app.dated and app.day >= 1.0 else ("Play" if app.paused else "Pause")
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
        var radius: float = app.Catalog.get_body(app.selected_destination_id).physical.radius_km
        body_info.text = "Radius   %d km" % roundi(radius)
        if app.selected_destination_id == "vesta":
            body_info.text = "%d km   /   False-color relief" % roundi(radius)
        if app.selected_destination_id in app.Catalog.Moons.FLIGHTS:
            var parent: String = app.Catalog.get_body(app.selected_destination_id).parent_id
            body_info.text = "%s   /   %.1f km radius" % [parent.capitalize(),radius]
        mode_button.text = "Free flight   F" if app.watching else "Hold view   F"
        if app.watching:
            flight.text = "View held"
            instructions.text = "G   Reframe      /      F   Free flight      /      O   Jupiter observer      /      H   Hide controls"
        if app.travel.is_traveling():
            flight.text = "Travelling"
            instructions.text = "X   Stop      /      F   Take control      /      O   Jupiter observer"
        elif app.can_orbit_arrival():
            flight.text = "Orbit camera"
            instructions.text = "Right drag   Orbit    /    Wheel   Zoom    /    L   Belt view    /    F   Free flight    /    O   Jupiter observer"
    if not app.watching:
        flight.text = "Free flight"
        var look := "Mouse   Look    /    Esc   Cursor" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else "Right click   Look"
        instructions.text = "WASD   Fly    /    Q E   Down, up    /    %s    /    Wheel   Speed    /    X   Brake    /    F   Hold" % look
    var active_id: String = app.selected_destination_id if app.unified_rendering_active else "jupiter"
    if active_id != highlighted:
        if highlighted in destinations:
            destinations[highlighted].add_theme_color_override("font_color",INK)
        highlighted = active_id
        if highlighted in destinations:
            destinations[highlighted].add_theme_color_override("font_color",MINT)
    if app.dated:
        if not app.travel.is_traveling():
            var eclipse: String = app.PlanetLight.eclipse_note(app.selected_destination_id,app.simulation)
            if not eclipse.is_empty():
                body_info.text = eclipse
        if solar_image.visible:
            body_label.text = "Sun"
            body_info.text = "SDO   /   AIA 171 Å"
            instructions.text = "Esc   Close solar image      /      N   Exit NASA data"
        instructions.text = instructions.text.replace("O   Jupiter observer","O   Exit JPL")
        _refresh_focus()
        star_button.disabled = solar_image.visible
        $AskAtlas.disabled = app.travel.is_traveling() or solar_image.visible
        daylight.disabled = not app.watching or app.travel.is_traveling() or solar_image.visible
        refresh_button.disabled = fetching or Time.get_ticks_msec() < cooldown_until
    queue_redraw()

func _draw() -> void:
    if not is_instance_valid(app):
        return
    draw_line(Vector2(35,81),Vector2(1165,81),LINE)
    if stars_enabled and app.dated and not solar_image.visible:
        star_catalog.paint(self,app.camera,app.unified_meshes)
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

func _refresh_focus() -> void:
    focus_button.disabled = app.travel.is_traveling() or solar_image.visible
    if solar_image.visible:
        focus_id = ""
        focus_title.text = "SUN    /    SOLAR IMAGER"
        focus_details.text = "Ultraviolet at 171 Å\nSeparate image time"
        focus_button.text = "Solar disk open"
        return
    var id: String = app.selected_destination_id
    var second := floori(app.day * 86400.0)
    if id == focus_id and second == focus_second:
        return
    var body: Dictionary = app.Catalog.get_body(id)
    var parent: String = body.parent_id
    if id != focus_id:
        focus_id = id
        var kind: String = str(body.classification).replace("_"," ")
        if kind == "natural satellite":
            kind = "moon"
        focus_title.text = "%s    /    %s" % [str(body.name).to_upper(),kind.to_upper()]
        var system_name: String = parent.capitalize() if kind == "moon" else body.name
        focus_system = app.directory.SYSTEMS.find(system_name)
        if focus_system > 0:
            focus_button.text = "Explore Earth's Moon" if system_name == "Earth" else "Moons of %s" % system_name
        else:
            focus_button.text = "Locate %s on map" % body.name
    focus_second = second
    if parent.is_empty():
        var earth_km: float = app.simulation.position_of("earth").subtract(app.simulation.position_of("sun")).length()
        focus_details.text = "%.3f AU from Earth\nLight to Earth   %.1f min" % [
            earth_km / app.system_map.AU, earth_km / (299792.458 * 60.0)]
        return
    var distance: float = app.simulation.position_of(id).subtract(app.simulation.position_of(parent)).length()
    var separation := "%.3f AU" % (distance / app.system_map.AU) if parent == "sun" else "%.0f km" % distance
    var days := absf(float(body.orbit.orbital_period_seconds)) / 86400.0
    var period := "%.2f days" % days if days < 1000.0 else "%.2f years" % (days / 365.25)
    focus_details.text = "%s from %s\nOrbital period   %s" % [separation,parent.capitalize(),period]

func _open_focus() -> void:
    if focus_button.disabled:
        return
    if focus_system > 0:
        app.directory.open()
        if app.directory.visible:
            app.directory.system.select(focus_system)
            app.directory.refresh()
    else:
        app.system_map.open()
        if app.system_map.visible:
            if focus_id in app.system_map.ASTEROID_IDS:
                app.system_map.inspect_name(focus_id)
            else:
                app.system_map.choose(focus_id)

func _setup_nasa() -> void:
    solar_image = TextureRect.new()
    download = HTTPRequest.new()
    var first := get_child_count()
    star_button = button_at(967,616,200,39,"Star names    K",toggle_stars)
    daylight = button_at(35,640,174,39,"Day side    V",app.sunlit_view)
    panel(915,117,252,477)
    var ask := button_at(933,125,216,33,"Ask ATLAS     /",app.atlas_console.open)
    ask.add_theme_color_override("font_color",MINT)
    ask.name = "AskAtlas"
    focus_title = label_at(933,171,"",13,MINT)
    focus_details = label_at(933,195,"",15,INK)
    focus_button = button_at(933,244,216,36,"",_open_focus,true)
    label_at(933,299,"JUPITER    /    SHADOW WATCH",13,MINT)
    shadow_button = button_at(933,322,216,35,"Scanning",app.view_shadow)
    shadow_button.tooltip_text = "Jupiter shadow search at two-minute intervals"
    label_at(933,370,"NASA SDO    /    AIA 171 Å",13,MINT)
    image_state = label_at(933,392,"Bundled observation\n28 Dec 2026   02:46 UT",14,SOFT)
    image_button = button_at(933,450,216,40,"View solar disk",toggle_image)
    refresh_button = button_at(933,500,216,40,"Fetch latest image",_fetch_sun)
    label_at(933,554,"Image has its own clock",13,GOLD)
    solar_image.position = Vector2(336,102)
    solar_image.size = Vector2(528,528)
    solar_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    solar_image.texture = load("res://assets/nasa/sdo_171.jpg")
    add_child(solar_image)
    nasa_controls = get_children().slice(first)
    for item in nasa_controls:
        item.visible = false
    download.timeout = 14.0
    download.body_size_limit = 4194304
    download.max_redirects = 0
    add_child(download)
    download.request_completed.connect(_sun_received)

func show_mode() -> void:
    for item in scout_controls:
        item.visible = not app.dated
    for item in nasa_controls:
        item.visible = app.dated
    solar_image.visible = false
    image_button.text = "View solar disk"
    if app.dated:
        var event: Dictionary = app.ephemeris.scan()
        shadow_button.disabled = event.is_empty()
        shadow_button.text = "No crossing today" if event.is_empty() else "%s shadow   /   %s" % [str(event.id).capitalize(),event.time]
        mode_title.text = "JPL    /    HORIZONS"
        clock_source.text = "JPL   /   " + app.ephemeris.date + "   UT"
        mode_button_nasa.text = "Sandbox    N"
    else:
        for i in result_buttons.size():
            result_buttons[i].visible = i < app.report.events.size()
        mode_title.text = "01    /    JOVIAN SYSTEM"
        clock_source.text = "SIMULATED ORBITS    /    NO REAL DATES"
        mode_button_nasa.text = "NASA data    N"

func toggle_stars() -> void:
    stars_enabled = not stars_enabled
    star_button.text = "Hide names    K" if stars_enabled else "Star names    K"
    queue_redraw()

func toggle_image() -> void:
    solar_image.visible = not solar_image.visible
    image_button.text = "Close solar disk" if solar_image.visible else "View solar disk"

func _fetch_sun() -> void:
    if fetching or Time.get_ticks_msec() < cooldown_until:
        return
    cooldown_until = Time.get_ticks_msec()+60000
    image_state.text = "Contacting NASA SDO…"
    fetching = download.request(SDO) == OK
    if not fetching:
        image_state.text = "Offline. Image unchanged."

func _sun_received(result: int, code: int, _headers: PackedStringArray, data: PackedByteArray) -> void:
    fetching = false
    var image := Image.new()
    if result != HTTPRequest.RESULT_SUCCESS or code != 200 or image.load_jpg_from_buffer(data) != OK or image.get_size() != Vector2i(1024,1024):
        image_state.text = "No update from SDO.\nImage unchanged."
        return
    solar_image.texture = ImageTexture.create_from_image(image)
    image_state.text = "Retrieved " + Time.get_time_string_from_system(true) + " UTC\nSee image for capture time"
