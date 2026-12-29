extends "res://world/hud.gd"

const Model = preload("res://world/solar.gd")
var body_name: Label
var note: Label
var illumination: Label
var cues: Array[Button] = []

func setup(sim) -> void:
    app = sim
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(1200,750)
    label_at(35,25,"A E T H E R",24)
    label_at(192,33,"02    /    EARTH & MOON",14,SOFT)
    button_at(505,20,190,43,"Jupiter system    T",app.app.toggle_system)
    label_at(890,32,"SIMULATED ORBITS    /    NO REAL DATES",13,GOLD)
    flight = label_at(35,119,"ORBIT CAMERA",13,MINT)
    body_name = label_at(35,145,"Earth",34)
    note = label_at(35,197,"",15,SOFT)
    for i in 3:
        var b := button_at(35,259+51*i,183,42,str(i+1)+"     "+Model.NAMES[i],app.select.bind(i))
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    label_at(35,454,"LUNAR PHASE",13,MINT)
    illumination = label_at(35,483,"",17)
    label_at(35,515,"As viewed from Earth",14,SOFT)
    panel(911,117,256,450)
    label_at(930,136,"A T L A S    /    SCOUT",14,MINT)
    label_at(930,162,"Next lunar phases",21)
    label_at(930,201,"Select to jump ahead",14,SOFT)
    for i in 4:
        var b := button_at(930,241+61*i,218,54,"",app.seek.bind(i))
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        cues.append(b)
    button_at(930,498,218,46,"Watch full cycle   P",app.watch_cycle,true)
    panel(251,636,698,69)
    time_label = label_at(274,656,"",20)
    button_at(443,650,49,40,"[",app.rate_change.bind(-1))
    pause_button = button_at(501,650,110,40,"Pause",app.app.toggle_pause)
    button_at(620,650,49,40,"]",app.rate_change.bind(1))
    speed_label = label_at(687,660,"",15,MINT)
    button_at(828,650,102,40,"Reset",app.reset)
    instructions = label_at(200,716,"Right drag   Orbit      /      Wheel   Zoom      /      Esc   Recenter      /      Space   Pause      /      H   Hide      /      T   Switch",14,SOFT)

func refresh() -> void:
    var nav = app.app.navigation
    var free: bool = nav.camera == app.camera and nav.mode == nav.Mode.FREE
    flight.text = "FREE FLIGHT" if free else "ORBIT CAMERA"
    instructions.text = "WASD   Fly    /    Wheel   Speed    /    X   Brake    /    Esc   Cursor    /    F   Orbit    /    1-3   Destinations" if free else "Right drag   Orbit     /     Wheel   Zoom     /     F   Fly     /     Space   Pause     /     H   Hide     /     T   Switch"
    if free and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        instructions.text = instructions.text.replace("Esc   Cursor","Right click   Look")
    var t: float = app.app.day
    body_name.text = Model.NAMES[app.target]
    note.text = ["Sidereal day   23 h 56 m","Orbit   27.32 days","Illustrated surface"][app.target]
    illumination.text = "%.1f%% illuminated" % (Model.lit(t)*100.0)
    time_label.text = System.stamp(t)
    pause_button.text = "Play" if app.app.paused else "Pause"
    speed_label.text = "24 s / cycle" if app.stop_day >= 0 else "%.1f min / sec" % (app.app.SPEEDS[app.app.rate]*1440)
    for i in 4:
        cues[i].text = Model.PHASES[i] + "\n" + System.stamp(Model.next_phase(t,i))
    queue_redraw()

func _draw() -> void:
    draw_line(Vector2(35,81),Vector2(1165,81),LINE)
