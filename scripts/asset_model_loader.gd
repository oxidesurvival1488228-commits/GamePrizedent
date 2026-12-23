extends RefCounted
class_name AssetModelLoader

const ROOTS := {
    "vehicles": "res://assets/models/vehicles/",
    "characters": "res://assets/models/characters/",
    "buildings": "res://assets/models/buildings/",
    "weapons": "res://assets/models/weapons/",
    "city": "res://assets/models/city/"
}

# Add exact resource paths here when assets are imported. Explicit paths remain
# discoverable in exported Android PCK files, where directory listing is limited.
const MODEL_FILES := {
    "vehicles": ["res://assets/models/vehicles/limo.tscn", "res://assets/models/vehicles/police_sedan.tscn", "res://assets/models/vehicles/suv.tscn", "res://assets/models/vehicles/sedan.tscn", "res://assets/models/vehicles/ambulance.tscn", "res://assets/models/vehicles/press_van.tscn"],
    "characters": ["res://assets/models/characters/bandit.tscn", "res://assets/models/characters/bodyguard.tscn", "res://assets/models/characters/police_officer.tscn", "res://assets/models/characters/civilian.tscn"],
    "buildings": ["res://assets/models/buildings/hospital.tscn", "res://assets/models/buildings/police_station.tscn", "res://assets/models/buildings/office.tscn", "res://assets/models/buildings/committee.tscn"],
    "weapons": ["res://assets/models/weapons/service_pistol.tscn"],
    "city": ["res://assets/models/city/road_barrier.tscn", "res://assets/models/city/street_lamp.tscn"]
}

const MODEL_EXTENSIONS := [".glb", ".gltf", ".tscn"]


static func instantiate_model(category: String, preferred_tokens: Array[String] = []) -> Node3D:
    if not ROOTS.has(category):
        push_warning("AssetModelLoader: неизвестная категория: " + category)
        return null

    var candidates: Array[String] = []
    for path in MODEL_FILES.get(category, []):
        if _is_model_path(path) and not candidates.has(path):
            candidates.append(path)

    # Directory scanning is useful in the editor and development builds.
    # Exported builds should also list assets explicitly in MODEL_FILES.
    _collect_model_paths(ROOTS[category], candidates)
    candidates.sort()
    if candidates.is_empty():
        return null

    var selected := ""
    for token in preferred_tokens:
        for path in candidates:
            if path.get_file().to_lower().contains(token.to_lower()):
                selected = path
                break
        if not selected.is_empty():
            break
    if selected.is_empty():
        selected = candidates[0]

    var resource := load(selected)
    if resource == null:
        push_warning("AssetModelLoader: не удалось загрузить " + selected)
        return null
    if not (resource is PackedScene):
        push_warning("AssetModelLoader: ресурс не является PackedScene: " + selected)
        return null

    var instance := (resource as PackedScene).instantiate()
    if not (instance is Node3D):
        instance.free()
        push_warning("AssetModelLoader: корневой узел модели не Node3D: " + selected)
        return null
    return instance as Node3D


static func _is_model_path(path: String) -> bool:
    var lower := path.to_lower()
    for extension in MODEL_EXTENSIONS:
        if lower.ends_with(extension):
            return true
    return false


static func _collect_model_paths(folder: String, output: Array[String]) -> void:
    var directory := DirAccess.open(folder)
    if directory == null:
        return

    for file_name in directory.get_files():
        var path: String = folder.path_join(file_name)
        if _is_model_path(path) and not output.has(path):
            output.append(path)

    for directory_name in directory.get_directories():
        _collect_model_paths(folder.path_join(directory_name) + "/", output)


static func play_first_animation(root: Node) -> bool:
    for node in root.find_children("*", "AnimationPlayer", true, false):
        var animation_player := node as AnimationPlayer
        if animation_player == null:
            continue
        var names := animation_player.get_animation_list()
        if names.is_empty():
            continue

        # Prefer a neutral locomotion/idle clip over arbitrary import ordering.
        for preferred in ["idle", "stand", "walk", "run"]:
            for animation_name in names:
                if str(animation_name).to_lower().contains(preferred):
                    animation_player.play(str(animation_name))
                    return true

        animation_player.play(str(names[0]))
        return true
    return false
