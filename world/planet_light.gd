extends RefCounted
const Catalog = preload("res://world/celestial_catalog.gd")
const Surface = preload("res://world/surface.gdshader")
const Glow = preload("res://world/atmosphere.gdshader")
const BLOCKERS = {"earth":["moon"],"moon":["earth"],"jupiter":["io","europa","ganymede","callisto"],
    "io":["jupiter"],"europa":["jupiter"],"ganymede":["jupiter"],"callisto":["jupiter"]}

static func setup(mesh: MeshInstance3D, id: String) -> void:
    if id == "sun":
        return
    var mat := ShaderMaterial.new()
    mat.shader = Surface
    mat.set_shader_parameter("surface_map", mesh.mesh.material.albedo_texture)
    mesh.material_override = mat
    if id == "earth":
        mat.set_shader_parameter("earth", true)
        mat.set_shader_parameter("surface_map", load("res://assets/nasa/earth_day.jpg"))
        mat.set_shader_parameter("night_map", load("res://assets/nasa/earth_night.jpg"))
        mat.set_shader_parameter("cloud_map", load("res://assets/nasa/clouds.png"))
        var glow := MeshInstance3D.new()
        glow.name = "Atmosphere"
        var shell := SphereMesh.new()
        shell.radius = 1.027
        shell.height = 2.054
        shell.radial_segments = 96
        shell.rings = 48
        glow.mesh = shell
        var halo := ShaderMaterial.new()
        halo.shader = Glow
        glow.material_override = halo
        glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mesh.add_child(glow)

static func illuminate(mesh: MeshInstance3D, id: String, day: float, to_sun: Vector3, blockers: Array) -> void:
    var mat: ShaderMaterial = mesh.material_override
    var light_direction := to_sun.normalized()
    mat.set_shader_parameter("sun_dir",light_direction)
    mat.set_shader_parameter("sun_angle",695700.0 / maxf(to_sun.length(),1.0))
    for i in blockers.size():
        mat.set_shader_parameter("blocker%d" % i,blockers[i])
    if id == "earth":
        mat.set_shader_parameter("drift",fposmod(day * 0.045,1.0))
        mesh.get_node("Atmosphere").material_override.set_shader_parameter("sun_dir",light_direction)

static func update(mesh: MeshInstance3D, id: String, day: float, sim) -> void:
    if id == "sun":
        return
    var center = sim.position_of(id)
    var physical: Dictionary = Catalog.get_body(id).physical
    var radius: float = physical.radius_km
    var blockers: Array = []
    for other in BLOCKERS[id]:
        var delta: Vector3 = sim.position_of(other).subtract(center).to_vector3()/radius
        var r: float = Catalog.get_body(other).physical.radius_km
        blockers.append(Vector4(delta.x,delta.y,delta.z,r/radius))
    illuminate(mesh,id,day,-center.to_vector3(),blockers)
    var period: float = physical.get("rotational_period_seconds",0.0)
    if period > 0.0:
        var tilt: float = deg_to_rad(float(physical.get("axial_tilt_deg",0.0)))
        mesh.basis = Basis(Vector3.BACK,-tilt) * Basis(Vector3.UP,fposmod(day * TAU * 86400.0/period,TAU))

static func solar(bodies: Array, day: float) -> void:
    for i in 2:
        var radius: float = bodies[i].mesh.radius
        var delta: Vector3 = (bodies[1-i].position - bodies[i].position)/radius
        var r: float = bodies[1-i].mesh.radius/radius
        var to_sun: Vector3 = (bodies[2].position-bodies[i].position)*6378.1
        illuminate(bodies[i],"earth" if i == 0 else "moon",day,to_sun,[Vector4(delta.x,delta.y,delta.z,r)])
