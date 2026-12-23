extends Node3D

const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")
signal convoy_ready
@export var follow_distance := 5.2
@export var travel_seconds := 4.0
var vehicles: Array[Node3D] = []
var roles: Array[String] = []
var limo: Node3D
var convoy_config: Array[Dictionary] = [
 {"role":"Передовая разведка","count":2},
 {"role":"Дорожная безопасность / блокировка перекрёстков","count":2},
 {"role":"Охрана А","count":2},
 {"role":"Охрана Б","count":2},
 {"role":"Президентский лимузин","count":1},
 {"role":"Оперативный резерв","count":2},
 {"role":"Связь и координация","count":1},
 {"role":"Медицинское сопровождение","count":1},
 {"role":"РЭБ / глушение связи","count":1},
 {"role":"Пресса / сопровождение","count":1},
 {"role":"Замыкающая машина прикрытия","count":1}
]
var parking_position := Vector3(0, 0, 24)
var busy := false

func _ready() -> void:
    _spawn_convoy()

func get_vehicle_count() -> int:
    return vehicles.size()

func _spawn_convoy() -> void:
    var index := 0
    for entry in convoy_config:
        for n in range(int(entry.count)):
            var car := Node3D.new()
            car.name = "Vehicle_%02d_%s" % [index + 1, str(entry.role).replace("/", "_")]
            add_child(car)
            _build_vehicle(car, str(entry.role), index)
            vehicles.append(car)
            roles.append(str(entry.role))
            if entry.role == "Президентский лимузин":
                limo = car
            index += 1
    park_at_government()

func park_at_government() -> void:
    for i in range(vehicles.size()):
        var car := vehicles[i]
        if car == limo:
            car.position = parking_position
        else:
            var slot := i if i < 8 else i - 1
            var side := -4.0 if slot < 8 else 4.0
            var row := slot % 8 if slot < 8 else slot - 8
            car.position = parking_position + Vector3(side,0,(float(row)-3.5)*4.5)
        car.rotation.y = PI

func play_route(world_points: Array[Vector3]) -> void:
    if busy or world_points.is_empty():
        return
    busy = true
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("set_siren"):
        audio.call("set_siren",true)
    var route: Array[Vector3] = [parking_position]
    route.append_array(world_points)
    var spacing := 5.0
    for point_index in range(1, route.size()):
        var destination: Vector3 = route[point_index]
        var previous: Vector3 = route[point_index - 1]
        var direction := (destination - previous).normalized()
        if direction.length_squared() < 0.001:
            direction = Vector3(0, 0, -1)
        for i in range(vehicles.size()):
            var car := vehicles[i]
            var offset := direction * spacing * float(i)
            var target_position := destination - offset
            if car == limo:
                target_position = destination
            target_position.y = 0.0
            var tween := create_tween()
            tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
            tween.tween_property(car, "global_position", target_position, travel_seconds)
            tween.parallel().tween_property(car, "global_rotation:y", atan2(-direction.x, -direction.z), travel_seconds)
        await get_tree().create_timer(travel_seconds).timeout
    busy = false
    if audio != null and audio.has_method("set_siren"):
        audio.call("set_siren",false)
    convoy_ready.emit()

func _build_vehicle(car: Node3D, role: String, index: int) -> void:
    var is_limo := role == "Президентский лимузин"
    var tokens: Array[String] = ["limo"]
    if not is_limo:
        if role.contains("Медицинское"):
            tokens = ["ambulance"]
        elif role.contains("Пресса"):
            tokens = ["press_van"]
        elif role.contains("Охрана") or role.contains("разведка") or role.contains("резерв"):
            tokens = ["suv"]
        else:
            tokens = ["police_sedan"]
    var imported := MODEL_LOADER.instantiate_model("vehicles",tokens)
    if imported != null:
        imported.name = "ImportedVehicleModel"
        imported.scale = Vector3.ONE * (1.35 if is_limo else 1.0)
        imported.position.y = 0.0
        car.add_child(imported)
    else:
        var width := 2.2 if is_limo else 1.9
        var length := 5.4 if is_limo else 4.0
        car.add_child(_box(Vector3(width,0.72,length),Vector3(0,0.75,0),Color(0.025,0.035,0.045) if is_limo else Color(0.065,0.08,0.095)))
        car.add_child(_box(Vector3(width*0.82,0.62,length*0.55),Vector3(0,1.38,0),Color(0.035,0.055,0.07)))
        for x in [-width*0.52,width*0.52]:
            for z in [-length*0.31,length*0.31]:
                car.add_child(_box(Vector3(0.22,0.55,0.72),Vector3(x,0.42,z),Color(0.01,0.01,0.012)))
    if role.contains("безопасность") or role.contains("Охрана") or role.contains("разведка") or role.contains("прикрытия"):
        car.add_child(_box(Vector3(0.8,0.13,0.22),Vector3(0,1.72,0),Color(0.08,0.2,0.85)))
    if role.contains("РЭБ"):
        car.add_child(_box(Vector3(0.9,0.18,0.8),Vector3(0,1.85,0.1),Color(0.18,0.22,0.24)))
    if role.contains("Пресса"):
        car.add_child(_box(Vector3(0.65,0.18,0.35),Vector3(0,1.8,0),Color(0.65,0.65,0.62)))

func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    instance.material_override = material
    return instance
