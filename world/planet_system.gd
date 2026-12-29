extends RefCounted
const Stars = preload("res://world/star_names.gd")
const Catalog = preload("res://world/celestial_catalog.gd")
const Surface = preload("res://world/planet.gdshader")
const Rings = preload("res://world/rings.gdshader")
const PROFILE = preload("res://assets/planets/saturn-rings.png")
# Illustrative texture longitudes. The bundled ephemeris covers positions only.
const MAP_OFFSETS := {"neptune": 2.52, "mars": -0.92}
const HAZE := {
    "mercury": Vector3.ZERO, "venus": Vector3(0.58,0.44,0.24),
    "mars": Vector3(0.33,0.15,0.075), "saturn": Vector3(0.21,0.17,0.12),
    "uranus": Vector3(0.11,0.34,0.42), "neptune": Vector3(0.09,0.21,0.52)
}

static func pole(id: String) -> Vector3:
    var physical: Dictionary = Catalog.get_body(id).physical
    return Stars.direction(physical.pole_ra,physical.pole_dec).normalized()

static func arrival_axis(id: String, light: Vector3) -> Vector3:
    if id != "saturn":
        return light.rotated(Vector3.UP,0.65)
    # View the illuminated face of the rings from above their plane.
    var north := pole(id)
    var side := 1.0 if light.dot(north) >= 0.0 else -1.0
    var tangent := light.slide(north).normalized().rotated(north,0.68)
    return tangent * cos(0.43) + north * side * sin(0.43)

static func annulus() -> ArrayMesh:
    var positions := PackedVector3Array()
    const STEPS := 320
    for i in STEPS + 1:
        var angle := TAU * i / STEPS
        var r := Vector3(sin(angle),0.0,cos(angle))
        positions.append(r * 1.232301)
        positions.append(r * 2.330901)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = positions
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,arrays)
    return mesh

static func setup(body: MeshInstance3D, id: String) -> void:
    var ratio: float = Catalog.get_body(id).physical.polar_ratio
    body.mesh.height = 2.0 * ratio
    var mat := ShaderMaterial.new()
    mat.shader = Surface
    mat.set_shader_parameter("surface_map",body.mesh.material.albedo_texture)
    mat.set_shader_parameter("rocky",id in ["mercury","mars"])
    mat.set_shader_parameter("haze",HAZE[id])
    mat.set_shader_parameter("polar_ratio",ratio)
    body.material_override = mat
    if id != "saturn":
        return
    mat.set_shader_parameter("ringed",true)
    mat.set_shader_parameter("ring_map",PROFILE)
    var disk := MeshInstance3D.new()
    disk.name = "Rings"
    disk.mesh = annulus()
    var ice := ShaderMaterial.new()
    ice.shader = Rings
    ice.set_shader_parameter("ring_map",PROFILE)
    ice.set_shader_parameter("polar_ratio",ratio)
    disk.material_override = ice
    disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    body.add_child(disk)

static func update(body: MeshInstance3D, id: String, day: float, light: Vector3, sun_distance_km: float) -> void:
    var period: float = Catalog.get_body(id).physical.rotational_period_seconds
    var spin := -1.0 if id in ["venus","uranus"] else 1.0
    var angle := fposmod(spin * day * TAU * 86400.0 / period,TAU) + float(MAP_OFFSETS.get(id,0.0))
    body.basis = Basis(Quaternion(Vector3.UP,pole(id))) * Basis(Vector3.UP,angle)
    var local_sun := body.basis.transposed() * light
    body.material_override.set_shader_parameter("local_sun",local_sun)
    body.material_override.set_shader_parameter("phase",fposmod(day * TAU,TAU))
    if id == "saturn":
        var ice: ShaderMaterial = body.get_node("Rings").material_override
        var solar_radius_km: float = Catalog.get_body("sun").physical.radius_km
        ice.set_shader_parameter("local_sun",local_sun)
        ice.set_shader_parameter("sun_radius_ratio",solar_radius_km / maxf(sun_distance_km,solar_radius_km))
