extends Node3D

@export var vehicle_count := 8
@export var follow_distance := 7.0
@export var follow_speed := 5.5
@export var turn_speed := 3.0
var target: Node3D
var vehicles: Array[Node3D] = []
var vehicle_names := ["Передовая разведка", "Дорожная безопасность", "Группа охраны А", "Президентский лимузин", "Группа охраны Б", "Оперативный резерв", "Связь и координация", "Медицинское сопровождение"]

func setup(follow_target: Node3D) -> void:
    target = follow_target

func _ready() -> void:
    _spawn_convoy()

func _process(delta: float) -> void:
    if not is_instance_valid(target) or vehicles.is_empty():
        return
    for i in range(vehicles.size()):
        var car := vehicles[i]
        var leader: Node3D = target if i == 0 else vehicles[i - 1]
        var direction := -leader.global_transform.basis.z
        direction.y = 0.0
        if direction.length_squared() < 0.01:
            direction = Vector3.FORWARD
        direction = direction.normalized()
        var distance := 9.0 if i == 0 else follow_distance
        var desired := leader.global_position - direction * distance
        desired.y = 0.0
        var offset := desired - car.global_position
        var gap := offset.length()
        if gap > 0.15:
            var step := minf(gap, follow_speed * delta * clampf(gap / 2.0, 0.35, 2.0))
            car.global_position += offset.normalized() * step
            var flat_direction := leader.global_position - car.global_position
            flat_direction.y = 0.0
            if flat_direction.length_squared() > 0.01:
                var desired_yaw := atan2(-flat_direction.x, -flat_direction.z)
                car.rotation.y = lerp_angle(car.rotation.y, desired_yaw, clampf(turn_speed * delta, 0.0, 1.0))

func _spawn_convoy() -> void:
    for i in range(vehicle_count):
        var car := Node3D.new()
        car.name = "Vehicle_%02d_%s" % [i + 1, vehicle_names[i % vehicle_names.size()]]
        add_child(car)
        _build_vehicle(car, i)
        vehicles.append(car)
        car.position = Vector3(0, 0, 18.0 + float(i) * follow_distance)

func _build_vehicle(car: Node3D, index: int) -> void:
    var is_limo := index == 3
    var body_color := Color(0.025, 0.035, 0.045) if is_limo else Color(0.07, 0.085, 0.1)
    car.add_child(_mesh_box(Vector3(2.15 if is_limo else 1.9, 0.65, 4.8 if is_limo else 3.8), Vector3(0, 0.75, 0), body_color))
    car.add_child(_mesh_box(Vector3(1.75 if is_limo else 1.55, 0.65, 2.5 if is_limo else 1.9), Vector3(0, 1.35, -0.05), Color(0.035, 0.055, 0.07)))
    for x in [-0.92, 0.92]:
        for z in [-1.25, 1.25]:
            var wheel := MeshInstance3D.new()
            var cylinder := CylinderMesh.new()
            cylinder.top_radius = 0.38
            cylinder.bottom_radius = 0.38
            cylinder.height = 0.22
            wheel.mesh = cylinder
            wheel.position = Vector3(x, 0.42, z)
            wheel.rotation_degrees.z = 90
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.012, 0.012, 0.014)
            wheel.material_override = rubber
            car.add_child(wheel)
    if is_limo:
        car.add_child(_mesh_box(Vector3(0.65, 0.08, 0.55), Vector3(0, 1.72, 0.2), Color(0.12, 0.12, 0.13)))
    if index == 0 or index == 1 or index == 4:
        car.add_child(_mesh_box(Vector3(0.75, 0.12, 0.22), Vector3(0, 1.72, -0.05), Color(0.08, 0.25, 0.75)))

func _mesh_box(size: Vector3, local_position: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = local_position
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = 0.35
    material.roughness = 0.42
    mesh_instance.material_override = material
    return mesh_instance
