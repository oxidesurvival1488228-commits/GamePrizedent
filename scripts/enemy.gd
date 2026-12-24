extends CharacterBody3D

const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")
enum State { PATROL, CHASE, ATTACK, COVER, DEAD }
enum EnemyType { SHOOTER, RUNNER, HEAVY }
@export_enum("Стрелок:0","Бегун:1","Тяжёлый:2") var enemy_type: int = EnemyType.SHOOTER

@export var max_health := 60.0
@export var move_speed := 2.4
@export var chase_speed := 4.0
@export var detection_range := 18.0
@export var attack_range := 2.0
@export var attack_damage := 8.0
@export var attack_interval := 1.2

var health := 60.0
var state := State.PATROL
var target: Node3D
var patrol_origin := Vector3.ZERO
var patrol_goal := Vector3.ZERO
var patrol_clock := 0.0
var attack_clock := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var npc_profile: Node3D
var cover_target: Node3D
var cover_clock := 0.0
var is_captured := false

func _ready() -> void:
    add_to_group("enemies")
    match enemy_type:
        EnemyType.SHOOTER:
            max_health = 55.0
            move_speed = 2.2
            chase_speed = 3.0
            attack_range = 8.5
            attack_damage = 7.0
            attack_interval = 1.4
        EnemyType.RUNNER:
            max_health = 42.0
            move_speed = 4.0
            chase_speed = 6.0
            attack_range = 1.8
            attack_damage = 13.0
            attack_interval = 0.85
        EnemyType.HEAVY:
            max_health = 150.0
            move_speed = 1.2
            chase_speed = 2.0
            attack_range = 2.2
            attack_damage = 18.0
            attack_interval = 1.6
    health = max_health
    patrol_origin = global_position
    _choose_patrol_goal()
    _build_body()

func _build_body() -> void:
    var model := MODEL_LOADER.instantiate_model("characters",["bandit","character","soldier"])
    if model != null:
        model.name = "ImportedBanditModel"
        model.scale = Vector3.ONE * 1.0
        add_child(model)
        MODEL_LOADER.play_first_animation(model)
    else:
        var mesh_instance := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.42
        capsule.height = 1.8
        mesh_instance.mesh = capsule
        mesh_instance.position.y = 0.9
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.28,0.12,0.1)
        mesh_instance.material_override = material
        add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)

func _physics_process(delta: float) -> void:
    if state == State.DEAD:
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    if not is_instance_valid(target):
        var players := get_tree().get_nodes_in_group("player")
        if not players.is_empty():
            target = players[0]
    var distance := INF
    if is_instance_valid(target):
        distance = global_position.distance_to(target.global_position)
    if distance <= attack_range:
        state = State.ATTACK
    elif distance <= detection_range and enemy_type == EnemyType.SHOOTER:
        if not is_instance_valid(cover_target):
            cover_target = _find_cover()
        state = State.COVER if is_instance_valid(cover_target) else State.CHASE
    elif distance <= detection_range:
        state = State.CHASE
    else:
        state = State.PATROL
    match state:
        State.PATROL:
            _patrol(delta)
        State.CHASE:
            _move_towards(target.global_position, chase_speed)
        State.ATTACK:
            _attack(delta)
        State.COVER:
            _use_cover(delta)
    move_and_slide()

func _patrol(delta: float) -> void:
    patrol_clock += delta
    if global_position.distance_to(patrol_goal) < 1.0 or patrol_clock > 5.0:
        patrol_clock = 0.0
        _choose_patrol_goal()
    _move_towards(patrol_goal, move_speed)

func _choose_patrol_goal() -> void:
    var angle := randf() * TAU
    patrol_goal = patrol_origin + Vector3(cos(angle), 0, sin(angle)) * randf_range(3.0, 7.0)

func _move_towards(point: Vector3, speed: float) -> void:
    var offset := point - global_position
    offset.y = 0.0
    if offset.length() > 0.1:
        var direction := offset.normalized()
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
        look_at(global_position + direction, Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, speed)
        velocity.z = move_toward(velocity.z, 0.0, speed)

func _find_cover() -> Node3D:
    var best: Node3D
    var best_distance := 12.0
    for node in get_tree().get_nodes_in_group("ai_cover"):
        if node is Node3D:
            var d := global_position.distance_to(node.global_position)
            if d < best_distance:
                best_distance = d
                best = node
    return best

func _use_cover(delta: float) -> void:
    if not is_instance_valid(cover_target) or not is_instance_valid(target):
        state = State.CHASE
        return
    cover_clock -= delta
    var behind := cover_target.global_position + (cover_target.global_position-target.global_position).normalized()*2.0
    if global_position.distance_to(behind) > 1.0:
        _move_towards(behind,chase_speed)
    else:
        velocity.x = move_toward(velocity.x,0.0,chase_speed)
        velocity.z = move_toward(velocity.z,0.0,chase_speed)
        if cover_clock <= 0.0:
            cover_clock = attack_interval
            if global_position.distance_to(target.global_position) <= detection_range and target.has_method("take_damage"):
                target.take_damage(attack_damage)

func arrest() -> bool:
    if state == State.DEAD or is_captured:
        return false
    is_captured = true
    state = State.DEAD
    remove_from_group("enemies")
    remove_from_group("mission_enemies")
    queue_free()
    return true

func _attack(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, chase_speed)
    velocity.z = move_toward(velocity.z, 0.0, chase_speed)
    attack_clock -= delta
    if attack_clock <= 0.0 and is_instance_valid(target):
        attack_clock = attack_interval
        if target.has_method("take_damage"):
            target.take_damage(attack_damage)
        if is_instance_valid(npc_profile):
            npc_profile.call("combat_line")


func take_damage(amount: float) -> void:
    if state == State.DEAD:
        return
    health -= amount
    if is_instance_valid(npc_profile) and npc_profile.has_method("react_to_attack"):
        npc_profile.call("react_to_attack")
    if health <= 0.0:
        state = State.DEAD
        remove_from_group("enemies")
        remove_from_group("mission_enemies")
        velocity = Vector3.ZERO
        var visual: Node3D = null
        if get_child_count() > 0:
            visual = get_child(0) as Node3D
        if visual:
            var fall := create_tween()
            fall.tween_property(visual,"rotation:z",deg_to_rad(90.0),0.25)
            fall.parallel().tween_property(visual,"position:y",0.35,0.25)
        var collision := get_child(1) as CollisionShape3D
        if collision:
            collision.set_deferred("disabled", true)
