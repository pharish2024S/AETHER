extends Label
class_name AetherTravelHUD

const Travel = preload("res://world/travel_controller.gd")
const Navigation = preload("res://world/navigation_controller.gd")

var controller: AetherTravelController

func setup(travel_controller: AetherTravelController) -> void:
    controller = travel_controller
    position = Vector2(344, 88)
    size = Vector2(512, 42)
    vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_theme_color_override("font_color", Color("b9d6e8"))
    add_theme_color_override("font_outline_color",Color("020912"))
    add_theme_constant_override("outline_size",4)
    add_theme_font_size_override("font_size", 13)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visible = false

func refresh() -> void:
    if controller == null:
        return
    visible = controller.is_traveling()
    if not visible:
        return
    text = "%s    /    %s left    /    %s    /    %.1f s" % [
        controller.destination_name, Navigation.format_distance(controller.remaining_distance_km),
        Navigation.format_speed(controller.current_travel_speed_km_s),controller.estimated_arrival_seconds]
    queue_redraw()

func _draw() -> void:
    if controller == null or not controller.is_traveling():
        return
    var start := Vector2(20,size.y-4)
    var finish := Vector2(size.x-20,start.y)
    var point := start.lerp(finish,clampf(controller.progress,0.0,1.0))
    draw_line(start,finish,Color("30435a"),2.0,true)
    draw_line(start,point,Color("79e6cf"),2.0,true)
    draw_circle(point,3.5,Color("a5f4e6"),true,-1.0,true)
