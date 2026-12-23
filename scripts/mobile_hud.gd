extends CanvasLayer

signal joystick_changed(value: Vector2)
signal look_dragged(delta: Vector2)
signal interact_pressed(building_title: String)
signal decree_selected(decree_name: String, effect: int)
signal destination_selected(destination_id: String, world_position: Vector3)

var is_running := false
var nearby_building := ""
var current_rating := 55
var _joystick_touch := -1
var _look_touch := -1
var _joy_origin := Vector2.ZERO
var panel: PanelContainer
var objective_label: Label
var interact_button: Button
var status_label: Label
var map_panel: PanelContainer
var fade_rect: ColorRect
var map_open := false

var points := [
 {"id":"mvd","title":"МВД","pos":Vector3(0,0,-13)},
 {"id":"fsb","title":"ФСБ","pos":Vector3(-25,0,-25)},
 {"id":"sk","title":"Следственный комитет","pos":Vector3(27,0,-27)},
 {"id":"hospital","title":"Больница","pos":Vector3(18,0,-15)},
 {"id":"admin","title":"Администрация","pos":Vector3(-17,0,-5)},
 {"id":"government","title":"Вернуться в правительство","pos":Vector3(0,0,24)}
]

func _ready() -> void:
    add_to_group("mobile_hud")
    _build_ui()

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)
    var top := HBoxContainer.new()
    top.position = Vector2(18, 14)
    top.size = Vector2(700, 48)
    root.add_child(top)
    status_label = Label.new()
    status_label.text = "ЗДОРОВЬЕ: 100    РЕЙТИНГ: 55"
    status_label.add_theme_font_size_override("font_size", 22)
    top.add_child(status_label)
    var map_button := Button.new()
    map_button.text = "МИНИКАРТА"
    map_button.custom_minimum_size = Vector2(155, 44)
    map_button.pressed.connect(toggle_map)
    top.add_child(map_button)
    objective_label = Label.new()
    objective_label.position = Vector2(18, 66)
    objective_label.add_theme_font_size_override("font_size", 18)
    root.add_child(objective_label)
    var joystick_hint := Label.new()
    joystick_hint.text = "◉ ДВИЖЕНИЕ"
    joystick_hint.position = Vector2(34, 610)
    root.add_child(joystick_hint)
    var fire := _button(root, "ОГОНЬ", Vector2(1090, 570), Vector2(150, 70))
    fire.button_down.connect(func(): Input.action_press("fire"))
    fire.button_up.connect(func(): Input.action_release("fire"))
    var run := _button(root, "БЕГ", Vector2(920, 610), Vector2(130, 58))
    run.button_down.connect(func(): is_running = true)
    run.button_up.connect(func(): is_running = false)
    interact_button = _button(root, "ПРОВЕРИТЬ ОБЪЕКТ", Vector2(900, 500), Vector2(220, 58))
    interact_button.visible = false
    interact_button.pressed.connect(func(): interact_pressed.emit(nearby_building))
    var decree := _button(root, "УКАЗЫ", Vector2(1090, 480), Vector2(150, 58))
    decree.pressed.connect(func(): open_inspection("Президентская канцелярия"))
    panel = PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-240, -170)
    panel.size = Vector2(480, 340)
    panel.visible = false
    root.add_child(panel)
    map_panel = PanelContainer.new()
    map_panel.set_anchors_preset(Control.PRESET_CENTER)
    map_panel.position = Vector2(-310, -260)
    map_panel.size = Vector2(620, 520)
    map_panel.visible = false
    root.add_child(map_panel)
    var map_box := VBoxContainer.new()
    map_panel.add_child(map_box)
    var map_title := Label.new()
    map_title.text = "КАРТА НОВОГРАДА — ВЫБЕРИТЕ ТОЧКУ ВЫЕЗДА"
    map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_box.add_child(map_title)
    var map_grid := GridContainer.new()
    map_grid.columns = 2
    map_box.add_child(map_grid)
    for point in points:
        var marker := Button.new()
        marker.text = "● " + str(point.title)
        marker.custom_minimum_size = Vector2(275, 62)
        var point_id: String = point.id
        var point_pos: Vector3 = point.pos
        marker.pressed.connect(func(): destination_selected.emit(point_id, point_pos); close_map())
        map_grid.add_child(marker)
    var close_map_button := Button.new()
    close_map_button.text = "ЗАКРЫТЬ КАРТУ"
    close_map_button.pressed.connect(close_map)
    map_box.add_child(close_map_button)
    fade_rect = ColorRect.new()
    fade_rect.color = Color(0,0,0,0)
    fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(fade_rect)

func _button(parent: Control, label: String, pos: Vector2, size: Vector2) -> Button:
    var button := Button.new()
    button.text = label
    button.position = pos
    button.size = size
    button.add_theme_font_size_override("font_size", 19)
    parent.add_child(button)
    return button

func toggle_map() -> void:
    map_open = not map_open
    map_panel.visible = map_open

func close_map() -> void:
    map_open = false
    map_panel.visible = false

func fade_to_black(duration: float) -> void:
    var tween := create_tween()
    tween.tween_property(fade_rect, "color:a", 1.0, duration)
    await tween.finished

func fade_from_black(duration: float) -> void:
    var tween := create_tween()
    tween.tween_property(fade_rect, "color:a", 0.0, duration)
    await tween.finished

func _input(event: InputEvent) -> void:
    if map_open:
        return
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and event.position.y > 300:
            _joystick_touch = event.index
            _joy_origin = event.position
            joystick_changed.emit(Vector2.ZERO)
        elif event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
            _look_touch = event.index
        elif not event.pressed:
            if event.index == _joystick_touch:
                _joystick_touch = -1
                joystick_changed.emit(Vector2.ZERO)
            if event.index == _look_touch:
                _look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == _joystick_touch:
            joystick_changed.emit(((event.position - _joy_origin) / 75.0).limit_length(1.0))
        elif event.index == _look_touch:
            look_dragged.emit(event.relative)

func set_objective(value: String) -> void:
    objective_label.text = "Цель: " + value

func update_health(value: float, maximum: float) -> void:
    status_label.text = "ЗДОРОВЬЕ: " + str(roundi(value)) + "/" + str(roundi(maximum)) + "    РЕЙТИНГ: " + str(current_rating)

func show_interact(title: String) -> void:
    nearby_building = title
    interact_button.visible = true

func hide_interact() -> void:
    nearby_building = ""
    interact_button.visible = false

func open_inspection(title: String) -> void:
    panel.visible = true
    for child in panel.get_children():
        child.queue_free()
    var box := VBoxContainer.new()
    panel.add_child(box)
    var heading := Label.new()
    heading.text = "ПРОВЕРКА: " + title
    box.add_child(heading)
    box.add_child(Label.new())
    _add_decree(box, "Усилить финансирование", 4)
    _add_decree(box, "Провести служебную проверку", 2)
    _add_decree(box, "Антикоррупционный указ", 6)
    _add_decree(box, "Сократить расходы ведомства", -3)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ"
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)

func _add_decree(parent: VBoxContainer, title: String, effect: int) -> void:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size.y = 42
    button.pressed.connect(func(): decree_selected.emit(title, effect); panel.visible = false)
    parent.add_child(button)

func apply_decree(title: String, effect: int) -> void:
    current_rating = clampi(current_rating + effect, 0, 100)
    update_health(100.0, 100.0)
    set_objective("Подписан указ: " + title)
