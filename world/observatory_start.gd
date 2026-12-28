extends "res://world/explorer.gd"

func _ready() -> void:
    super._ready()
    get_window().title = "AETHER Observatory - Solar System 1.4"
    var version := ui.label_at(35,55,"OBSERVATORY  1.4",12,ui.MINT)
    version.name = "BuildVersion"
    if ephemeris.series.is_empty():
        ui.mode_title.text = "JPL DATA MISSING"
        ui.mode_title.add_theme_color_override("font_color", Color("ffb386"))
        ui.active.visible = false
        ui.label_at(290,546,"Check assets/nasa/horizons.json in your AETHER checkout.",18,ui.GOLD)
        push_error("AETHER 1.4 could not load res://assets/nasa/horizons.json")
        return
    toggle_observatory()
    print("AETHER Observatory 1.4 | ",ui.mode_title.text," | ",ephemeris.date," | ",navigation.target_name)
