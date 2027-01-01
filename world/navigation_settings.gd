extends PanelContainer
class_name AetherNavigationSettings

const Navigation = preload("res://world/navigation_controller.gd")
const SETTINGS_PATH := "user://aether_navigation.cfg"

signal detail_changed(enabled: bool)
signal enhanced_changed(enabled: bool)
signal cinema_changed(enabled: bool)
var cinema_toggle := CheckButton.new()
var _cinema_active := false
var quality := preload("res://world/adaptive_quality.gd").new()
var adaptive := false
var auto_graphics := CheckButton.new()
var graphics_status := Label.new()
var _previous_us := 0
var _window_size := Vector2i.ZERO
var _original_mode: Window.ContentScaleMode
var _enabled_effects := false
var _effective_fine := true
var detail: CheckButton
var backdrop := ColorRect.new()
var controller: AetherNavigationController
var travel_controller
var auto_speed_toggle: CheckButton
var _settings: Dictionary = {}
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}

const DEFAULTS := {
    "movement_speed_multiplier": 1.0,
    "lateral_speed_multiplier": 0.5,
    "acceleration_seconds": 0.15,
    "deceleration_seconds": 0.12,
    "mouse_sensitivity": 0.0025,
    "scroll_sensitivity": 1.0,
    "travel_minimum_seconds": 2.0,
    "travel_maximum_seconds": 30.0,
    "surface_detail": true,
    "adaptive_graphics": false,
    "cinema": false,
    "render_percent": 100.0,
    "auto_speed_enabled": true
}

func setup(navigation_controller: AetherNavigationController, cinematic_travel = null) -> void:
    controller = navigation_controller
    travel_controller = cinematic_travel
    backdrop.color = Color(0.0,0.015,0.04,0.55)
    backdrop.size = Vector2(1200,750)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    backdrop.hide()
    get_parent().add_child(backdrop)
    position = Vector2(336, 110)
    custom_minimum_size = Vector2(528, 0)
    _original_mode = get_window().content_scale_mode
    _settings = _load_settings()
    controller.apply_settings(_settings)
    controller.auto_speed_enabled = bool(_settings.get("auto_speed_enabled", true))
    _apply_travel_settings()
    _build_interface()
    _apply_resolution()

func _build_interface() -> void:
    var card := StyleBoxFlat.new()
    card.bg_color = Color("0b1725")
    card.set_border_width_all(1)
    card.border_color = Color("2d465b")
    card.set_corner_radius_all(14)
    card.set_content_margin_all(7)
    add_theme_stylebox_override("panel",card)
    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 12)
    margin.add_theme_constant_override("margin_right", 12)
    margin.add_theme_constant_override("margin_top", 10)
    margin.add_theme_constant_override("margin_bottom", 10)
    add_child(margin)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    margin.add_child(column)

    var title := Label.new()
    title.text = "A E T H E R    /    CAMERA & GRAPHICS                 F4"
    title.add_theme_color_override("font_color",Color("79e6cf"))
    title.add_theme_font_size_override("font_size", 15)
    column.add_child(title)

    _add_slider(column, "Movement speed multiplier", "movement_speed_multiplier",
        0.1, 10.0, 0.1, 2)
    _add_slider(column, "Lateral / vertical multiplier", "lateral_speed_multiplier",
        0.1, 1.0, 0.05, 2)
    _add_slider(column, "Acceleration time (s)", "acceleration_seconds",
        0.02, 1.0, 0.01, 3)
    _add_slider(column, "Deceleration time (s)", "deceleration_seconds",
        0.02, 1.0, 0.01, 3)
    _add_slider(column, "Mouse sensitivity", "mouse_sensitivity",
        0.0005, 0.01, 0.0005, 4)
    _add_slider(column, "Scroll sensitivity (x2 steps)", "scroll_sensitivity",
        0.5, 2.0, 0.1, 2)
    _add_slider(column, "Minimum travel duration (s)", "travel_minimum_seconds",
        1.0, 10.0, 0.5, 1)
    _add_slider(column, "Maximum travel duration (s)", "travel_maximum_seconds",
        10.0, 120.0, 1.0, 0)

    _add_slider(column, "3D resolution (%)", "render_percent", 70.0, 100.0, 10.0, 0)
    auto_speed_toggle = CheckButton.new()
    auto_speed_toggle.text = "Automatic proximity speed"
    auto_speed_toggle.button_pressed = bool(_settings.get("auto_speed_enabled", true))
    auto_speed_toggle.toggled.connect(_on_auto_speed_toggled)
    column.add_child(auto_speed_toggle)

    detail = CheckButton.new()
    detail.text = "Fine terrain & solar effects"
    detail.button_pressed = bool(_settings.surface_detail)
    detail.toggled.connect(_change_detail)
    column.add_child(detail)

    auto_graphics.text = "Adaptive graphics    /    target 60 FPS"
    auto_graphics.toggled.connect(set_adaptive)
    column.add_child(auto_graphics)
    cinema_toggle.text = "Cinema    /    high resolution maps and lighting"
    cinema_toggle.toggled.connect(set_cinema)
    column.add_child(cinema_toggle)
    graphics_status.add_theme_color_override("font_color",Color("7ee5d3"))
    graphics_status.add_theme_font_size_override("font_size",14)
    column.add_child(graphics_status)
    var reset := Button.new()
    var fill := StyleBoxFlat.new()
    fill.set_corner_radius_all(7)
    fill.bg_color = Color("1a3045")
    fill.content_margin_top = 6
    fill.content_margin_bottom = 6
    reset.add_theme_stylebox_override("normal",fill)
    reset.text = "Reset to defaults"
    reset.pressed.connect(_reset_defaults)
    column.add_child(reset)

func _change_detail(enabled: bool) -> void:
    _effective_fine = enabled
    _settings.surface_detail = enabled
    detail_changed.emit(enabled)
    _save_settings()

func _add_slider(parent: VBoxContainer, label_text: String, key: String,
        minimum: float, maximum: float, step: float, decimals: int) -> void:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = label_text
    label.custom_minimum_size = Vector2(232, 0)
    row.add_child(label)
    var slider := HSlider.new()
    var track := StyleBoxFlat.new()
    track.bg_color = Color("293e56")
    track.set_corner_radius_all(3)
    track.content_margin_top = 3.0
    track.content_margin_bottom = 3.0
    var bar: StyleBoxFlat = track.duplicate()
    bar.bg_color = Color("5dc4b9")
    slider.add_theme_stylebox_override("slider",track)
    slider.add_theme_stylebox_override("grabber_area",bar)
    slider.add_theme_stylebox_override("grabber_area_highlight",bar)
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step
    slider.value = clampf(float(_settings.get(key, DEFAULTS[key])), minimum, maximum)
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.value_changed.connect(_on_slider_changed.bind(key, decimals))
    row.add_child(slider)
    var value_label := Label.new()
    value_label.custom_minimum_size = Vector2(52, 0)
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(value_label)
    _sliders[key] = slider
    _value_labels[key] = value_label
    _set_value_label(key, slider.value, decimals)

func _on_slider_changed(value: float, key: String, decimals: int) -> void:
    _settings[key] = value
    if key == "render_percent":
        _apply_resolution()
    _set_value_label(key, value, decimals)
    controller.apply_settings(_settings)
    _apply_travel_settings()
    _save_settings()

func _on_auto_speed_toggled(enabled: bool) -> void:
    _settings["auto_speed_enabled"] = enabled
    controller.set_auto_speed_enabled(enabled)
    _save_settings()

func _set_value_label(key: String, value: float, decimals: int) -> void:
    if not _value_labels.has(key):
        return
    _value_labels[key].text = ("%." + str(decimals) + "f") % value

func _reset_defaults() -> void:
    set_adaptive(false,false)
    set_cinema(false,false)
    _settings = DEFAULTS.duplicate()
    for key in _sliders:
        _sliders[key].value = float(_settings[key])
    auto_speed_toggle.button_pressed = true
    detail.button_pressed = true
    controller.apply_settings(_settings)
    controller.set_auto_speed_enabled(true)
    _apply_travel_settings()
    _apply_resolution()
    _save_settings()

func _apply_travel_settings() -> void:
    if travel_controller == null:
        return
    travel_controller.minimum_duration_seconds = float(_settings.get(
        "travel_minimum_seconds", travel_controller.minimum_duration_seconds))
    travel_controller.maximum_duration_seconds = maxf(float(_settings.get(
        "travel_maximum_seconds", travel_controller.maximum_duration_seconds)),
        travel_controller.minimum_duration_seconds)

func _load_settings() -> Dictionary:
    var result: Dictionary = DEFAULTS.duplicate()
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) == OK:
        for key in DEFAULTS:
            result[key] = config.get_value("navigation", key, DEFAULTS[key])
    return result

func _save_settings() -> void:
    var config := ConfigFile.new()
    for key in _settings:
        config.set_value("navigation", key, _settings[key])
    config.save(SETTINGS_PATH)

func _apply_resolution() -> void:
    if is_inside_tree() and not adaptive:
        graphics_status.text = "Manual    /    %d%% of 1200 × 750" % int(_settings.render_percent)
        get_viewport().scaling_3d_scale = clampf(float(_settings.render_percent),70.0,100.0) / 100.0

func sync_speed() -> void:
    auto_speed_toggle.set_pressed_no_signal(controller.auto_speed_enabled)

func toggle_panel() -> void:
    visible = not visible
    backdrop.visible = visible
    if visible:
        if adaptive: graphics_status.text = quality_text()
        # Keep the settings above all controls, including the lunar lesson.
        get_parent().move_child(backdrop,-1)
        get_parent().move_child(self,-1)
        if controller.mode == Navigation.Mode.FREE:
            controller.stop()
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif controller != null and controller.mode == Navigation.Mode.FREE:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func start_graphics(benchmark: bool) -> void:
    var args := OS.get_cmdline_user_args()
    var cinema := "--cinema" in args or (bool(_settings.cinema) and "--adaptive" not in args)
    cinema_toggle.set_pressed_no_signal(cinema and not benchmark)
    var enabled := bool(_settings.adaptive_graphics) or "--adaptive" in args or "--cinema" in args
    set_adaptive(enabled and not benchmark and "--manual" not in args,false)

func effective_detail() -> bool:
    return quality.fine() if adaptive else detail.button_pressed

func set_cinema(enabled: bool, save := true) -> void:
    cinema_toggle.set_pressed_no_signal(enabled)
    if adaptive:
        quality.suspend()
        apply_quality()
    if save:
        _settings.cinema = enabled
        _save_settings()

func set_adaptive(enabled: bool, save := true) -> void:
    adaptive = enabled
    cinema_toggle.visible = enabled
    auto_graphics.set_pressed_no_signal(enabled)
    _sliders.render_percent.get_parent().visible = not enabled
    detail.visible = not enabled
    _sliders.render_percent.editable = not enabled
    detail.disabled = enabled
    _previous_us = 0
    quality.reset()
    if enabled:
        get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    else:
        get_window().content_scale_mode = _original_mode
    apply_quality()
    reset_size()
    if save:
        _settings.adaptive_graphics = enabled
        _save_settings()

func apply_quality() -> void:
    _window_size = get_window().size
    if adaptive:
        # Canvas items retain logical coordinates. Match the number of 3D
        # pixels to the tested baseline even on a maximized HiDPI display.
        var factor := maxf(0.01,minf(_window_size.x/1200.0,_window_size.y/750.0))
        get_viewport().scaling_3d_scale = clampf(quality.percent() / (100.0*factor),0.25,2.0)
    else:
        _apply_resolution()
    var fine := effective_detail()
    if fine != _effective_fine or not adaptive:
        detail_changed.emit(fine)
    _effective_fine = fine
    var enhanced := adaptive and quality.enhanced()
    if enhanced != _enabled_effects:
        _enabled_effects = enhanced
        enhanced_changed.emit(enhanced)
    var cinema := enhanced and cinema_toggle.button_pressed
    if cinema != _cinema_active:
        _cinema_active = cinema
        cinema_changed.emit(cinema)
    if adaptive: graphics_status.text = quality_text()

func quality_text() -> String:
    if not adaptive: return graphics_status.text
    var factor := minf(_window_size.x/1200.0,_window_size.y/750.0)
    var pixels := roundi(1200.0*factor*get_viewport().scaling_3d_scale)
    var mode := "Enhanced" if quality.enhanced() else ("Fine" if quality.fine() else "Light")
    if _cinema_active: mode = "Cinema"
    elif cinema_toggle.button_pressed: mode += " (Cinema on hold)"
    var timing := "Sampling" if quality.mean_ms<=0 else "%.1f FPS   p95 %.1f ms" % [1000.0/quality.mean_ms,quality.p95_ms]
    return "%s   /   %d × %d   /   %s" % [mode,pixels,roundi(pixels/1.6),timing]

func monitor(blocked: bool) -> void:
    if not adaptive: return
    if _window_size != get_window().size:
        apply_quality()
        _previous_us = 0
    if blocked or visible or not get_window().has_focus() or get_window().mode == Window.MODE_MINIMIZED:
        if _previous_us != 0: quality.suspend()
        _previous_us = 0
        return
    var now := Time.get_ticks_usec()
    if _previous_us == 0:
        quality.suspend()
    elif quality.sample((now-_previous_us)/1000.0):
        apply_quality()
    _previous_us = now
