extends Node3D
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HUD_SCENE := preload("res://scenes/mobile_hud.tscn")
const BUILDING_SCENE := preload("res://scenes/building.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const MOTORCADE_SCRIPT := preload("res://scripts/motorcade_manager.gd")
const TERMINAL_SCRIPT := preload("res://scripts/presidential_terminal.gd")
const NPC_SCRIPT := preload("res://scripts/npc_dialogue.gd")
const BODYGUARD_SCRIPT := preload("res://scripts/bodyguard.gd")
const CITY_SCRIPT := preload("res://scripts/city_atmosphere.gd")
const PHONE_SCRIPT := preload("res://scripts/president_phone.gd")
const AUDIO_SCRIPT := preload("res://scripts/audio_asset_manager.gd")
const INTERIOR_SCRIPT := preload("res://scripts/interior_system.gd")
const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")
var player
var hud
var motorcade
var cinematic_camera: Camera3D
var current_location := "government"
var cutscene_running := false
var pps_checkpoint: Node3D
var camera_offset := Vector3(12,8,12)
var is_in_limo := false
var personal_car: Node3D
var is_in_personal_car := false
var emergency_checkpoints: Array[Node3D] = []
var save_path := "user://iron_mandate.cfg"
var save_clock := 0.0
var terminal_open := false
var terminal_instance
var saved_terminal_data: Dictionary = {}
var government_desk: Node3D
var terminal_camera: Camera3D
var nearest_npc
var npc_interaction_active := false
var active_operation := ""
var operation_target: Node3D
var operation_started := false
var operation_time_left := 180.0
var mission_hostages: Array[Node3D] = []
var city_system: Node3D
var phone
var nearest_mission_enemy: Node3D
var audio_system: Node
var interior_system: Node3D
var active_building_door: Node3D
var building_door_original_x := 0.0
func _ready() -> void:
    _make_world()
    audio_system = Node.new()
    audio_system.set_script(AUDIO_SCRIPT)
    add_child(audio_system)
    player = PLAYER_SCENE.instantiate()
    player.position = Vector3(0,0.1,29.5)
    add_child(player)
    hud = HUD_SCENE.instantiate()
    add_child(hud)
    city_system = Node3D.new()
    city_system.set_script(CITY_SCRIPT)
    add_child(city_system)
    city_system.setup(player)
    player.gunshot.connect(city_system.on_gunshot)
    phone = CanvasLayer.new()
    phone.set_script(PHONE_SCRIPT)
    add_child(phone)
    hud.phone_pressed.connect(func(): phone.visible = not phone.visible)
    hud.interact_pressed.connect(_on_interact)
    hud.decree_selected.connect(_on_decree_selected)
    hud.destination_selected.connect(_on_destination_selected)
    hud.vehicle_interact_pressed.connect(_on_vehicle_interact)
    hud.personal_vehicle_interact_pressed.connect(_on_personal_vehicle_interact)
    hud.identity_present_pressed.connect(_on_present_identity)
    hud.identity_card_pressed.connect(hud.show_identity_card)
    hud.operation_selected.connect(_start_operation)
    hud.restart_pressed.connect(_restart_from_save)
    hud.operation_report_closed.connect(_return_from_operation)
    hud.desk_pressed.connect(_on_desk_pressed)
    player.set_hud(hud)
    _make_building(Vector3(10,0,-13),Vector3(12,8,8),"Министерство внутренних дел")
    _make_building(Vector3(-8,0,10),Vector3(8,6,8),"Городская администрация")
    _make_building(Vector3(34,0,10),Vector3(9,7,10),"Центральная больница")
    _make_building(Vector3(-35,0,-14),Vector3(9,7,9),"ФСБ")
    _make_building(Vector3(35,0,-14),Vector3(9,7,9),"Следственный комитет")
    _make_street_props()
    _make_government_desk()
    _spawn_enemies()
    _spawn_dialogue_npcs()
    _spawn_bodyguards()
    _spawn_motorcade()
    interior_system = Node3D.new()
    interior_system.name = "InteriorSystem"
    interior_system.set_script(INTERIOR_SCRIPT)
    add_child(interior_system)
    interior_system.call("setup",motorcade.limo)
    interior_system.connect("building_exited",Callable(self,"_close_building_door"))
    _spawn_personal_car()
    _spawn_cinematic_camera()
    _load_game()
    if not FileAccess.file_exists(save_path):
        hud.set_objective("Вы на парковке правительства. Подойдите к лимузину и сядьте.")
func _process(delta: float) -> void:
    if not cutscene_running:
        save_clock += delta
        if save_clock >= 5.0:
            save_clock = 0.0
            _save_game()
        var near_limo: bool = not is_in_personal_car and (is_in_limo or player.global_position.distance_to(motorcade.limo.global_position) <= 4.5)
        hud.show_vehicle_interact(near_limo,is_in_limo)
        var near_personal: bool = is_in_personal_car or player.global_position.distance_to(personal_car.global_position) <= 4.0
        hud.show_personal_vehicle_interact(near_personal,is_in_personal_car)
        if is_in_personal_car:
            _drive_personal_car(delta)
        var near_desk: bool = player.global_position.distance_to(government_desk.global_position) <= 3.2 and not is_in_limo
        hud.show_desk_interact(near_desk)
        _update_nearest_npc()
        _update_operation_state()
    if cutscene_running and is_instance_valid(motorcade.limo):
        cinematic_camera.global_position = motorcade.limo.global_position+camera_offset
        cinematic_camera.look_at(motorcade.limo.global_position+Vector3(0,1,0),Vector3.UP)
func _make_world() -> void:
    add_child(_box("Площадь и дороги",Vector3(0,-0.3,-8),Vector3(100,0.5,100),Color(0.18,0.2,0.22)))
    add_child(_box("Главная улица",Vector3(0,-0.02,8),Vector3(12,0.08,65),Color(0.09,0.1,0.11)))
    add_child(_box("Парковка правительства",Vector3(0,0.01,24),Vector3(50,0.1,45),Color(0.25,0.27,0.29)))
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-30,0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 65.0
    add_child(sun)
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55,0.6,0.68)
    env.ambient_light_energy = 0.65
    world_env.environment = env
    add_child(world_env)
func _make_building(pos: Vector3,size: Vector3,title: String) -> void:
    var token := "hospital" if title.contains("больниц") else "police" if title.contains("внутренних дел") else "office"
    var imported := MODEL_LOADER.instantiate_model("buildings",[token])
    if imported != null:
        imported.name = "Imported_"+title
        imported.position = pos
        var scale_factor := minf(size.x/12.0,size.z/12.0)
        imported.scale = Vector3.ONE * maxf(0.6,scale_factor)
        add_child(imported)
        MODEL_LOADER.play_first_animation(imported)
    else:
        add_child(_box(title,pos+Vector3(0,size.y/2,0),size,Color(0.38,0.42,0.46)))
    var entrance := _box("Вход",pos+Vector3(0,1.1,size.z/2+0.08),Vector3(1.7,2.2,0.18),Color(0.12,0.16,0.2))
    entrance.add_to_group("building_doors")
    add_child(entrance)
    var sign := Label3D.new()
    sign.text = title
    sign.font_size = 30
    sign.position = pos+Vector3(0,size.y+0.4,size.z/2+0.2)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(sign)
    var trigger = BUILDING_SCENE.instantiate()
    trigger.position = pos+Vector3(0,1.5,size.z/2+2)
    trigger.building_title = title
    add_child(trigger)

func _resolve_map_destination(requested: Vector3):
    if absf(requested.x) > 42.0 or absf(requested.z) > 42.0:
        return null
    var origin := Vector3(requested.x,0.2,requested.z)
    var target := Vector3(requested.x,-10.0,requested.z)
    var query := PhysicsRayQueryParameters3D.create(origin,target)
    query.collision_mask = 1
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return null
    var point: Vector3 = hit.position
    if point.y < -0.2 or point.y > 2.0:
        return null
    return Vector3(point.x,point.y+0.12,point.z)

func _make_government_desk() -> void:
    government_desk = Node3D.new()
    government_desk.name = "GovernmentPresidentialDesk"
    government_desk.position = Vector3(0,0,17)
    add_child(government_desk)
    government_desk.add_child(_visual_box(Vector3(3.2,0.18,1.4),Vector3(0,1.05,0),Color(0.24,0.12,0.055)))
    government_desk.add_child(_visual_box(Vector3(0.18,1.0,0.18),Vector3(-1.35,0.5,0),Color(0.16,0.09,0.045)))
    government_desk.add_child(_visual_box(Vector3(0.18,1.0,0.18),Vector3(1.35,0.5,0),Color(0.16,0.09,0.045)))
    government_desk.add_child(_visual_box(Vector3(1.0,0.06,0.65),Vector3(0,1.18,-0.1),Color(0.02,0.035,0.05)))
    government_desk.add_child(_visual_box(Vector3(0.12,0.45,0.12),Vector3(0,0.92,-0.1),Color(0.12,0.13,0.15)))
    government_desk.add_child(_visual_box(Vector3(1.35,0.12,0.18),Vector3(0,0.68,2.1),Color(0.12,0.1,0.08)))
    government_desk.add_child(_visual_box(Vector3(1.2,0.9,0.16),Vector3(0,1.1,2.8),Color(0.14,0.11,0.09)))
    var area := Area3D.new()
    area.name = "DeskInteractionZone"
    var shape_node := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(4.5,2.5,4.0)
    shape_node.shape = shape
    shape_node.position.y = 1.2
    area.add_child(shape_node)
    government_desk.add_child(area)
    terminal_camera = Camera3D.new()
    terminal_camera.name = "PresidentialMonitorCamera"
    add_child(terminal_camera)
    terminal_camera.global_position = Vector3(0,2.35,13.5)
    terminal_camera.look_at(Vector3(0,1.18,16.9),Vector3.UP)
    terminal_camera.current = false

func _make_street_props() -> void:
    for cover_data in [{"pos":Vector3(-7,0.65,-4),"size":Vector3(2.2,1.3,1.0)},{"pos":Vector3(8,0.65,-17),"size":Vector3(2.0,1.3,1.0)},{"pos":Vector3(1,0.65,-28),"size":Vector3(2.4,1.3,1.0)}]:
        var cover := _box("AI_Укрытие",cover_data.pos,cover_data.size,Color(0.22,0.25,0.28))
        cover.add_to_group("ai_cover")
        add_child(cover)
    for i in range(8):
        var x := -25.0 if i%2==0 else 25.0
        var z := -35.0+float(i)*9.0
        var lamp := MODEL_LOADER.instantiate_model("city",["street_lamp"])
        if lamp != null:
            lamp.position = Vector3(x,0,z)
            add_child(lamp)
        else:
            add_child(_box("Фонарь",Vector3(x,2.2,z),Vector3(0.18,4.4,0.18),Color(0.12,0.13,0.14)))
func _spawn_enemies() -> void:
    var positions := [Vector3(-8,0.1,-3),Vector3(9,0.1,-7),Vector3(5,0.1,-25)]
    for i in range(positions.size()):
        var enemy := CharacterBody3D.new()
        enemy.set_script(ENEMY_SCRIPT)
        enemy.set("enemy_type",i)
        enemy.position = positions[i]
        add_child(enemy)
        var profile := Node3D.new()
        profile.set_script(NPC_SCRIPT)
        profile.set("npc_name",["Денис Кравцов","Павел Орлов","Роман Седых"][get_child_count()%3])
        profile.set("role","Бандит")
        profile.set("show_body",false)
        profile.add_to_group("dialogue_npcs")
        enemy.add_child(profile)
        enemy.set("npc_profile",profile)
func _spawn_dialogue_npcs() -> void:
    var entries := [
        {"name":"Сергей Климов","role":"ППС","position":Vector3(4,0,-10)},
        {"name":"Марина Белова","role":"Сотрудник учреждения","position":Vector3(-19,0,-2)},
        {"name":"Олег Миронов","role":"Телохранитель","position":Vector3(3,0,20)},
        {"name":"Анна Лебедева","role":"Прохожий","position":Vector3(12,0,5)}
    ]
    for entry in entries:
        var actor := Node3D.new()
        actor.set_script(NPC_SCRIPT)
        actor.set("npc_name",entry.name)
        actor.set("role",entry.role)
        actor.position = entry.position
        add_child(actor)

func _update_nearest_npc() -> void:
    nearest_npc = null
    var best := 3.8
    for candidate in get_tree().get_nodes_in_group("dialogue_npcs"):
        if not is_instance_valid(candidate):
            continue
        var distance: float = player.global_position.distance_to(candidate.global_position)
        if distance < best:
            best = distance
            nearest_npc = candidate
    if is_instance_valid(nearest_npc):
        hud.show_interact("NPC: "+str(nearest_npc.get("npc_name"))+" — "+str(nearest_npc.get("role")) )
        npc_interaction_active = true
    elif npc_interaction_active:
        hud.hide_interact()
        npc_interaction_active = false

func _spawn_bodyguards() -> void:
    for i in range(3):
        var guard := CharacterBody3D.new()
        guard.set_script(BODYGUARD_SCRIPT)
        guard.set("follow_index",i)
        guard.position = Vector3(-2.0+float(i)*2.0,0.1,25.0+float(i))
        add_child(guard)

func _spawn_motorcade() -> void:
    motorcade = Node3D.new()
    motorcade.name = "PresidentialMotorcade"
    motorcade.set_script(MOTORCADE_SCRIPT)
    add_child(motorcade)
    motorcade.park_at_government()
func _spawn_personal_car() -> void:
    personal_car = Node3D.new()
    personal_car.name = "PresidentialPersonalCar"
    personal_car.position = Vector3(7,0.1,26)
    add_child(personal_car)
    var imported_car := MODEL_LOADER.instantiate_model("vehicles",["sports","sedan","car"])
    if imported_car != null:
        imported_car.name = "ImportedPersonalCar"
        imported_car.scale = Vector3.ONE * 0.9
        personal_car.add_child(imported_car)
    else:
        personal_car.add_child(_visual_box(Vector3(2.0,0.65,4.0),Vector3(0,0.72,0),Color(0.12,0.28,0.42)))
        personal_car.add_child(_visual_box(Vector3(1.7,0.35,1.8),Vector3(0,1.18,-0.15),Color(0.08,0.14,0.19)))
        for x in [-0.95,0.95]:
            for z in [-1.25,1.25]:
                personal_car.add_child(_visual_box(Vector3(0.22,0.48,0.65),Vector3(x,0.48,z),Color(0.025,0.025,0.03)))
    var label := Label3D.new()
    label.text = "ЛИЧНЫЙ АВТОМОБИЛЬ"
    label.position = Vector3(0,2.0,0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    personal_car.add_child(label)

func _drive_personal_car(delta: float) -> void:
    var input_vector := Input.get_vector("move_left","move_right","move_forward","move_back")
    if player.joystick_vector.length() > 0.12:
        input_vector = player.joystick_vector
    if input_vector.length() <= 0.08:
        return
    personal_car.rotate_y(-input_vector.x * delta * 1.8)
    var forward := -personal_car.global_transform.basis.z
    var speed := 13.0 if Input.is_action_pressed("run") or hud.is_running else 8.0
    personal_car.global_position += forward * -input_vector.y * speed * delta
    personal_car.global_position.y = 0.1
    player.global_position = personal_car.global_position

func _on_personal_vehicle_interact() -> void:
    if is_in_personal_car:
        is_in_personal_car = false
        player.visible = true
        player.global_position = personal_car.global_position + personal_car.global_transform.basis.x * 2.0 + Vector3.UP * 0.1
        player.camera.current = true
        player.set_control_enabled(true)
        hud.show_personal_vehicle_interact(false,false)
        hud.set_objective("Вы вышли из личного автомобиля.")
    elif player.global_position.distance_to(personal_car.global_position) <= 4.0 and not is_in_limo:
        is_in_personal_car = true
        player.visible = false
        player.set_control_enabled(false)
        hud.show_personal_vehicle_interact(true,true)
        hud.set_objective("Вы за рулём личного автомобиля. WASD или джойстик — движение, «БЕГ» — ускорение.")

func _spawn_cinematic_camera() -> void:
    cinematic_camera = Camera3D.new()
    cinematic_camera.name = "MotorcadeCinematicCamera"
    add_child(cinematic_camera)
    cinematic_camera.current = false
    cinematic_camera.fov = 72.0
func _on_destination_selected(destination_id: String,destination: Vector3) -> void:
    var grounded = _resolve_map_destination(destination)
    if grounded == null:
        hud.set_objective("Метка вне городской зоны или не попала на землю. Выберите точку внутри Новограда.")
        return
    destination = grounded
    if cutscene_running or not is_in_limo or destination_id == current_location:
        if not is_in_limo:
            hud.set_objective("Сначала подойдите к лимузину и нажмите «СЕСТЬ В ЛИМУЗИН».")
        return
    _run_motorcade_cutscene(destination_id,destination)
func _run_motorcade_cutscene(destination_id: String,destination: Vector3) -> void:
    cutscene_running = true
    player.set_control_enabled(false)
    hud.close_map()
    await hud.fade_to_black(0.35)
    player.visible = false
    player.camera.current = false
    cinematic_camera.global_position = motorcade.limo.global_position+camera_offset
    cinematic_camera.look_at(motorcade.limo.global_position,Vector3.UP)
    cinematic_camera.current = true
    await hud.fade_from_black(0.25)
    var route: Array[Vector3] = [Vector3(0,0,8),Vector3(destination.x,0,destination.z+9)]
    await motorcade.play_route(route)
    await hud.fade_to_black(0.3)
    _spawn_pps_checkpoint(destination)
    player.global_position = destination+Vector3(0,0.1,7)
    player.visible = true
    is_in_limo = false
    player.camera.current = true
    player.set_control_enabled(true)
    current_location = destination_id
    _save_game()
    hud.set_objective("Прибытие: "+destination_id+". Метка выполнена.")
    await hud.fade_from_black(0.45)
    cutscene_running = false
func _spawn_pps_checkpoint(destination: Vector3) -> void:
    if is_instance_valid(pps_checkpoint):
        pps_checkpoint.queue_free()
    pps_checkpoint = Node3D.new()
    pps_checkpoint.name = "PPS_Arrival_Checkpoint"
    add_child(pps_checkpoint)
    for i in range(2):
        var car := Node3D.new()
        car.position = destination+Vector3(-5.0+float(i)*10.0,0,1.5)
        pps_checkpoint.add_child(car)
        car.add_child(_visual_box(Vector3(2,1,4),Vector3(0,0.8,0),Color(0.05,0.12,0.2)))
    for i in range(3):
        var officer := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.35
        capsule.height = 1.7
        officer.mesh = capsule
        officer.position = destination+Vector3(-2.0+float(i)*2.0,0.9,-2.5)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.08,0.16,0.3)
        officer.material_override = mat
        pps_checkpoint.add_child(officer)
func _visual_box(size: Vector3,pos: Vector3,color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    instance.material_override = material
    return instance
func _box(label: String,pos: Vector3,size: Vector3,color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    body.add_child(_visual_box(size,Vector3.ZERO,color))
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return body
func _on_vehicle_interact() -> void:
    if is_in_personal_car:
        return
    if is_in_limo:
        is_in_limo = false
        interior_system.call("exit_limo",player)
        hud.show_vehicle_interact(false,false)
        hud.set_objective("Вы вышли из лимузина.")
    elif player.global_position.distance_to(motorcade.limo.global_position) <= 4.5:
        is_in_limo = true
        interior_system.call("enter_limo",player)
        hud.show_vehicle_interact(true,true)
        hud.set_objective("Вы в салоне лимузина. Миникарта доступна для выбора маршрута.")

func _save_game() -> void:
    var config := ConfigFile.new()
    var saved_position: Vector3 = motorcade.limo.global_position if is_in_limo else player.global_position
    if is_instance_valid(interior_system) and str(interior_system.get("active_room")) != "":
        saved_position = interior_system.get("saved_position")
    config.set_value("player","position",saved_position)
    var vehicle_state: Dictionary = {}
    if is_instance_valid(motorcade) and is_instance_valid(motorcade.limo):
        vehicle_state["limo_position"] = motorcade.limo.global_position
        vehicle_state["limo_rotation"] = motorcade.limo.global_rotation
    if is_instance_valid(personal_car):
        vehicle_state["personal_position"] = personal_car.global_position
        vehicle_state["personal_rotation"] = personal_car.global_rotation
    config.set_value("vehicles","state",vehicle_state)
    if is_instance_valid(player):
        config.set_value("player","state",player.get_persistent_state())
    config.set_value("game","rating",hud.current_rating)
    config.set_value("game","location",current_location)
    if is_instance_valid(terminal_instance):
        saved_terminal_data = terminal_instance.get_persistent_state()
    if not saved_terminal_data.is_empty():
        config.set_value("terminal","state",saved_terminal_data)
    config.save(save_path)

func _load_game() -> void:
    var config := ConfigFile.new()
    if config.load(save_path) != OK:
        return
    player.global_position = config.get_value("player","position",player.global_position)
    var stored_vehicles: Variant = config.get_value("vehicles","state",{})
    if stored_vehicles is Dictionary:
        if is_instance_valid(motorcade) and is_instance_valid(motorcade.limo):
            var limo_position: Variant = stored_vehicles.get("limo_position",motorcade.limo.global_position)
            var limo_rotation: Variant = stored_vehicles.get("limo_rotation",motorcade.limo.global_rotation)
            if limo_position is Vector3:
                motorcade.limo.global_position = limo_position
            if limo_rotation is Vector3:
                motorcade.limo.global_rotation = limo_rotation
        if is_instance_valid(personal_car):
            var personal_position: Variant = stored_vehicles.get("personal_position",personal_car.global_position)
            var personal_rotation: Variant = stored_vehicles.get("personal_rotation",personal_car.global_rotation)
            if personal_position is Vector3:
                personal_car.global_position = personal_position
            if personal_rotation is Vector3:
                personal_car.global_rotation = personal_rotation
    var stored_player: Variant = config.get_value("player","state",{})
    if stored_player is Dictionary:
        player.apply_persistent_state(stored_player)
    hud.current_rating = clampi(int(config.get_value("game","rating",hud.current_rating)),0,100)
    current_location = str(config.get_value("game","location",current_location))
    var stored_terminal: Variant = config.get_value("terminal","state",{})
    if stored_terminal is Dictionary:
        saved_terminal_data = stored_terminal
        if saved_terminal_data.has("rating"):
            hud.current_rating = clampi(int(saved_terminal_data.rating),0,100)
    hud.update_health(player.health,player.max_health)
    hud.set_objective("Сохранение загружено. Подойдите к лимузину для посадки.")

func _notification(what: int) -> void:
    if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED) and is_instance_valid(player) and is_instance_valid(hud):
        _save_game()

func _on_desk_pressed() -> void:
    if terminal_open or is_in_limo or is_in_personal_car:
        return
    terminal_open = true
    player.set_control_enabled(false)
    player.camera.current = false
    terminal_camera.current = true
    if is_instance_valid(terminal_instance):
        terminal_instance.visible = true
        hud.show_desk_interact(false)
        return
    terminal_instance = CanvasLayer.new()
    terminal_instance.set_script(TERMINAL_SCRIPT)
    terminal_instance.rating = hud.current_rating
    if not saved_terminal_data.is_empty():
        terminal_instance.apply_persistent_state(saved_terminal_data)
        hud.current_rating = terminal_instance.rating
    add_child(terminal_instance)
    terminal_instance.decree_signed.connect(_on_terminal_decree_signed)
    terminal_instance.terminal_closed.connect(_on_terminal_closed)
    hud.show_desk_interact(false)

func _on_terminal_decree_signed(decree: Dictionary) -> void:
    if is_instance_valid(phone):
        phone.add_news("Подписан указ: "+str(decree.get("name","Указ")))
        phone.add_message("Президент подписал новый документ: "+str(decree.get("name","Указ")))
    var decree_id := str(decree.get("id",""))
    if decree_id == "emergency":
        _activate_emergency_checkpoints()
    elif decree_id == "cancel_emergency":
        _remove_emergency_checkpoints()
    hud.current_rating = int(terminal_instance.rating)
    hud.update_health(player.health,player.max_health)
    hud.set_objective("Подписан документ: "+str(decree.get("name","Указ")))
    for actor in get_tree().get_nodes_in_group("dialogue_npcs"):
        if actor.has_method("react_to_decree"):
            actor.react_to_decree(str(decree.get("name","новый указ")))
    _save_game()

func _on_terminal_closed() -> void:
    terminal_open = false
    terminal_camera.current = false
    player.camera.current = true
    player.set_control_enabled(true)
    _save_game()

func _on_present_identity() -> void:
    if is_instance_valid(nearest_npc):
        hud.set_objective(str(nearest_npc.call("present_identity")))
    else:
        hud.set_objective("Удостоверение Президента Республики Велория действительно.")

func _activate_emergency_checkpoints() -> void:
    if is_instance_valid(city_system):
        city_system.on_emergency()
    if is_instance_valid(phone):
        phone.add_news("В Новограде введено чрезвычайное положение.")
        phone.add_call("МВД: режим ЧП активирован, посты развёрнуты.")
    _remove_emergency_checkpoints()
    var locations := [Vector3(0,0,2),Vector3(-15,0,-8),Vector3(16,0,-18),Vector3(0,0,-31)]
    for index in range(locations.size()):
        var checkpoint := Node3D.new()
        checkpoint.name = "EmergencyCheckpoint_%02d" % index
        checkpoint.position = locations[index]
        add_child(checkpoint)
        emergency_checkpoints.append(checkpoint)
        for side in [-1.0,1.0]:
            var patrol_car := Node3D.new()
            patrol_car.position = Vector3(side*3.0,0,0)
            checkpoint.add_child(patrol_car)
            patrol_car.add_child(_visual_box(Vector3(1.8,0.9,3.8),Vector3(0,0.65,0),Color(0.04,0.12,0.24)))
            patrol_car.add_child(_visual_box(Vector3(1.4,0.18,0.35),Vector3(0,1.13,0),Color(0.12,0.35,0.8)))
        var barrier := MODEL_LOADER.instantiate_model("city",["road_barrier"])
        if barrier != null:
            barrier.position = Vector3(0,0,1.4)
            checkpoint.add_child(barrier)
        for officer_index in range(2):
            var officer := Node3D.new()
            officer.set_script(NPC_SCRIPT)
            officer.set("npc_name","Постовой %02d-%02d" % [index+1,officer_index+1])
            officer.set("role","ППС")
            officer.set("show_body",true)
            officer.position = Vector3(-0.9+float(officer_index)*1.8,0,-2.4)
            checkpoint.add_child(officer)
        var sign := Label3D.new()
        sign.text = "БЛОКПОСТ МВД • РЕЖИМ ЧП"
        sign.position = Vector3(0,2.8,0)
        sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        checkpoint.add_child(sign)
    hud.set_objective("Чрезвычайное положение введено: развёрнуты четыре блокпоста МВД на ключевых дорогах Новограда.")

func _remove_emergency_checkpoints() -> void:
    for checkpoint in emergency_checkpoints:
        if is_instance_valid(checkpoint):
            checkpoint.queue_free()
    emergency_checkpoints.clear()
    hud.set_objective("Чрезвычайное положение отменено. Блокпосты МВД свёрнуты.")

func _on_interact(building_title: String) -> void:
    if is_instance_valid(interior_system) and bool(interior_system.call("enter_building",building_title,player)):
        if is_instance_valid(audio_system):
            audio_system.call("play_sfx","door")
        _animate_building_door()
        hud.set_objective("Вы вошли: "+building_title+". Осмотрите помещение и нажмите «ВЫЙТИ ИЗ ЗДАНИЯ».")
        return
    if active_operation == "arrest" and is_instance_valid(nearest_mission_enemy) and player.global_position.distance_to(nearest_mission_enemy.global_position) <= 4.5:
        if nearest_mission_enemy.has_method("arrest") and nearest_mission_enemy.call("arrest"):
            _finish_operation(true)
        return
    if is_instance_valid(nearest_npc):
        hud.set_objective(str(nearest_npc.call("interact")))
        return
    hud.open_inspection(building_title)
func _start_operation(operation_id: String) -> void:
    if operation_started or cutscene_running:
        return
    if is_instance_valid(phone):
        phone.add_news("Начата специальная операция: "+operation_id)
        phone.add_call("Оперативный штаб: получено распоряжение по операции "+operation_id)
    active_operation = operation_id
    operation_started = true
    operation_time_left = 180.0
    mission_hostages.clear()
    var destination := Vector3(22,0,-31) if operation_id == "clearance" else Vector3(-22,0,-29) if operation_id == "hostages" else Vector3(8,0,-34)
    is_in_limo = true
    _run_motorcade_cutscene("special_"+operation_id,destination)
    await get_tree().create_timer(0.1).timeout
    while cutscene_running:
        await get_tree().process_frame
    _deploy_operation()

func _deploy_operation() -> void:
    var positions: Array[Vector3] = []
    if active_operation == "clearance":
        positions = [Vector3(-3,0.1,-2),Vector3(3,0.1,-5),Vector3(0,0.1,-10)]
    elif active_operation == "hostages":
        positions = [Vector3(-4,0.1,-4),Vector3(4,0.1,-5)]
        var hostage := Node3D.new()
        hostage.set_script(NPC_SCRIPT)
        hostage.set("npc_name","Заложник")
        hostage.set("role","Прохожий")
        hostage.set("show_body",false)
        hostage.position = Vector3(0,0.1,-7)
        hostage.add_to_group("mission_hostages")
        add_child(hostage)
        hostage.add_child(_visual_box(Vector3(0.55,1.5,0.4),Vector3(0,0.8,0),Color(0.45,0.35,0.22)))
        mission_hostages.append(hostage)
    else:
        positions = [Vector3(0,0.1,-5)]
    for i in range(positions.size()):
        var foe := CharacterBody3D.new()
        foe.set_script(ENEMY_SCRIPT)
        foe.set("enemy_type",i % 3 if active_operation != "arrest" else 0)
        foe.position = player.global_position + positions[i]
        foe.add_to_group("mission_enemies")
        add_child(foe)
        if active_operation == "arrest":
            operation_target = foe
    hud.set_objective("Спецоперация: "+_operation_name()+" — "+("подойдите к цели и нажмите «ВЗАИМОДЕЙСТВИЕ»." if active_operation == "arrest" else "нейтрализуйте всех противников."))

func _operation_name() -> String:
    match active_operation:
        "clearance": return "Зачистка точки"
        "hostages": return "Освобождение заложников"
        "arrest": return "Задержание"
    return "Спецоперация"

func _update_operation_state() -> void:
    if not operation_started or cutscene_running:
        return
    operation_time_left -= get_process_delta_time()
    if operation_time_left <= 0.0:
        _finish_operation(false)
        return
    if active_operation == "arrest":
        nearest_mission_enemy = null
        if is_instance_valid(operation_target) and player.global_position.distance_to(operation_target.global_position) <= 4.5:
            nearest_mission_enemy = operation_target
            hud.show_interact("ЦЕЛЬ: ЗАДЕРЖАТЬ")
    elif get_tree().get_nodes_in_group("mission_enemies").is_empty():
        _finish_operation(true)

func _finish_operation(success: bool) -> void:
    if not operation_started:
        return
    operation_started = false
    if is_instance_valid(phone):
        phone.add_news("Спецоперация: "+("успех" if success else "провал")+". Рейтинг изменён.")
        phone.add_message("Оперативный штаб передал итоговый отчёт.")
    if not success:
        for foe in get_tree().get_nodes_in_group("mission_enemies"):
            if is_instance_valid(foe):
                foe.queue_free()
    nearest_mission_enemy = null
    var reward := 0
    if active_operation == "clearance":
        reward = 14 if success else -10
    elif active_operation == "hostages":
        reward = 20 if success else -15
    elif active_operation == "arrest":
        reward = 16 if success else -10
    else:
        reward = 10 if success else -8
    hud.current_rating = clampi(hud.current_rating+reward,0,100)
    if is_instance_valid(phone):
        phone.add_news("Рейтинг Президента: "+str(hud.current_rating)+"/100 ("+("%+d" % reward)+").")
        phone.add_message("Итог операции: "+("успех" if success else "провал")+". Текущий рейтинг — "+str(hud.current_rating)+".")
    hud.update_health(player.health,player.max_health)
    hud.show_operation_report(success,_operation_name(),reward)
    _save_game()

func _restart_from_save() -> void:
    get_tree().reload_current_scene()

func _return_from_operation() -> void:
    if is_instance_valid(phone):
        phone.add_call("Телохранитель: кортеж готов к возвращению в правительство.")
    if active_operation.is_empty():
        return
    active_operation = ""
    operation_target = null
    nearest_mission_enemy = null
    for hostage in mission_hostages:
        if is_instance_valid(hostage):
            hostage.queue_free()
    mission_hostages.clear()
    is_in_limo = true
    _run_motorcade_cutscene("government",Vector3(0,0,24))

func _on_decree_selected(decree_name: String,effect: int) -> void:
    hud.apply_decree(decree_name,effect)
    _save_game()

func _animate_building_door() -> void:
    active_building_door = null
    var best := 100000.0
    var origin: Vector3 = interior_system.get("saved_position") if is_instance_valid(interior_system) else player.global_position
    for door in get_tree().get_nodes_in_group("building_doors"):
        var distance := origin.distance_to(door.global_position)
        if distance < best:
            best = distance
            active_building_door = door
    if is_instance_valid(active_building_door):
        building_door_original_x = active_building_door.position.x
        var tween := create_tween()
        tween.tween_property(active_building_door,"position:x",building_door_original_x+1.5,0.28)
func _close_building_door() -> void:
    if is_instance_valid(active_building_door):
        var tween := create_tween()
        tween.tween_property(active_building_door,"position:x",building_door_original_x,0.25)
        active_building_door = null
