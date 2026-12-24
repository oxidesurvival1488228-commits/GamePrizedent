extends CharacterBody3D
signal gunshot(origin: Vector3)

const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")

@export var walk_speed := 5.0
@export var run_speed := 8.0
@export var mouse_sensitivity := 0.0025
@export var max_health := 100.0
@export var weapon_damage := 35.0
@export var weapon_range := 45.0
@export var fire_interval := 0.22
@export var magazine_size := 30
@export var reserve_ammo := 90
@export var reload_seconds := 2.0
var ammo_in_magazine := 30
var is_reloading := false
var reload_clock := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var hud
var joystick_vector := Vector2.ZERO
var health := 100.0
var fire_clock := 0.0
var step_clock := 0.0
var step_player: AudioStreamPlayer
var shot_player: AudioStreamPlayer
var controls_enabled := true
var weapon_view: Node3D
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

func _ready() -> void:
    add_to_group("player")
    health = max_health
    ammo_in_magazine = magazine_size
    _ensure_input_actions()
    _build_weapon_view()
    step_player = null
    shot_player = null
    if not OS.has_feature("android"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ensure_input_actions() -> void:
    var keys := {"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"run":KEY_SHIFT}
    for action in keys:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        var event := InputEventKey.new()
        event.physical_keycode = keys[action]
        InputMap.action_add_event(action, event)
    if not InputMap.has_action("fire"):
        InputMap.add_action("fire")

func set_hud(value) -> void:
    hud = value
    hud.joystick_changed.connect(_on_joystick_changed)
    hud.look_dragged.connect(_on_look_dragged)
    hud.update_health(health, max_health)
    hud.update_ammo(ammo_in_magazine,reserve_ammo,magazine_size,"Пистолет")
    hud.reload_pressed.connect(reload_weapon)

func set_control_enabled(enabled: bool) -> void:
    controls_enabled = enabled
    joystick_vector = Vector2.ZERO
    velocity = Vector3.ZERO

func set_player_visible(enabled: bool) -> void:
    for child in get_children():
        if child is Node3D:
            child.visible = enabled
    camera.current = enabled

func _unhandled_input(event: InputEvent) -> void:
    if not controls_enabled:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_view(event.relative)
    if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
    fire_clock = maxf(0.0, fire_clock - delta)
    if is_reloading:
        reload_clock -= delta
        if reload_clock <= 0.0:
            var loaded := mini(magazine_size-ammo_in_magazine,reserve_ammo)
            ammo_in_magazine += loaded
            reserve_ammo -= loaded
            is_reloading = false
            if hud != null:
                hud.set_objective("Перезарядка завершена.")
                hud.update_ammo(ammo_in_magazine,reserve_ammo,magazine_size,"Пистолет")
    if controls_enabled and Input.is_action_pressed("fire") and fire_clock <= 0.0 and health > 0.0 and not is_reloading:
        fire_clock = fire_interval
        if ammo_in_magazine > 0:
            ammo_in_magazine -= 1
            _play_audio("gunshot")
            gunshot.emit(camera.global_position)
            _fire_weapon()
            if hud != null:
                hud.update_ammo(ammo_in_magazine,reserve_ammo,magazine_size,"Пистолет")
        elif hud != null:
            hud.set_objective("Магазин пуст. Нажмите «ПЕРЕЗАРЯДКА».")

func _physics_process(delta: float) -> void:
    if not controls_enabled or health <= 0.0:
        velocity = Vector3.ZERO
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var input_vector := joystick_vector if joystick_vector.length() > 0.12 else keyboard
    var direction := (head.global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    var speed := run_speed if Input.is_action_pressed("run") else walk_speed
    if hud != null and hud.is_running:
        speed = run_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    move_and_slide()
    if input_vector.length() > 0.12 and is_on_floor():
        if is_instance_valid(weapon_view):
            weapon_view.position.y = -0.25 + sin(Time.get_ticks_msec()*0.012)*0.012
        step_clock -= delta
        if step_clock <= 0.0:
            _play_audio("step_run" if speed >= run_speed else "step_walk")
            step_clock = 0.42 if speed >= run_speed else 0.58
    else:
        step_clock = 0.0

func reload_weapon() -> void:
    if is_reloading or ammo_in_magazine >= magazine_size or reserve_ammo <= 0 or health <= 0.0:
        return
    is_reloading = true
    reload_clock = reload_seconds
    _play_audio("reload")
    if hud != null:
        hud.set_objective("Перезарядка…")

func add_ammo(amount: int) -> void:
    reserve_ammo += maxi(0,amount)
    if hud != null:
        hud.update_ammo(ammo_in_magazine,reserve_ammo,magazine_size,"Пистолет")

func _fire_weapon() -> void:
    var origin := camera.global_position
    var end := origin + (-camera.global_transform.basis.z * weapon_range)
    var query := PhysicsRayQueryParameters3D.create(origin, end)
    query.exclude = [get_rid()]
    query.collide_with_areas = true
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    if result.is_empty():
        return
    var hit: Object = result.get("collider")
    if hit != null and hit.has_method("take_damage"):
        hit.call("take_damage",weapon_damage)
    elif hit is Area3D:
        var npc_parent := (hit as Area3D).get_parent()
        if npc_parent != null and npc_parent.has_method("take_damage"):
            npc_parent.call("take_damage",weapon_damage)

func take_damage(amount: float) -> void:
    if health <= 0.0:
        return
    health = maxf(0.0, health - amount)
    if hud != null:
        hud.update_health(health, max_health)
    if health <= 0.0 and hud != null:
        controls_enabled = false
        hud.show_death_screen()

func _on_joystick_changed(value: Vector2) -> void:
    joystick_vector = value

func _on_look_dragged(delta: Vector2) -> void:
    if controls_enabled:
        _rotate_view(delta)

func _rotate_view(delta: Vector2) -> void:
    rotate_y(-delta.x * mouse_sensitivity)
    head.rotate_x(-delta.y * mouse_sensitivity)
    head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func _play_audio(key: String) -> void:
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("play_sfx"):
        audio.call("play_sfx",key)

func _build_weapon_view() -> void:
    weapon_view = Node3D.new()
    weapon_view.name = "ServicePistolView"
    weapon_view.position = Vector3(0.28,-0.25,-0.48)
    weapon_view.rotation_degrees = Vector3(-4,4,0)
    camera.add_child(weapon_view)

    var imported := MODEL_LOADER.instantiate_model("weapons", ["service_pistol"])
    if imported != null:
        imported.scale = Vector3.ONE * 0.72
        weapon_view.add_child(imported)
        return

    var receiver := MeshInstance3D.new()
    var body := BoxMesh.new()
    body.size = Vector3(0.12,0.12,0.34)
    receiver.mesh = body
    receiver.position = Vector3(0,-0.015,-0.12)
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color(0.075,0.085,0.095)
    metal.metallic = 0.72
    metal.roughness = 0.32
    receiver.material_override = metal
    weapon_view.add_child(receiver)
    var barrel := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.025
    cylinder.bottom_radius = 0.025
    cylinder.height = 0.2
    barrel.mesh = cylinder
    barrel.rotation_degrees.x = 90
    barrel.position = Vector3(0,0.015,-0.32)
    barrel.material_override = metal
    weapon_view.add_child(barrel)
    var grip := MeshInstance3D.new()
    var grip_mesh := BoxMesh.new()
    grip_mesh.size = Vector3(0.085,0.2,0.11)
    grip.mesh = grip_mesh
    grip.position = Vector3(0,-0.13,-0.02)
    var grip_mat := StandardMaterial3D.new()
    grip_mat.albedo_color = Color(0.12,0.085,0.055)
    grip.material_override = grip_mat
    weapon_view.add_child(grip)


func get_persistent_state() -> Dictionary:
    return {
        "health": health,
        "ammo_in_magazine": ammo_in_magazine,
        "reserve_ammo": reserve_ammo,
        "body_rotation": rotation,
        "head_rotation": head.rotation
    }

func apply_persistent_state(data: Dictionary) -> void:
    health = clampf(float(data.get("health", health)), 0.0, max_health)
    ammo_in_magazine = clampi(int(data.get("ammo_in_magazine", ammo_in_magazine)), 0, magazine_size)
    reserve_ammo = clampi(int(data.get("reserve_ammo", reserve_ammo)), 0, 999)
    var saved_body_rotation: Variant = data.get("body_rotation", rotation)
    if saved_body_rotation is Vector3:
        rotation = saved_body_rotation
    var saved_head_rotation: Variant = data.get("head_rotation", head.rotation)
    if saved_head_rotation is Vector3:
        head.rotation.x = clampf(saved_head_rotation.x, deg_to_rad(-80), deg_to_rad(80))
        head.rotation.y = saved_head_rotation.y
        head.rotation.z = saved_head_rotation.z
    is_reloading = false
    reload_clock = 0.0
    update_persistent_hud()

func update_persistent_hud() -> void:
    if hud != null:
        hud.update_health(health, max_health)
        hud.update_ammo(ammo_in_magazine, reserve_ammo, magazine_size, "Пистолет")
