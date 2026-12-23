extends CanvasLayer

signal joystick_changed(value: Vector2)
signal look_dragged(delta: Vector2)
signal interact_pressed(building_title: String)
signal decree_selected(decree_name: String, effect: int)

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
    top.size = Vector2(500, 48)
    root.add_child(top)
    status_label = Label.new()
    status_label.text = "ЗДОРОВЬЕ: 100    РЕЙТИНГ: 55"
    status_label.add_theme_font_size_override("font_size", 22)
    top.add_child(status_label)
    objective_label = Label.new()
    objective_label.position = Vector2(18, 66)
    objective_label.add_theme_font_size_override("font_size", 18)
    root.add_child(objective_label)
    var joystick_hint := Label.new()
    joystick_hint.text = "◉ ДВИЖЕНИЕ"
    joystick_hint.position = Vector2(34, 610)
    joystick_hint.add_theme_font_size_override("font_size", 18)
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

func _button(parent: Control, label: String, pos: Vector2, size: Vector2) -> Button:
    var button := Button.new()
    button.text = label
    button.position = pos
    button.size = size
    button.add_theme_font_size_override("font_size", 19)
    parent.add_child(button)
    return button

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x * 0.45 and event.position.y > 300:
            _joystick_touch = event.index
            _joy_origin = event.position
            _set_joystick(Vector2.ZERO)
        elif event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
            _look_touch = event.index
        elif not event.pressed:
            if event.index == _joystick_touch:
                _joystick_touch = -1
                _set_joystick(Vector2.ZERO)
            if event.index == _look_touch:
                _look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == _joystick_touch:
            _set_joystick(((event.position - _joy_origin) / 75.0).limit_length(1.0))
        elif event.index == _look_touch:
            look_dragged.emit(event.relative)

func _set_joystick(value: Vector2) -> void:
    joystick_changed.emit(value)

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
    heading.add_theme_font_size_override("font_size", 22)
    box.add_child(heading)
    var description := Label.new()
    description.text = "Выберите президентское решение:"
    box.add_child(description)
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
    button.pressed.connect(func():
        decree_selected.emit(title, effect)
        panel.visible = false
    )
    parent.add_child(button)

func apply_decree(title: String, effect: int) -> void:
    current_rating = clampi(current_rating + effect, 0, 100)
    update_health(100.0, 100.0)
    set_objective("Подписан указ: " + title)
