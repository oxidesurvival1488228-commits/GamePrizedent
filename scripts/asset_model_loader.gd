extends RefCounted
class_name AssetModelLoader

const ROOTS := {
    "vehicles":"res://assets/models/vehicles/",
    "characters":"res://assets/models/characters/",
    "buildings":"res://assets/models/buildings/",
    "weapons":"res://assets/models/weapons/",
    "city":"res://assets/models/city/"
}
static func instantiate_model(category: String, preferred_tokens: Array[String] = []) -> Node3D:
    if not ROOTS.has(category):
        return null
    var folder: String = ROOTS[category]
    var directory := DirAccess.open(folder)
    if directory == null:
        return null
    var files := directory.get_files()
    files.sort()
    var candidates: Array[String] = []
    for file in files:
        var lower := file.to_lower()
        if not (lower.ends_with(".glb") or lower.ends_with(".gltf") or lower.ends_with(".tscn")):
            continue
        candidates.append(file)
    if candidates.is_empty():
        return null
    var selected := ""
    for token in preferred_tokens:
        for file in candidates:
            if file.to_lower().contains(token.to_lower()):
                selected = file
                break
        if selected != "":
            break
    if selected == "":
        selected = candidates[0]
    var resource := load(folder+selected)
    if resource == null:
        push_warning("AssetModelLoader: не удалось загрузить "+folder+selected)
        return null
    var instance: Node = resource.instantiate() if resource is PackedScene else null
    if instance == null:
        push_warning("AssetModelLoader: ресурс не является PackedScene: "+folder+selected)
        return null
    if not (instance is Node3D):
        instance.free()
        push_warning("AssetModelLoader: корневой узел модели не Node3D: "+folder+selected)
        return null
    return instance as Node3D

static func play_first_animation(root: Node) -> bool:
    for node in root.find_children("*","AnimationPlayer",true,false):
        var animation_player := node as AnimationPlayer
        if animation_player != null:
            var names := animation_player.get_animation_list()
            if not names.is_empty():
                animation_player.play(str(names[0]))
                return true
    return false
