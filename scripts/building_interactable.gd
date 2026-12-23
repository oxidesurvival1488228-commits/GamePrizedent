extends Area3D

@export var building_title := "Объект"

func _ready() -> void:
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        var hud := get_tree().get_first_node_in_group("mobile_hud")
        if hud != null:
            hud.show_interact(building_title)

func _on_body_exited(body: Node3D) -> void:
    if body.is_in_group("player"):
        var hud := get_tree().get_first_node_in_group("mobile_hud")
        if hud != null:
            hud.hide_interact()
