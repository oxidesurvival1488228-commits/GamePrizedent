extends CharacterBody3D
const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")

@export var follow_index := 0
@export var follow_speed := 4.2
@export var attack_range := 22.0
@export var attack_damage := 12.0
@export var fire_interval := 1.0
var player_ref: Node3D
var fire_clock := 0.0
var health := 80.0

func _ready() -> void:
    add_to_group("presidential_bodyguards")
    var model := MODEL_LOADER.instantiate_model("characters",["bodyguard","soldier","character"])
    if model != null:
        model.name = "ImportedBodyguardModel"
        model.scale = Vector3.ONE * 0.95
        add_child(model)
        MODEL_LOADER.play_first_animation(model)
    else:
        var body := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.32
        capsule.height = 1.7
        body.mesh = capsule
        body.position.y = 0.85
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.07,0.1,0.16)
        body.material_override = material
        add_child(body)
    var hit_shape := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.7
    hit_shape.shape = capsule_shape
    hit_shape.position.y = 0.85
    add_child(hit_shape)
    player_ref = get_tree().get_first_node_in_group("player") as Node3D

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player_ref):
        return
    fire_clock = maxf(0.0,fire_clock-delta)
    var enemies := get_tree().get_nodes_in_group("enemies")
    var target: Node3D
    var nearest := attack_range
    for enemy in enemies:
        if enemy is Node3D:
            var d := global_position.distance_to(enemy.global_position)
            if d < nearest:
                nearest = d
                target = enemy
    if is_instance_valid(target):
        var look := target.global_position-global_position
        look.y = 0.0
        if look.length() > 0.1:
            look_at(global_position+look,Vector3.UP)
        if fire_clock <= 0.0 and target.has_method("take_damage"):
            fire_clock = fire_interval
            target.call("take_damage",attack_damage)
        return
    var side := -1.0 if follow_index % 2 == 0 else 1.0
    var back := 2.0+float(follow_index/2)*1.5
    var desired := player_ref.global_position+player_ref.global_transform.basis.x*side*1.8-player_ref.global_transform.basis.z*back
    var offset := desired-global_position
    offset.y = 0.0
    if offset.length() > 0.7:
        global_position += offset.normalized()*follow_speed*delta
        look_at(global_position+offset,Vector3.UP)

func take_damage(amount: float) -> void:
    health -= amount
    if health <= 0.0:
        queue_free()
