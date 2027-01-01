extends MultiMeshInstance3D
## Flight-only rendering. Catalog positions are estimates, meshes are illustrations.
const Zone = preload("res://world/belt_zone.gd")
const Orbit = preload("res://world/orbital_math.gd")
const Snapshot = preload("res://world/belt_snapshot.gd")
const AU := Zone.AU
const LIMIT := 192
const REACH := 1.05
var catalog: Snapshot
var badge := Label.new()
var indices := PackedInt32Array()
var upload := PackedFloat32Array()
var outer := false
var detailed := true
var strength := 0.0
var reach: float:
    get: return (16.0 if detailed else 12.0) if outer else (REACH if detailed else 0.78)
var coarse := PackedVector3Array()
var coarse_day := -INF
var enabled_ids := PackedInt32Array()

func setup(ui: Control, source: Snapshot, icy:=false) -> void:
    outer = icy
    catalog = source
    catalog.ensure_elements()
    for i in catalog.orbits.size():
        if i != catalog.feature_index.get("Ceres",-1) and i != catalog.feature_index.get("Vesta",-1):
            enabled_ids.append(i)
    var stone := SphereMesh.new()
    stone.radius = 1.0
    stone.height = 2.0
    stone.radial_segments = 16
    stone.rings = 9
    var material := ShaderMaterial.new()
    material.shader = preload("res://world/belt_rock.gdshader")
    material.set_shader_parameter("stone",preload("res://assets/moons/himalia.jpg"))
    material.set_shader_parameter("icy",outer)
    stone.material = material
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = stone
    multimesh.instance_count = LIMIT
    upload.resize(16*LIMIT)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    badge.position = Vector2(300,137)
    badge.size = Vector2(600,24)
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_theme_color_override("font_color",Color("edc38d"))
    badge.add_theme_color_override("font_outline_color",Color("020912"))
    badge.add_theme_constant_override("outline_size",4)
    badge.add_theme_font_size_override("font_size",13)
    badge.text = "MAIN BELT    /    JPL SBDB estimates    /    Sizes enlarged"
    if outer:
        badge.text = "KUIPER BELT    /    JPL SBDB estimates    /    Sizes enlarged"
        badge.add_theme_color_override("font_color",Color("a1e8ff"))
    ui.add_child(badge)
    clear_view()

func clear_view() -> void:
    hide()
    badge.hide()
    indices.clear()
    multimesh.visible_instance_count = 0

func _point(i: int, jd: float) -> PrecisionCoordinates.Coordinate:
    var orbit: Dictionary = catalog.orbits[i]
    return Orbit.orbit_position(orbit,(jd-float(orbit.epoch))*86400.0)

# Use rounded AU positions only to reject distant candidates. Recompute
# visible centers in scalar km before entering the camera's render frame.
func prepare(jd: float) -> void:
    if absf(jd-coarse_day) < 4.0:
        return
    coarse_day = jd
    coarse.resize(catalog.orbits.size())
    for i in enabled_ids:
        coarse[i] = _point(i,jd).to_vector3()/AU

func refresh(nav: AetherNavigationController, sim: CelestialSimulation, jd: float) -> void:
    var eye := nav.position_km
    strength = Zone.outer_weight(eye) if outer else Zone.weight(eye)
    if strength > 0.0:
        # Keep the target unobstructed on arrival, including Pluto's moons.
        for id in (["pluto","haumea","eris","makemake"] if outer else ["ceres","vesta"]):
            var separation: float = eye.subtract(sim.position_of(id)).length()/AU
            strength *= smoothstep(0.005,0.045,separation)
    if strength < 0.001:
        if visible: clear_view()
        return
    prepare(jd)
    var camera := nav.camera
    var inv := camera.basis.transposed()
    var origin := eye.to_vector3()/AU
    var forward := -camera.basis.z
    var range_sq := (reach+0.12)*(reach+0.12)
    var units := AU/nav.render_scale_km
    position = camera.position
    indices.clear()
    for i in enabled_ids:
        var approx := coarse[i]-origin
        if approx.length_squared()>range_sq or approx.dot(forward)<-0.12:
            continue
        var local := inv*approx
        if absf(local.x)>-local.z+0.2 or absf(local.y)>-local.z*0.65+0.2:
            continue
        var point := _point(i,jd)
        var offset := point.subtract(eye).to_vector3()/AU
        var distance := offset.length()
        if distance>=reach or distance<0.002:
            continue
        var view := inv*offset
        if view.z>=0.0 or absf(view.x)>-view.z*1.15 or absf(view.y)>-view.z*0.8:
            continue
        # Exaggerate silhouettes instead of compressing the orbital positions.
        # Bound angular size even if the pilot passes through a marker.
        var seed := fposmod((i+1)*0.61803398875,1.0)
        var radius := minf((0.00175+0.009*seed*seed*seed)*(14.0 if outer else 1.0),0.088*distance)
        radius *= strength * (1.0-smoothstep(reach*0.58,reach,distance)) * smoothstep(0.002,0.02,distance)
        if radius < 0.00045*distance: continue
        var slot := indices.size()
        var spin := fposmod((jd-2461200.5)*(1.0+seed*2.0)+i,TAU)
        var basis := Basis.from_euler(Vector3(seed*TAU,spin,i*0.735))
        var sun := -point.to_vector3().normalized()*0.5 + Vector3.ONE*0.5
        _pack(slot,basis.scaled(Vector3.ONE*radius*units),offset*units,sun,seed)
        indices.append(i)
        if indices.size()==LIMIT: break
    if not indices.is_empty():
        multimesh.buffer = upload
    multimesh.visible_instance_count = indices.size()
    visible = not indices.is_empty()
    badge.visible = visible

# One upload per frame. MultiMesh expects three rows of the affine transform
# followed by the four per-instance shader values.
func _pack(slot: int, b: Basis, pos: Vector3, light: Vector3, seed: float) -> void:
    var k := slot*16
    upload[k]=b.x.x
    upload[k+1]=b.y.x
    upload[k+2]=b.z.x
    upload[k+3]=pos.x
    upload[k+4]=b.x.y
    upload[k+5]=b.y.y
    upload[k+6]=b.z.y
    upload[k+7]=pos.y
    upload[k+8]=b.x.z
    upload[k+9]=b.y.z
    upload[k+10]=b.z.z
    upload[k+11]=pos.z
    upload[k+12]=light.x
    upload[k+13]=light.y
    upload[k+14]=light.z
    upload[k+15]=seed
