extends Label
class_name AetherNavigationHUD

const Navigation = preload("res://world/navigation_controller.gd")
var controller: AetherNavigationController
var graphics_text := ""
var diagnostics_visible := false

func setup(navigation_controller: AetherNavigationController) -> void:
    controller = navigation_controller
    # Keep the normal telemetry strip out of the destination and orbit panels.
    # F3 diagnostics intentionally expand below this compact baseline.
    position = Vector2(252, 87)
    size = Vector2(696, 24)
    horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_theme_color_override("font_color", Color("adbed3"))
    add_theme_color_override("font_outline_color",Color("020912"))
    add_theme_constant_override("outline_size",4)
    add_theme_font_size_override("font_size", 13)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    refresh()

func refresh() -> void:
    if controller == null:
        return
    text = "Speed %s    /    Set %s    /    Nearest  %s  +%s" % [
        Navigation.format_speed(controller.current_speed_km_s),
        Navigation.format_speed(controller.selected_speed_km_s), controller.nearest_name,
        Navigation.format_distance(controller.nearest_surface_distance_km)]
    if not diagnostics_visible and controller.mode != Navigation.Mode.FREE:
        text = "Target   %s    /    %s above reference surface" % [
            controller.target_name, Navigation.format_distance(controller.target_surface_distance_km)]
    if diagnostics_visible:
        var rendered: Vector3 = controller.camera.position if controller.camera != null else Vector3.ZERO
        var projection := "PERSPECTIVE" if controller.camera != null and controller.camera.projection == Camera3D.PROJECTION_PERSPECTIVE else "ORTHOGRAPHIC"
        text += "\n\n[F3 DIAGNOSTICS]\nAUTH km  %.3f, %.3f, %.3f\nRENDER  %.4f, %.4f, %.4f\nTARGET  %s  center %s  surface %s\nVELOCITY  %s   Δframe %.3f km\n%s  scale %.3f km/u   FPS %.1f" % [
            controller.position_km.x, controller.position_km.y, controller.position_km.z,
            rendered.x, rendered.y, rendered.z, controller.target_name,
            Navigation.format_distance(controller.target_center_distance_km),
            Navigation.format_distance(controller.target_surface_distance_km),
            Navigation.format_speed(controller.current_speed_km_s), controller.last_displacement_km,
            projection, controller.render_scale_km, Engine.get_frames_per_second()]
        text += "\n" + graphics_text

func toggle_diagnostics() -> void:
    diagnostics_visible = not diagnostics_visible
    refresh()
