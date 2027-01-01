extends MultiMeshInstance3D
## Distant visual layer. No catalog records, navigation targets or events
## are created from the faint, illustrative grain between the orbital markers.
const Snapshot = preload("res://world/belt_snapshot.gd")
const AU := Snapshot.AU
const EPOCH := 2461200.5
const GRAINS := 28000
var outer := false
var catalog_count := 0

func setup(catalog: Snapshot, ids: PackedInt32Array, icy:=false) -> void:
    outer = icy
    catalog_count = ids.size()
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = QuadMesh.new()
    multimesh.instance_count = catalog_count+GRAINS
    multimesh.buffer = orbit_buffer(catalog,ids)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var material := ShaderMaterial.new()
    material.shader = preload("res://world/belt_sky.gdshader")
    material.set_shader_parameter("sample_count",catalog_count)
    material.set_shader_parameter("outer_belt",outer)
    material_override = material
    material.render_priority = -50
    set_detail(true)
    hide()

static func orbit_buffer(catalog: Snapshot, ids: PackedInt32Array) -> PackedFloat32Array:
    # Each instance stores the orbital frame and three orbital elements.
    # These are graphics attributes, never used for scientific coordinates.
    var rows := PackedFloat32Array()
    rows.resize((ids.size()+GRAINS)*12)
    for j in ids.size():
        var orbit: Dictionary = catalog.orbits[ids[j]]
        var axes := Snapshot.orbit_axes(orbit)
        var n: float = TAU*86400.0/float(orbit.orbital_period_seconds)
        var m: float = fposmod(float(orbit.mean_anomaly_at_epoch_rad)+(EPOCH-float(orbit.epoch))*n,TAU)
        var e: float = orbit.eccentricity
        var a := axes.x
        var b := axes.y
        var c := axes.z
        var k := j*12
        rows[k]=a.x
        rows[k+1]=b.x
        rows[k+2]=c.x
        rows[k+3]=m
        rows[k+4]=a.y
        rows[k+5]=b.y
        rows[k+6]=c.y
        rows[k+7]=e
        rows[k+8]=a.z
        rows[k+9]=b.z
        rows[k+10]=c.z
        rows[k+11]=n
    # Fixed seeds give the fine grain depth and parallax, even when paused.
    var rng := RandomNumberGenerator.new()
    rng.seed = 76501
    for j in range(ids.size(),ids.size()+GRAINS):
        var k := j*12
        rows[k]=1.0
        rows[k+5]=1.0
        rows[k+10]=1.0
        rows[k+3]=rng.randf()*TAU
        rows[k+7]=rng.randfn(0.0,0.022 if rng.randf()<0.72 else 0.068)
        rows[k+11]=rng.randf_range(2.10,3.28)
    return rows

func set_detail(full: bool) -> void:
    if multimesh:
        var count := (10000 if full else 3500) if outer else (GRAINS if full else 10000)
        multimesh.visible_instance_count = catalog_count + count

func refresh(nav: AetherNavigationController, jd: float, local_strength: float, reach: float) -> void:
    if catalog_count == 0:
        hide()
        return
    var cam := nav.camera
    # Bounds follow the camera because the shader projects the instances.
    if not custom_aabb.has_point(cam.position):
        custom_aabb = AABB(cam.position-Vector3.ONE*20.0,Vector3.ONE*40.0)
    var eye := nav.position_km
    var mat: ShaderMaterial = material_override
    mat.set_shader_parameter("eye_au",Vector3(eye.x/AU,eye.y/AU,eye.z/AU))
    mat.set_shader_parameter("elapsed_days",jd-EPOCH)
    mat.set_shader_parameter("shell",cam.far*0.75)
    mat.set_shader_parameter("handoff",Vector2(local_strength,reach))
    show()
