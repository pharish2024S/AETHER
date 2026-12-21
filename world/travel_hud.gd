extends Label
class_name AetherTravelHUD

const Travel = preload("res://world/travel_controller.gd")
const Navigation = preload("res://world/navigation_controller.gd")

var controller: AetherTravelController

func setup(travel_controller: AetherTravelController) -> void:
    controller = travel_controller
    position = Vector2(390, 94)
    size = Vector2(420, 54)
    horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_theme_color_override("font_color", Color("b9d6e8"))
    add_theme_font_size_override("font_size", 13)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visible = false

func refresh() -> void:
    if controller == null:
        return
    visible = controller.is_traveling()
    if not visible:
        return
    var progress_bar := "[" + "=".repeat(int(controller.progress * 18.0))
    progress_bar += "-".repeat(18 - int(controller.progress * 18.0)) + "]"
    text = "TRAVEL  %s   %s\n%s   %s   ETA %.1fs" % [
        controller.destination_name,
        Navigation.format_distance(controller.remaining_distance_km),
        progress_bar,
        Navigation.format_speed(controller.current_travel_speed_km_s),
        controller.estimated_arrival_seconds]
