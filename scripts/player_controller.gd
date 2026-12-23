extends CharacterBody3D

@export var walk_speed := 5.0
@export var run_speed := 8.0
@export var mouse_sensitivity := 0.0025
@export var max_health := 100.0
@export var weapon_damage := 35.0
@export var weapon_range := 45.0
@export var fire_interval := 0.22
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var hud
var joystick_vector := Vector2.ZERO
var health := 100.0
var fire_clock := 0.0
var step_clock := 0.0
var step_player: AudioStreamPlayer
var shot_player: AudioStreamPlayer
var controls_enabled := true
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

func _ready() -> void:
    add_to_group("player")
    health = max_health
    _ensure_input_actions()
    step_player = AudioStreamPlayer.new()
    shot_player = AudioStreamPlayer.new()
    add_child(step_player)
    add_child(shot_player)
    step_player.stream = _make_sfx("step")
    shot_player.stream = _make_sfx("shot")
    if not OS.has_feature("android"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _make_sfx(kind: String) -> AudioStreamWAV:
    var rate := 22050
    var duration := 0.16 if kind == "step" else 0.34
    var count := int(rate*duration)
    var data := PackedByteArray()
    data.resize(count*2)
    for i in range(count):
        var t := float(i)/float(rate)
        var noise_seed := sin(float(i)*12.9898+78.233)*43758.5453
        var noise := (noise_seed-floor(noise_seed))*2.0-1.0
        var sample := 0.0
        if kind == "step":
            var envelope := exp(-t*28.0)
            sample = (sin(TAU*85.0*t)*0.55+noise*0.45)*envelope*0.25
        else:
            var crack := noise*exp(-t*55.0)*0.75
            var body := sin(TAU*58.0*t)*exp(-t*18.0)*0.55
            var tail := sin(TAU*34.0*t)*exp(-t*7.0)*0.15
            sample = (crack+body+tail)*0.35
        data.encode_s16(i*2,int(clamp(sample,-1.0,1.0)*32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = data
    return stream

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
    if controls_enabled and Input.is_action_pressed("fire") and fire_clock <= 0.0 and health > 0.0:
        fire_clock = fire_interval
        shot_player.play()
        _fire_weapon()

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
        step_clock -= delta
        if step_clock <= 0.0:
            step_player.play()
            step_clock = 0.42 if speed == run_speed else 0.58
    else:
        step_clock = 0.0

func _fire_weapon() -> void:
    var origin := camera.global_position
    var end := origin + (-camera.global_transform.basis.z * weapon_range)
    var query := PhysicsRayQueryParameters3D.create(origin, end)
    query.exclude = [get_rid()]
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    if result.is_empty():
        return
    var hit: Object = result.get("collider")
    if hit != null and hit.has_method("take_damage"):
        hit.take_damage(weapon_damage)

func take_damage(amount: float) -> void:
    if health <= 0.0:
        return
    health = maxf(0.0, health - amount)
    if hud != null:
        hud.update_health(health, max_health)
    if health <= 0.0 and hud != null:
        hud.set_objective("Вы выведены из строя. Требуется перезапуск миссии.")

func _on_joystick_changed(value: Vector2) -> void:
    joystick_vector = value

func _on_look_dragged(delta: Vector2) -> void:
    if controls_enabled:
        _rotate_view(delta)

func _rotate_view(delta: Vector2) -> void:
    rotate_y(-delta.x * mouse_sensitivity)
    head.rotate_x(-delta.y * mouse_sensitivity)
    head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))
