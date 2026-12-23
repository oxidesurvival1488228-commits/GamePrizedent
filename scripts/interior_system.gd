extends Node3D
signal building_entered(title: String)
signal building_exited
var limo: Node3D
var cabin_camera: Camera3D
var active_player: CharacterBody3D
var saved_position := Vector3.ZERO
var active_room := ""
var room_nodes: Dictionary = {}
var exit_layer: CanvasLayer
func setup(target_limo: Node3D) -> void:
    limo = target_limo
    _build_limo_cabin()
    _build_rooms()
func _build_limo_cabin() -> void:
    if not is_instance_valid(limo):
        return
    _part(limo,Vector3(1.75,0.12,3.8),Vector3(0,0.72,0),Color(0.025,0.03,0.04))
    for side in [-1.0,1.0]:
        _part(limo,Vector3(0.52,0.48,0.72),Vector3(side*0.52,0.95,-0.65),Color(0.12,0.08,0.06))
        _part(limo,Vector3(0.52,0.48,0.72),Vector3(side*0.52,0.95,0.72),Color(0.12,0.08,0.06))
    _part(limo,Vector3(1.4,0.42,0.12),Vector3(0,1.05,1.35),Color(0.035,0.045,0.055))
    cabin_camera = Camera3D.new()
    cabin_camera.name = "LimoCabinCamera"
    cabin_camera.position = Vector3(0,1.48,0.85)
    cabin_camera.rotation_degrees = Vector3(-2,180,0)
    cabin_camera.fov = 76
    limo.add_child(cabin_camera)
    cabin_camera.current = false
func _build_rooms() -> void:
    var specs := [{"name":"МВД","title":"Министерство внутренних дел","center":Vector3(0,-50,0),"kind":"reception"},{"name":"Администрация","title":"Городская администрация","center":Vector3(30,-50,0),"kind":"office"},{"name":"Больница","title":"Центральная больница","center":Vector3(60,-50,0),"kind":"ward"}]
    for spec in specs:
        var room := Node3D.new()
        room.name = "Interior_"+str(spec.name)
        room.position = spec.center
        add_child(room)
        _room_box(room,Vector3(0,-0.15,0),Vector3(18,0.3,14),Color(0.19,0.22,0.25))
        _room_box(room,Vector3(0,2,-7),Vector3(18,4,0.3),Color(0.28,0.32,0.37))
        _room_box(room,Vector3(-9,2,0),Vector3(0.3,4,14),Color(0.28,0.32,0.37))
        _room_box(room,Vector3(9,2,0),Vector3(0.3,4,14),Color(0.28,0.32,0.37))
        _room_box(room,Vector3(0,2,7),Vector3(18,4,0.3),Color(0.28,0.32,0.37))
        var sign := Label3D.new()
        sign.text = str(spec.title)
        sign.position = Vector3(0,3.4,-6.7)
        sign.font_size = 34
        room.add_child(sign)
        if spec.kind == "reception":
            _room_box(room,Vector3(0,0.65,-2.5),Vector3(6,1.3,1),Color(0.34,0.22,0.12))
            _zone(room,"СТОЙКА ПРИЁМА",Vector3(0,0.1,-1.2))
        elif spec.kind == "office":
            _room_box(room,Vector3(0,0.8,-2),Vector3(4,1.6,2),Color(0.3,0.18,0.1))
            _room_box(room,Vector3(0,0.55,2),Vector3(1.4,1.1,1.2),Color(0.12,0.12,0.13))
            _zone(room,"КАБИНЕТ",Vector3(0,0.1,0))
        else:
            for x in [-4.0,0.0,4.0]:
                _room_box(room,Vector3(x,0.45,-1),Vector3(2.4,0.9,3.4),Color(0.72,0.75,0.78))
            _zone(room,"ПАЛАТА",Vector3(0,0.1,2))
        room.visible = false
        room_nodes[spec.name] = room
func _room_box(parent: Node3D,pos: Vector3,size: Vector3,color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh.material_override = mat
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    parent.add_child(body)
func _part(parent: Node3D,size: Vector3,pos: Vector3,color: Color) -> void:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh.material_override = mat
    parent.add_child(mesh))
func _zone(parent: Node3D,label: String,pos: Vector3) -> void:
    var area := Area3D.new()
    area.position = pos
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.8,1.8,2.8)
    shape.shape = box
    area.add_child(shape)
    parent.add_child(area)
    area.body_entered.connect(func(body: Node3D):
        if body.is_in_group("player"):
            var hud := get_tree().get_first_node_in_group("mobile_hud")
            if hud != null:
                hud.set_objective("Зона: "+label+". Доступны служебные действия по этому месту.")
    )
    var text := Label3D.new()
    text.text = label
    text.position = pos+Vector3(0,1.4,0)
    text.font_size = 22
    parent.add_child(text)
func enter_limo(player: CharacterBody3D) -> void:
    active_player = player
    player.set_control_enabled(false)
    player.visible = false
    player.camera.current = false
    cabin_camera.current = true
    cabin_camera.position = Vector3(0,1.7,1.1)
    var tween := create_tween()
    tween.tween_property(cabin_camera,"position",Vector3(0,1.48,0.85),0.45)
func exit_limo(player: CharacterBody3D) -> void:
    cabin_camera.current = false
    player.visible = true
    player.global_position = limo.global_position + limo.global_transform.basis.x*2.5 + Vector3.UP*0.1
    player.camera.current = true
    player.set_control_enabled(true)
func enter_building(title: String,player: CharacterBody3D) -> bool:
    var key := "МВД" if title.contains("внутренних дел") else "Администрация" if title.contains("администрац") else "Больница" if title.contains("больниц") else ""
    if key == "" or not room_nodes.has(key):
        return false
    active_player = player
    saved_position = player.global_position
    active_room = key
    for room_key in room_nodes:
        (room_nodes[room_key] as Node3D).visible = room_key == key
    player.global_position = (room_nodes[key] as Node3D).global_position + Vector3(0,0.1,3.8)
    player.set_control_enabled(true)
    player.velocity = Vector3.ZERO
    player.camera.current = true
    _show_exit_button()
    building_entered.emit(title)
    return true
func exit_building() -> void:
    if active_room == "" or not is_instance_valid(active_player):
        return
    (room_nodes[active_room] as Node3D).visible = false
    active_player.global_position = saved_position
    active_player.set_control_enabled(true)
    active_room = ""
    if is_instance_valid(exit_layer):
        exit_layer.queue_free()
        exit_layer = null
    building_exited.emit()
func _show_exit_button() -> void:
    exit_layer = CanvasLayer.new()
    exit_layer.layer = 90
    get_tree().root.add_child(exit_layer)
    var button := Button.new()
    button.text = "ВЫЙТИ ИЗ ЗДАНИЯ"
    button.position = Vector2(850,30)
    button.size = Vector2(300,64)
    exit_layer.add_child(button)
    button.pressed.connect(func(): exit_building())
