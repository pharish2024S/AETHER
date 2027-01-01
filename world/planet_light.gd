extends RefCounted
const Planets = preload("res://world/planet_system.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
const Surface = preload("res://world/surface.gdshader")
const Glow = preload("res://world/atmosphere.gdshader")
const Photosphere = preload("res://world/photosphere.gdshader")
const Corona = preload("res://world/corona.gdshader")
const KINDS := {"moon":1,"jupiter":2,"io":3,"europa":4,"ganymede":5,"callisto":6}
const BLOCKERS = {"earth":["moon"],"moon":["earth"],"jupiter":["io","europa","ganymede","callisto"],
    "io":["jupiter"],"europa":["jupiter"],"ganymede":["jupiter"],"callisto":["jupiter"]}

static func setup(mesh: MeshInstance3D, id: String) -> void:
    if id in Planets.HAZE:
        Planets.setup(mesh,id)
        return
    var mat := ShaderMaterial.new()
    if id == "sun":
        mat.shader = Photosphere
        mat.set_shader_parameter("granules",mesh.mesh.material.albedo_texture)
        mat.set_shader_parameter("sdo",load("res://assets/nasa/sdo_171.jpg"))
        mesh.material_override = mat
        var shell := SphereMesh.new()
        shell.radius = mesh.mesh.radius * 1.62
        shell.height = shell.radius * 2.0
        shell.radial_segments = 80
        shell.rings = 40
        var corona := MeshInstance3D.new()
        corona.name = "Corona"
        corona.mesh = shell
        var halo := ShaderMaterial.new()
        halo.shader = Corona
        corona.material_override = halo
        corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mesh.add_child(corona)
        return
    mat.shader = Surface
    mat.set_shader_parameter("pluto",id == "pluto")
    mat.set_shader_parameter("kind",KINDS.get(id,0))
    if id in Catalog.Moons.FLIGHTS:
        mat.set_shader_parameter("kind",8 if id == "titan" else 7)
        mat.set_shader_parameter("relief",mesh.mesh.material.albedo_texture)
        # Illustrative silhouettes for small bodies lacking measured meshes.
        var shape := Vector3.ONE
        match id:
            "phobos": shape = Vector3(1.0,0.69,0.81)
            "deimos": shape = Vector3(1.0,0.67,0.78)
            "amalthea": shape = Vector3(1.0,0.49,0.57)
            "himalia","phoebe","nereid","proteus": shape = Vector3(1.0,0.88,0.95)
        mat.set_shader_parameter("shape",shape)
    elif id == "moon":
        mat.set_shader_parameter("relief",load("res://assets/observatory/lola.png"))
    elif id in KINDS and id != "jupiter":
        mat.set_shader_parameter("relief",mesh.mesh.material.albedo_texture)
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
        var atmosphere_ratio := 1.018
        shell.radius = mesh.mesh.radius * atmosphere_ratio
        shell.height = 2.0 * shell.radius
        shell.radial_segments = mesh.mesh.radial_segments
        shell.rings = mesh.mesh.rings
        glow.mesh = shell
        var halo := ShaderMaterial.new()
        halo.shader = Glow
        # At a ray tangent to the ground, sin(angle) = ground radius / shell radius.
        halo.set_shader_parameter("limb_cos",sqrt(1.0 - 1.0 / (atmosphere_ratio * atmosphere_ratio)))
        glow.material_override = halo
        glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mesh.add_child(glow)

static func animate(mesh: MeshInstance3D, day: float) -> void:
    var phase := fposmod(day * TAU * 12.0,TAU)
    mesh.material_override.set_shader_parameter("phase",phase)
    if mesh.has_node("Corona"):
        mesh.get_node("Corona").material_override.set_shader_parameter("phase",phase)

static func set_detail(mesh: MeshInstance3D, enabled: bool) -> void:
    mesh.material_override.set_shader_parameter("detailed",enabled)
    if mesh.has_node("Corona"):
        mesh.get_node("Corona").material_override.set_shader_parameter("detailed",enabled)

static func illuminate(mesh: MeshInstance3D, id: String, day: float, to_sun: Vector3, blockers: Array) -> void:
    var mat: ShaderMaterial = mesh.material_override
    if id == "jupiter" or id == "io":
        animate(mesh,day)
    var light_direction := to_sun.normalized()
    mat.set_shader_parameter("sun_dir",light_direction)
    mat.set_shader_parameter("sun_angle",695700.0 / maxf(to_sun.length(),1.0))
    for i in blockers.size():
        mat.set_shader_parameter("blocker%d" % i,blockers[i])
    if id == "earth":
        mat.set_shader_parameter("drift",fposmod(day * 0.045,1.0))
        mesh.get_node("Atmosphere").material_override.set_shader_parameter("sun_dir",light_direction)

static func update(mesh: MeshInstance3D, id: String, day: float, sim) -> void:
    if id in ["sun","jupiter","saturn","venus","uranus","neptune"]:
        mesh.material_override.set_shader_parameter("weather_time",day*1000.0)
    if id == "sun":
        if mesh.has_node("Plasma"):
            mesh.get_node("Plasma").material_override.set_shader_parameter("weather_time",day*1000.0)
        animate(mesh,day)
        mesh.rotation.y = fposmod(day * TAU / 25.0,TAU)
        return
    var center = sim.position_of(id)
    if id in Planets.HAZE:
        Planets.update(mesh,id,day,-center.to_vector3().normalized(),center.length())
        return
    var physical: Dictionary = Catalog.get_body(id).physical
    var radius: float = physical.radius_km
    var blockers: Array = []
    for other in BLOCKERS.get(id,[Catalog.get_body(id).parent_id]):
        # Heliocentric bodies orbit the light source. It cannot cast a shadow.
        if other == "sun":
            continue
        var delta: Vector3 = sim.position_of(other).subtract(center).to_vector3()/radius
        var r: float = Catalog.get_body(other).physical.radius_km
        blockers.append(Vector4(delta.x,delta.y,delta.z,r/radius))
    illuminate(mesh,id,day,-center.to_vector3(),blockers)
    var period: float = physical.get("rotational_period_seconds",0.0)
    if period > 0.0:
        var tilt: float = deg_to_rad(float(physical.get("axial_tilt_deg",0.0)))
        mesh.basis = Basis(Vector3.BACK,-tilt) * Basis(Vector3.UP,fposmod(day * TAU * 86400.0/period,TAU))

static func solar(bodies: Array, day: float) -> void:
    animate(bodies[2],day)
    for i in 2:
        var radius: float = bodies[i].mesh.radius
        var delta: Vector3 = (bodies[1-i].position - bodies[i].position)/radius
        var r: float = bodies[1-i].mesh.radius/radius
        var to_sun: Vector3 = (bodies[2].position-bodies[i].position)*6378.1
        illuminate(bodies[i],"earth" if i == 0 else "moon",day,to_sun,[Vector4(delta.x,delta.y,delta.z,r)])

static func eclipse_note(id: String, sim) -> String:
    if id not in Catalog.Moons.FLIGHTS and id not in ["moon","io","europa","ganymede","callisto"]:
        return ""
    var parent: String = Catalog.get_body(id).parent_id
    var receiver = sim.position_of(id)
    var toward_sun: Vector3 = -receiver.to_vector3().normalized()
    var delta: Vector3 = sim.position_of(parent).subtract(receiver).to_vector3()
    var depth := delta.dot(toward_sun)
    if depth <= 0.0:
        return ""
    var miss := delta.cross(toward_sun).length()
    var blocker: float = Catalog.get_body(parent).physical.radius_km
    var radius: float = Catalog.get_body(id).physical.radius_km
    var spread: float = depth * 695700.0 / receiver.to_vector3().length()
    if miss + spread + radius < blocker:
        return "In %s’s shadow" % parent.capitalize()
    if miss < blocker + spread + radius:
        return "Partial eclipse"
    return ""
