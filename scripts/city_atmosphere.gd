extends Node3D
var sun: DirectionalLight3D
var environment: Environment
var elapsed := 0.0
var cycle_seconds := 420.0
var weather_timer := 0.0
var rainy := false
var rain: GPUParticles3D
var player: Node3D
var pedestrians: Array[Node3D] = []
var night_lamps: Array[OmniLight3D] = []
const NPC_SCRIPT := preload("res://scripts/npc_dialogue.gd")
var district_data := [
 {"name":"Центр","bounds":"x −12…12, z 8…38","center":Vector3(0,0,22),"color":Color(0.18,0.32,0.48),"height":12.0},
 {"name":"Деловой и силовой","bounds":"x −38…38, z −18…8","center":Vector3(0,0,-8),"color":Color(0.25,0.34,0.42),"height":9.0},
 {"name":"Социальный","bounds":"x 12…38, z 8…38","center":Vector3(25,0,23),"color":Color(0.28,0.38,0.3),"height":7.0},
 {"name":"Промышленная окраина","bounds":"x −38…38, z −38…−18","center":Vector3(0,0,-28),"color":Color(0.42,0.3,0.22),"height":6.0}
]
func setup(target: Node3D) -> void:
    player = target
func _ready() -> void:
    name = "NovogradCityAtmosphere"
    _build_roads()
    _build_districts()
    _build_lamps()
    _build_weather()
    sun = get_parent().get_node_or_null("DirectionalLight3D") as DirectionalLight3D
    var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
    if world:
        environment = world.environment
    _spawn_pedestrians()
func _process(delta: float) -> void:
    elapsed = fmod(elapsed + delta, cycle_seconds)
    weather_timer += delta
    var phase := elapsed / cycle_seconds * TAU
    var daylight := clampf((sin(phase - PI * 0.5) + 0.25) / 1.15, 0.08, 1.0)
    if is_instance_valid(sun):
        sun.light_energy = lerpf(0.12,1.35,daylight)
        sun.rotation_degrees = Vector3(-lerpf(-8.0,68.0,daylight),-30,0)
        sun.light_color = Color(0.58,0.68,1.0).lerp(Color(1.0,0.88,0.72),daylight)
    if environment:
        environment.ambient_light_energy = lerpf(0.18,0.72,daylight) * (0.62 if rainy else 1.0)
        environment.ambient_light_color = Color(0.12,0.17,0.25).lerp(Color(0.58,0.62,0.68),daylight)
        environment.background_color = Color(0.025,0.04,0.09).lerp(Color(0.34,0.48,0.62),daylight)
    if weather_timer >= 95.0:
        weather_timer = 0.0
        set_weather(not rainy)
    for lamp in night_lamps:
        lamp.light_energy = 1.15 if daylight < 0.32 else 0.0
    _update_pedestrians(delta)
func _build_roads() -> void:
    for x in [-26.0,0.0,26.0]:
        _road("Продольная улица",Vector3(x,0.015,-3),Vector3(8,0.12,82))
        _marking(Vector3(x,0.09,-3),Vector3(0.12,0.015,76))
    for z in [-30.0,-5.0,20.0]:
        _road("Поперечная улица",Vector3(0,0.02,z),Vector3(82,0.12,8))
        _marking(Vector3(0,0.09,z),Vector3(76,0.015,0.12))
    for x in [-26.0,0.0,26.0]:
        _sidewalk(Vector3(x-5.1,0.055,-3),Vector3(1.8,0.08,82))
        _sidewalk(Vector3(x+5.1,0.055,-3),Vector3(1.8,0.08,82))
        for z in [-30.0,-5.0,20.0]:
            var crossing := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(8.2,0.025,8.2)
            crossing.mesh = mesh
            crossing.position = Vector3(x,0.095,z)
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.24,0.25,0.26)
            crossing.material_override = mat
            add_child(crossing)
            for stripe in range(5):
                _marking(Vector3(x-3.0+stripe*1.5,0.12,z),Vector3(0.65,0.02,0.12))
func _road(label: String,pos: Vector3,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.075,0.085,0.095)
    var asphalt_path := "res://assets/textures/asphalt_01_diffuse.jpg"
    if ResourceLoader.exists(asphalt_path):
        mat.albedo_texture = load(asphalt_path)
        mat.uv1_scale = Vector3(8,8,1)
    mesh.material_override = mat
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
func _sidewalk(pos: Vector3,size: Vector3) -> void:
    var mesh_node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_node.mesh = mesh
    mesh_node.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34,0.35,0.34)
    var pavement_path := "res://assets/textures/concrete_pavement_diffuse.jpg"
    if ResourceLoader.exists(pavement_path):
        mat.albedo_texture = load(pavement_path)
    mesh_node.material_override = mat
    add_child(mesh_node)
func _marking(pos: Vector3,size: Vector3) -> void:
    var marker := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    marker.mesh = mesh
    marker.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.72,0.72,0.65)
    marker.material_override = mat
    add_child(marker)
func _build_districts() -> void:
    for data in district_data:
        var sign := Label3D.new()
        sign.text = str(data.name)
        sign.position = data.center + Vector3(0,float(data.height)+1.5,0)
        sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sign.font_size = 34
        add_child(sign)
        for side in [-1.0,1.0]:
            var block := StaticBody3D.new()
            var block_height: float = float(data.height)
            var block_pos: Vector3 = data.center + Vector3(side*7.0,block_height/2.0,8.0 if data.name != "Промышленная окраина" else -8.0)
            block.position = block_pos
            var block_mesh := MeshInstance3D.new()
            var block_shape_mesh := BoxMesh.new()
            block_shape_mesh.size = Vector3(4.0,block_height,4.0)
            block_mesh.mesh = block_shape_mesh
            var block_material := StandardMaterial3D.new()
            block_material.albedo_color = data.color
            block_mesh.material_override = block_material
            block.add_child(block_mesh)
            var block_collision := CollisionShape3D.new()
            var block_shape := BoxShape3D.new()
            block_shape.size = block_shape_mesh.size
            block_collision.shape = block_shape
            block.add_child(block_collision)
            add_child(block)
    var extra := [
        [Vector3(-34,0,-29),Vector3(7,6,7),Color(0.35,0.39,0.43)],
        [Vector3(-17,0,-32),Vector3(8,8,7),Color(0.3,0.35,0.4)],
        [Vector3(17,0,-34),Vector3(10,5,8),Color(0.38,0.31,0.24)],
        [Vector3(34,0,-23),Vector3(8,7,9),Color(0.42,0.34,0.25)],
        [Vector3(-34,0,-8),Vector3(7,8,8),Color(0.27,0.34,0.4)],
        [Vector3(34,0,-7),Vector3(8,10,8),Color(0.24,0.31,0.38)]
    ]
    for item in extra:
        var building := StaticBody3D.new()
        building.position = item[0] + Vector3(0,item[1].y/2,0)
        var mesh := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = item[1]
        mesh.mesh = box
        var mat := StandardMaterial3D.new()
        mat.albedo_color = item[2]
        mesh.material_override = mat
        building.add_child(mesh)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = item[1]
        collision.shape = shape
        building.add_child(collision)
        add_child(building)
func _build_lamps() -> void:
    for x in [-31.0,0.0,31.0]:
        for z in [-30.0]:
            var pole := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.07
            mesh.bottom_radius = 0.1
            mesh.height = 4.5
            pole.mesh = mesh
            pole.position = Vector3(x,2.25,z+5.0)
            add_child(pole)
            var light := OmniLight3D.new()
            light.position = Vector3(x,4.4,z+5.0)
            light.light_color = Color(1.0,0.82,0.58)
            light.light_energy = 0.0
            light.omni_range = 9.0
            light.shadow_enabled = false
            add_child(light)
            night_lamps.append(light)
func _build_weather() -> void:
    rain = GPUParticles3D.new()
    rain.name = "RainParticles"
    rain.amount = 500
    rain.lifetime = 1.6
    rain.emitting = false
    rain.position = Vector3(0,12,0)
    var process := ParticleProcessMaterial.new()
    process.direction = Vector3(0,-1,0)
    process.initial_velocity_min = 13.0
    process.initial_velocity_max = 18.0
    process.gravity = Vector3(0,-2,0)
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(45,2,45)
    rain.process_material = process
    var draw := BoxMesh.new()
    draw.size = Vector3(0.025,0.55,0.025)
    rain.draw_pass_1 = draw
    add_child(rain)
func set_weather(is_rain: bool) -> void:
    rainy = is_rain
    if is_instance_valid(rain):
        rain.emitting = rainy
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("set_rain"):
        audio.call("set_rain",rainy)
func _spawn_pedestrians() -> void:
    var routes := [
        [Vector3(-20,0.1,-5),Vector3(-20,0.1,18),Vector3(-5,0.1,18)],
        [Vector3(5,0.1,-30),Vector3(5,0.1,-5),Vector3(22,0.1,-5)],
        [Vector3(22,0.1,20),Vector3(0,0.1,20),Vector3(-20,0.1,20)],
        [Vector3(-26,0.1,-34),Vector3(-26,0.1,-5),Vector3(-5,0.1,-5)],
        [Vector3(26,0.1,-34),Vector3(26,0.1,-5),Vector3(5,0.1,-5)],
        [Vector3(-5,0.1,20),Vector3(-5,0.1,-5),Vector3(-26,0.1,-5)],
        [Vector3(5,0.1,-5),Vector3(5,0.1,20),Vector3(26,0.1,20)],
        [Vector3(26,0.1,20),Vector3(26,0.1,-5),Vector3(5,0.1,-5)]
    ]
    for i in range(8):
        var person := CharacterBody3D.new()
        person.name = "Pedestrian_%02d" % (i+1)
        person.add_to_group("pedestrians")
        var capsule := MeshInstance3D.new()
        var shape_mesh := CapsuleMesh.new()
        shape_mesh.radius = 0.28
        shape_mesh.height = 1.55
        capsule.mesh = shape_mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = [Color(0.3,0.48,0.65),Color(0.62,0.36,0.28),Color(0.35,0.52,0.37),Color(0.55,0.52,0.42)][i%4]
        capsule.material_override = mat
        capsule.position.y = 0.9
        person.add_child(capsule)
        var collision := CollisionShape3D.new()
        var body_shape := CapsuleShape3D.new()
        body_shape.radius = 0.3
        body_shape.height = 1.6
        collision.shape = body_shape
        collision.position.y = 0.9
        person.add_child(collision)
        var profile := Node3D.new()
        profile.set_script(NPC_SCRIPT)
        profile.set("npc_name",["Илья","Мария","Виктор","Елена","Артём","Ольга","Денис","София"][i])
        profile.set("role","Прохожий")
        profile.set("show_body",false)
        profile.add_to_group("dialogue_npcs")
        person.add_child(profile)
        person.set_meta("route",routes[i])
        person.set_meta("route_index",0)
        person.set_meta("flee_timer",0.0)
        person.position = routes[i][0]
        add_child(person)
        pedestrians.append(person)
func _update_pedestrians(delta: float) -> void:
    for person in pedestrians:
        if not is_instance_valid(person):
            continue
        var fleeing := false
        if is_instance_valid(player) and person.global_position.distance_to(player.global_position) < 3.2:
            fleeing = true
        for enemy in get_tree().get_nodes_in_group("enemies"):
            if is_instance_valid(enemy) and person.global_position.distance_to(enemy.global_position) < 9.0:
                fleeing = true
                break
        if fleeing:
            person.set_meta("flee_timer",1.8)
        else:
            person.set_meta("flee_timer",maxf(0.0,float(person.get_meta("flee_timer"))-delta))
        var route: Array = person.get_meta("route")
        var index := int(person.get_meta("route_index"))
        var target: Vector3 = person.global_position + Vector3(0,0,1)
        if float(person.get_meta("flee_timer")) > 0.0 and is_instance_valid(player):
            target = person.global_position + (person.global_position-player.global_position).normalized()*8.0
        else:
            target = route[index]
            if person.global_position.distance_to(target) < 1.0:
                index = (index+1)%route.size()
                person.set_meta("route_index",index)
                target = route[index]
        var direction := target-person.global_position
        direction.y = 0
        if direction.length() > 0.2:
            person.velocity = direction.normalized() * (4.8 if fleeing else 1.6)
            person.move_and_slide()
        if person.get_child_count() > 0 and person.get_child(0) is MeshInstance3D:
            person.get_child(0).rotation.z = sin(elapsed*8.0+float(person.get_instance_id()%11))*0.07 if direction.length() > 0.2 else 0.0

func on_gunshot(origin: Vector3) -> void:
    for person in pedestrians:
        if is_instance_valid(person) and person.global_position.distance_to(origin) <= 38.0:
            person.set_meta("flee_timer",4.0)
func on_emergency() -> void:
    for person in pedestrians:
        if is_instance_valid(person):
            person.set_meta("flee_timer",6.0)
