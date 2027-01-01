extends Control

# Orthographic view of the 3D orbit model. Use the same transform for
# drawing, selection, tracking and labels.
var yaw := 0.0
var tilt := 0.0
var right := Vector3.RIGHT
var down := Vector3.BACK
var rotating := false
var pivot := Vector3.ZERO

func flatten(p:Vector3) -> Vector2:
    return Vector2(p.dot(right),p.dot(down))

func orient(azimuth:float,inclination:float) -> void:
    # Rotate about the chart center, anchored to the inspected body when
    # centered on it. This prevents a big jump at high magnification.
    if not rotating:
        _set_pivot()
    yaw = wrapf(azimuth,-PI,PI)
    tilt = clampf(inclination,0.0,deg_to_rad(84.0))
    right = Vector3(cos(yaw),0,sin(yaw))
    down = Vector3(-sin(yaw)*cos(tilt),-sin(tilt),cos(yaw)*cos(tilt))
    focus = flatten(pivot)
    target = focus
    anchored = false
    map.update_projection()

func _set_pivot() -> void:
    pivot = right*focus.x+down*focus.y
    if focus.length_squared()<0.000001:
        pivot = Vector3.ZERO
        return
    var selected: Vector3 = map.sample_set.points[map.rock] if map.rock>=0 else map.world_points[map.selected]
    var normal := right.cross(down)
    if flatten(selected).distance_to(focus)*pixels<60.0:
        pivot += normal*selected.dot(normal)
    elif absf(normal.y)>0.01:
        pivot -= normal*(pivot.y/normal.y)

var map
var focus := Vector2.ZERO
var target := Vector2.ZERO
var pixels := 7.0
var requested := 7.0
var dragging := false
var start := Vector2.ZERO
var anchor := Vector2.ZERO
var anchor_world := Vector2.ZERO
var anchored := false
var stars := PackedVector2Array()

func reset() -> void:
    focus = Vector2.ZERO
    target = focus
    pixels = 7.0
    requested = pixels
    dragging = false
    rotating = false
    anchored = false
    if stars.is_empty():
        var rng := RandomNumberGenerator.new()
        rng.seed = 1701
        for i in 290:
            stars.append(Vector2(rng.randf()*size.x,rng.randf()*size.y))
    queue_redraw()

func project(au:Vector2) -> Vector2:
    return size/2.0+(au-focus)*pixels

func unproject(screen:Vector2) -> Vector2:
    return focus+(screen-size/2.0)/pixels

func zoom_center(factor: float) -> void:
    zoom_at(size/2.0,factor)

func zoom_at(point:Vector2,factor:float) -> void:
    anchored = true
    anchor = point-size/2.0
    anchor_world = unproject(point)
    requested = clampf(requested*factor,1.8,1600.0)
    target = anchor_world-anchor/requested

func frame(center:Vector2,scale_px:float) -> void:
    anchored = false
    target = center
    requested = scale_px

func _process(delta:float) -> void:
    if not is_visible_in_tree() or (focus==target and pixels==requested):
        return
    var weight := 1.0-exp(-12.0*delta)
    pixels = exp(lerpf(log(pixels),log(requested),weight))
    if absf(pixels-requested)<requested*0.0002:
        pixels = requested
    focus = anchor_world-anchor/pixels if anchored else focus.lerp(target,weight)
    if focus.distance_to(target)*pixels < 0.05 and pixels==requested:
        focus = target
    queue_redraw()

func pick(pos:Vector2) -> int:
    var best := 10.0
    var index := -1
    for i in map.sample_set.points.size():
        var distance := pos.distance_to(project(map.rock_xy(i)))
        if distance<best:
            index = i
            best = distance
    return index

func _click(point:Vector2) -> void:
    var best := 13.0
    var id := ""
    for key in map.IDS + map.ASTEROID_IDS + map.OUTER_IDS:
        if not marker_visible(key):
            continue
        var d := point.distance_to(_pos(key))
        if d<best:
            id = key
            best = d
    if not id.is_empty():
        # A direct click should never throw away the user's zoom or pan.
        map.choose(id,false)
    else:
        var index := pick(point)
        for name in map.ASTEROID_IDS:
            if index >= 0 and index == map.sample_set.feature_index.get(name.capitalize(),-1):
                map.choose(name,false)
                return
        map.select_rock(index)

func _gui_input(event:InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            rotating = event.pressed
            if rotating:
                dragging = false
                _set_pivot()
        elif event.button_index==MOUSE_BUTTON_LEFT:
            dragging = event.pressed
            if dragging:
                start = event.position
            elif event.position.distance_to(start)<4:
                _click(event.position)
        elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            zoom_at(event.position,1.36 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.36)
    elif event is InputEventMouseMotion and rotating:
        orient(yaw+event.relative.x*0.006,tilt+event.relative.y*0.006)
    elif event is InputEventMouseMotion and dragging:
        anchored = false
        focus -= event.relative/pixels
        target = focus
        requested = pixels
        queue_redraw()
    accept_event()

func _text(point:Vector2,caption:String,ink:Color,px:=13) -> void:
    var font := ThemeDB.fallback_font
    draw_string_outline(font,point,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("050b16"))
    draw_string(font,point,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func active_inner(id:String) -> bool:
    return (map.rock<0 and map.selected==id) or (map.rock==map.sample_set.nearest and id==map.reference_id)

func marker_visible(id:String) -> bool:
    if id in map.ASTEROID_IDS and pixels < 40.0 and not _active(id):
        return false
    if pixels<21.0 and map.world_points[id].length()<2.0 and id!="sun" and not active_inner(id):
        return false
    return Rect2(Vector2(0,30),size-Vector2(0,30)).has_point(_pos(id))

func _markers() -> Array:
    var ids: Array = []
    for id in map.IDS + map.ASTEROID_IDS + map.OUTER_IDS:
        if marker_visible(id):
            ids.append(id)
    if map.rock<0 and map.selected in ids:
        ids.erase(map.selected)
        ids.push_front(map.selected)
    if map.rock>=0 and Rect2(Vector2(0,30),size-Vector2(0,30)).has_point(project(map.rock_xy(map.rock))):
        ids.push_front("rock")
    return ids

func _pos(id:String) -> Vector2:
    if id == "rock":
        return project(map.rock_xy(map.rock))
    return project(flatten(map.world_points[id]))

func _name(id:String) -> String:
    return map.sample_set.names[map.rock] if id=="rock" else id.capitalize()

func _active(id:String) -> bool:
    return id=="rock" or (map.rock<0 and map.selected==id)

func layout_labels() -> Dictionary:
    var labels := {}
    var ids := _markers()
    var occupied: Array[Rect2] = [Rect2(0,size.y-54,194,54)]
    var safe := Rect2(6,36,size.x-12,size.y-42)
    for id in ids:
        var half := Vector2.ONE*(12.0 if _active(id) else 8.0)
        occupied.append(Rect2(_pos(id)-half,half*2.0))
    for id in ids:
        var pos := _pos(id)
        var px := 15 if _active(id) else 13
        var dims := ThemeDB.fallback_font.get_string_size(_name(id),HORIZONTAL_ALIGNMENT_LEFT,-1,px).ceil()+Vector2(6,4)
        for direction in [Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(-1,1),Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
            var offset: Vector2 = direction*(dims*0.5+Vector2(14,10))
            var box := Rect2((pos+offset-dims*0.5).round(),dims)
            if not safe.encloses(box) or occupied.any(func(other:Rect2):return other.intersects(box)):
                continue
            labels[id] = box
            occupied.append(box.grow(2))
            break
    return labels

func _path(points:PackedVector3Array,tint:Color,width:float) -> void:
    var projected := PackedVector2Array()
    projected.resize(points.size())
    for i in points.size():
        projected[i] = project(flatten(points[i]))
    draw_polyline(projected,tint,width,true)

func _draw() -> void:
    if not is_visible_in_tree() or map==null or map.positions.is_empty():
        return
    var bounds := Rect2(Vector2.ZERO,size)
    draw_rect(bounds,Color("030915"))
    for star in stars:
        draw_circle(star,0.8,Color("819bc362"))
    var mint := Color("79e6cf")
    var gold := Color("ffc284")
    for id in map.paths:
        var active := _active(id)
        if id in map.OUTER_IDS and not active and not map.outer:
            continue
        _path(map.paths[id],Color("448e92") if active else Color("25425b"),1.5 if active else 1.0)
    if map.rock>=0 and not map.trace.is_empty():
        _path(map.trace,Color("c49462"),1.4)
    # Three batches give depth cues without thousands of individual nodes.
    var dots := [PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
    var normal := right.cross(down)
    var rocks: PackedVector3Array = map.sample_set.points
    # Avoid a second dot for each featured body when its Horizons marker is drawn.
    var replaced: Array[int] = []
    for id in map.ASTEROID_IDS:
        if marker_visible(id):
            replaced.append(map.sample_set.feature_index.get(id.capitalize(),-1))
    for i in rocks.size():
        if i in replaced:
            continue
        var p := rocks[i]
        var pixel := project(flatten(p))
        if bounds.has_point(pixel):
            var depth := p.dot(normal)/(15.0 if map.outer else 1.0)
            var band := 0 if depth>0.26 else (2 if depth< -0.26 else 1)
            dots[band].append(pixel)
            dots[band].append(pixel+Vector2(0.85,0.45))
    var colors := [Color("95817288"),Color("dbb895a0"),Color("ffdaaade")]
    if map.outer:
        colors = [Color("6982af7d"),Color("88c7e3ad"),Color("b8ecffdb")]
    for band in 3:
        if not dots[band].is_empty():
            draw_multiline(dots[band],colors[band],(1.0 if pixels<100 else 1.7)+band*0.35)
    if map.rock>=0 and map.rock==map.sample_set.nearest:
        draw_dashed_line(project(map.positions[map.reference_id]),_pos("rock"),Color("d3ab7f"),1.2,5.0)
    var labels := layout_labels()
    var ids := _markers()
    ids.reverse()
    for id in ids:
        var point := _pos(id)
        var tint: Color = gold
        if id in map.OUTER_IDS or (id=="rock" and map.outer):
            tint = Color("a2e6ff")
        elif id in map.IDS:
            tint = Color(map.COLORS[map.IDS.find(id)])
        var r := 7.0 if id=="sun" else 4.5
        if id=="sun":
            for layer in 12:
                draw_circle(point,9.0+layer*2.5,Color(1.0,0.55,0.13,0.048*(1.0-layer/12.0)))
        draw_circle(point,r+3,Color(tint,0.14))
        draw_circle(point,r,tint,true,-1,true)
        if _active(id):
            draw_arc(point,r+7,0,TAU,40,gold if id=="rock" else mint,1.8,true)
        if id in labels:
            var px := 15 if _active(id) else 13
            var origin: Vector2 = labels[id].position+Vector2(3,2+ThemeDB.fallback_font.get_ascent(px))
            _text(origin,_name(id),mint if _active(id) and id!="rock" else tint,px)
    draw_rect(Rect2(0,0,size.x,30),Color("060d19fa"))
    var mode := "TOP VIEW" if tilt==0.0 else "TILT   %d°" % roundi(rad_to_deg(tilt))
    _text(Vector2(16,20),mode+"    /    Estimated orbits    /    Markers enlarged",Color("9db7cd"),12)
    var caption := "%d Kuiper Belt objects" if map.outer else "%d main-belt objects"
    _text(Vector2(672,20),caption % rocks.size(),Color("a2e6ff") if map.outer else gold,13)
    var au := 10.0 if pixels<15 else (1.0 if pixels<150 else 0.1)
    var edge := Vector2(18,size.y-18)
    draw_line(edge,edge+Vector2(pixels*au,0),mint,2.0)
    _text(edge+Vector2(0,-8),str(au)+" AU",mint)
    draw_rect(bounds,Color("22364c"),false,1.0)
