extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HUD_SCENE := preload("res://scenes/mobile_hud.tscn")
const BUILDING_SCENE := preload("res://scenes/building.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const MOTORCADE_SCRIPT := preload("res://scripts/motorcade_manager.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var motorcade: Node3D

func _ready() -> void:
    _make_world()
    player = PLAYER_SCENE.instantiate()
    player.position = Vector3(0, 0.1, 8)
    add_child(player)
    hud = HUD_SCENE.instantiate()
    add_child(hud)
    hud.interact_pressed.connect(_on_interact)
    hud.decree_selected.connect(_on_decree_selected)
    player.set_hud(hud)
    _make_building(Vector3(0, 0, -13), Vector3(12, 8, 8), "Министерство внутренних дел")
    _make_building(Vector3(-17, 0, -5), Vector3(8, 6, 8), "Городская администрация")
    _make_building(Vector3(18, 0, -15), Vector3(9, 7, 10), "Центральная больница")
    _make_street_props()
    _spawn_enemies()
    _spawn_motorcade()
    hud.set_objective("Доберитесь до здания МВД и проведите первую проверку")

func _make_world() -> void:
    add_child(_box("Площадь и дороги", Vector3(0, -0.3, -8), Vector3(100, 0.5, 100), Color(0.18, 0.2, 0.22)))
    add_child(_box("Главная улица", Vector3(0, -0.02, 8), Vector3(12, 0.08, 65), Color(0.09, 0.1, 0.11)))
    add_child(_box("Площадь", Vector3(0, 0.01, -18), Vector3(42, 0.1, 25), Color(0.32, 0.33, 0.34)))
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.light_energy = 1.25
    add_child(sun)
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.6, 0.68)
    env.ambient_light_energy = 0.65
    world_env.environment = env
    add_child(world_env)

func _make_building(pos: Vector3, size: Vector3, title: String) -> void:
    add_child(_box(title, pos + Vector3(0, size.y / 2.0, 0), size, Color(0.38, 0.42, 0.46)))
    add_child(_box("Вход", pos + Vector3(0, 1.1, size.z / 2.0 + 0.08), Vector3(1.7, 2.2, 0.18), Color(0.12, 0.16, 0.2)))
    var sign := Label3D.new()
    sign.text = title
    sign.font_size = 30
    sign.position = pos + Vector3(0, size.y + 0.4, size.z / 2.0 + 0.2)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(sign)
    var trigger = BUILDING_SCENE.instantiate()
    trigger.position = pos + Vector3(0, 1.5, size.z / 2.0 + 2.0)
    trigger.building_title = title
    add_child(trigger)

func _make_street_props() -> void:
    for i in range(8):
        var x := -25.0 if i % 2 == 0 else 25.0
        var z := -35.0 + float(i) * 9.0
        add_child(_box("Фонарь", Vector3(x, 2.2, z), Vector3(0.18, 4.4, 0.18), Color(0.12, 0.13, 0.14)))
        add_child(_box("Светильник", Vector3(x, 4.4, z), Vector3(0.8, 0.2, 0.8), Color(0.85, 0.78, 0.55)))

func _spawn_enemies() -> void:
    for enemy_position in [Vector3(-8, 0.1, -3), Vector3(9, 0.1, -7), Vector3(5, 0.1, -25)]:
        var enemy := CharacterBody3D.new()
        enemy.set_script(ENEMY_SCRIPT)
        enemy.position = enemy_position
        add_child(enemy)

func _spawn_motorcade() -> void:
    motorcade = Node3D.new()
    motorcade.name = "PresidentialMotorcade"
    motorcade.set_script(MOTORCADE_SCRIPT)
    add_child(motorcade)
    motorcade.setup(player)
    hud.set_objective("Президентский кортеж из 8 машин сопровождает вас. Направляйтесь к МВД.")

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    mesh_instance.material_override = material
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return body

func _on_interact(building_title: String) -> void:
    hud.open_inspection(building_title)

func _on_decree_selected(decree_name: String, effect: int) -> void:
    hud.apply_decree(decree_name, effect)
