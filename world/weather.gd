extends RefCounted

const PROFILES := {
    "jupiter": Vector2(1.0,0.0), "saturn": Vector2(0.64,0.275),
    "venus": Vector2(0.56,0.72), "uranus": Vector2(0.24,0.48),
    "neptune": Vector2(0.75,0.91)
}
var enabled := false
var original := {}
var maps := {}

func set_enabled(bodies: Dictionary, active: bool, day: float) -> void:
    enabled = active
    var sun: MeshInstance3D = bodies.sun
    var jove: ShaderMaterial = bodies.jupiter.material_override
    if active and maps.is_empty():
        original = {"sun":sun.material_override.get_shader_parameter("sdo"),
            "jove":jove.get_shader_parameter("surface_map")}
        maps = {"sun":load("res://assets/weather/aia.jpg"),
            "jove":load("res://assets/weather/cassini.jpg")}
        var wind := load("res://assets/weather/wind.png")
        var dye := load("res://assets/weather/filaments.png")
        for id in PROFILES:
            var mat: ShaderMaterial = bodies[id].material_override
            mat.set_shader_parameter("wind_map",wind)
            mat.set_shader_parameter("filaments",dye)
            mat.set_shader_parameter("weather_profile",PROFILES[id])
        sun.material_override.set_shader_parameter("cells_map",load("res://assets/weather/cells.png"))
        sun.add_child(_build_arcs())
    if maps.is_empty():
        return
    var source := maps if active else original
    sun.material_override.set_shader_parameter("sdo",source.sun)
    jove.set_shader_parameter("surface_map",source.jove)
    var arcs: MeshInstance3D = sun.get_node("Plasma")
    arcs.material_override.set_shader_parameter("weather_time",day*1000.0)
    var camera := sun.get_viewport().get_camera_3d()
    arcs.visible = active and sun.visible and camera != null and sun.scale.x*20.0 > sun.position.distance_to(camera.position)

func _build_arcs() -> MeshInstance3D:
    # Crossed strips give every arch thickness even when viewed edge-on.
    var rng := RandomNumberGenerator.new()
    rng.seed = 18246
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var first := 0
    for i in 42:
        var y := (float(i)+0.5)/21.0-1.0
        var center := Vector3(sqrt(1.0-y*y),y,0).rotated(Vector3.UP,i*2.39996)
        var tangent := center.cross(Vector3.UP).normalized().rotated(center,rng.randf_range(-1.2,1.2))
        var side := center.cross(tangent)
        var height := rng.randf_range(0.055,0.185)
        var span := rng.randf_range(0.055,0.155)
        var start := rng.randf()*TAU
        for strand in 5:
            var shift := float(strand-2)+0.39*sin(8.0*strand+start)
            var seed_uv := Vector2(start,start+0.72*shift)
            for axis in 2:
                for k in 29:
                    var u := float(k)/28.0
                    var arc := sin(PI*u)
                    var across := cos(PI*u)
                    var n := (center+tangent*span*across*(1.0+shift*0.06)+side*(shift*(0.002+0.009*arc)+0.014*arc*sin(start+u*5.0+0.45*shift))).normalized()
                    var p := n*(0.995+height*(1.0+shift*0.105)*arc)
                    var width := side if axis==0 else (n*arc+tangent*across).normalized()
                    for edge in [-1.0,1.0]:
                        st.set_uv(Vector2(u,edge))
                        st.set_uv2(seed_uv)
                        st.add_vertex(p+width*float(edge)*0.011)
                    if k > 0:
                        for index in [0,1,2,2,1,3]:
                            st.add_index(first-2+int(index))
                    first += 2
    var arcs := MeshInstance3D.new()
    arcs.name = "Plasma"
    arcs.mesh = st.commit()
    arcs.extra_cull_margin = 0.08
    arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://world/plasma.gdshader")
    arcs.material_override = mat
    return arcs
