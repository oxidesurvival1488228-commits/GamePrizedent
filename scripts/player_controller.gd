extends CharacterBody3D

@export var walk_speed := 5.0
@export var run_speed := 8.0
@export var mouse_sensitivity := 0.0025

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var hud: CanvasLayer
var joystick_vector := Vector2.ZERO

@onready var head: Node3D = $Head

func _ready() -> void:
    add_to_group("player")
    _ensure_input_actions()
    if not OS.has_feature("android"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ensure_input_actions() -> void:
    var keys := {
        "move_forward": KEY_W,
        "move_back": KEY_S,
        "move_left": KEY_A,
        "move_right": KEY_D,
        "run": KEY_SHIFT
    }
    for action in keys:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        var event := InputEventKey.new()
        event.physical_keycode = keys[action]
        InputMap.action_add_event(action, event)

func set_hud(value: CanvasLayer) -> void:
    hud = value
    hud.joystick_changed.connect(_on_joystick_changed)
    hud.look_dragged.connect(_on_look_dragged)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_view(event.relative)
    if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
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

func _on_joystick_changed(value: Vector2) -> void:
    joystick_vector = value

func _on_look_dragged(delta: Vector2) -> void:
    _rotate_view(delta)

func _rotate_view(delta: Vector2) -> void:
    rotate_y(-delta.x * mouse_sensitivity)
    head.rotate_x(-delta.y * mouse_sensitivity)
    head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80), deg_to_rad(80))
