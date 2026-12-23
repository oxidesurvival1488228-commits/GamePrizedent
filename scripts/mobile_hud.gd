extends CanvasLayer
signal joystick_changed(value: Vector2)
signal look_dragged(delta: Vector2)
signal interact_pressed(building_title: String)
signal decree_selected(decree_name: String, effect: int)
signal destination_selected(destination_id: String, world_position: Vector3)
signal vehicle_interact_pressed
signal desk_pressed
signal personal_vehicle_interact_pressed
signal identity_present_pressed
signal identity_card_pressed
signal reload_pressed
signal operation_selected(operation_id: String)
signal restart_pressed
signal operation_report_closed
signal phone_pressed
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
var map_canvas: Control
var free_marker: Label
var vehicle_button: Button
var desk_button: Button
var personal_vehicle_button: Button
var identity_present_button: Button
var identity_card_panel: PanelContainer
var ammo_label: Label
var death_panel: Control
var operations_panel: PanelContainer
var map_open := false
var points := [
 {"id":"mvd","title":"МВД","pos":Vector3(10,0,-13),"screen":Vector2(270,115)},
 {"id":"fsb","title":"ФСБ","pos":Vector3(-35,0,-14),"screen":Vector2(105,65)},
 {"id":"sk","title":"СК","pos":Vector3(35,0,-14),"screen":Vector2(395,35)},
 {"id":"hospital","title":"Больница","pos":Vector3(34,0,10),"screen":Vector2(395,135)},
 {"id":"admin","title":"Администрация","pos":Vector3(-8,0,10),"screen":Vector2(145,190)},
 {"id":"government","title":"Правительство / возврат","pos":Vector3(0,0,24),"screen":Vector2(205,300)}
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
    top.position = Vector2(18,14)
    top.size = Vector2(700,48)
    root.add_child(top)
    status_label = Label.new()
    status_label.text = "ЗДОРОВЬЕ: 100    РЕЙТИНГ: 55"
    status_label.add_theme_font_size_override("font_size",22)
    top.add_child(status_label)
    ammo_label = Label.new()
    ammo_label.text = "ПАТРОНЫ: 12/12 +60 | Пистолет"
    ammo_label.add_theme_font_size_override("font_size",19)
    top.add_child(ammo_label)
    var map_button := Button.new()
    map_button.text = "МИНИКАРТА"
    map_button.custom_minimum_size = Vector2(155,44)
    map_button.pressed.connect(toggle_map)
    top.add_child(map_button)
    var identity_card := Button.new()
    identity_card.text = "УДОСТОВЕРЕНИЕ"
    identity_card.custom_minimum_size = Vector2(180,44)
    identity_card.pressed.connect(func(): identity_card_pressed.emit())
    top.add_child(identity_card)
    var phone_button := Button.new()
    phone_button.text = "ТЕЛЕФОН"
    phone_button.custom_minimum_size = Vector2(125,44)
    phone_button.pressed.connect(func(): phone_pressed.emit())
    top.add_child(phone_button)
    objective_label = Label.new()
    objective_label.position = Vector2(18,66)
    objective_label.add_theme_font_size_override("font_size",18)
    root.add_child(objective_label)
    var hint := Label.new()
    hint.text = "◉ ДВИЖЕНИЕ"
    hint.position = Vector2(34,610)
    root.add_child(hint)
    var fire := _button(root,"ОГОНЬ",Vector2(1090,570),Vector2(150,70))
    fire.button_down.connect(func(): Input.action_press("fire"))
    fire.button_up.connect(func(): Input.action_release("fire"))
    var run := _button(root,"БЕГ",Vector2(920,610),Vector2(130,58))
    run.button_down.connect(func(): is_running = true)
    run.button_up.connect(func(): is_running = false)
    interact_button = _button(root,"ПРОВЕРИТЬ ОБЪЕКТ",Vector2(900,500),Vector2(220,58))
    interact_button.visible = false
    interact_button.pressed.connect(func(): interact_pressed.emit(nearby_building))
    vehicle_button = _button(root,"СЕСТЬ В ЛИМУЗИН",Vector2(850,425),Vector2(250,58))
    vehicle_button.visible = false
    vehicle_button.pressed.connect(func(): vehicle_interact_pressed.emit())
    desk_button = _button(root,"СЕСТЬ ЗА СТОЛ",Vector2(850,350),Vector2(250,58))
    desk_button.visible = false
    desk_button.pressed.connect(func(): desk_pressed.emit())
    personal_vehicle_button = _button(root,"ЛИЧНЫЙ АВТОМОБИЛЬ",Vector2(850,275),Vector2(250,58))
    personal_vehicle_button.visible = false
    personal_vehicle_button.pressed.connect(func(): personal_vehicle_interact_pressed.emit())
    identity_present_button = _button(root,"ПОКАЗАТЬ УДОСТОВЕРЕНИЕ",Vector2(850,200),Vector2(270,58))
    identity_present_button.visible = false
    identity_present_button.pressed.connect(func(): identity_present_pressed.emit())
    var reload := _button(root,"ПЕРЕЗАРЯДКА",Vector2(1070,400),Vector2(170,58))
    reload.pressed.connect(func(): reload_pressed.emit())
    var operation := _button(root,"СПЕЦОПЕРАЦИИ",Vector2(1070,330),Vector2(180,58))
    operation.pressed.connect(open_operations)
    var decree := _button(root,"УКАЗЫ",Vector2(1090,480),Vector2(150,58))
    decree.pressed.connect(func(): open_inspection("Президентская канцелярия"))
    panel = PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-240,-170)
    panel.size = Vector2(480,340)
    panel.visible = false
    root.add_child(panel)
    map_panel = PanelContainer.new()
    map_panel.set_anchors_preset(Control.PRESET_CENTER)
    map_panel.position = Vector2(-310,-260)
    map_panel.size = Vector2(620,520)
    map_panel.visible = false
    root.add_child(map_panel)
    var map_box := VBoxContainer.new()
    map_panel.add_child(map_box)
    var title := Label.new()
    title.text = "НОВОГРАД — ВЫБЕРИТЕ МЕТКУ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_box.add_child(title)
    var canvas := Control.new()
    map_canvas = canvas
    canvas.mouse_filter = Control.MOUSE_FILTER_STOP
    canvas.gui_input.connect(_on_map_input)
    canvas.custom_minimum_size = Vector2(580,390)
    canvas.size = Vector2(580,390)
    map_box.add_child(canvas)
    var land := ColorRect.new()
    land.color = Color(0.13,0.2,0.18)
    land.size = Vector2(580,390)
    land.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(land)
    var districts := [
        {"pos":Vector2(203,234),"size":Vector2(174,146),"color":Color(0.12,0.22,0.34,0.42)},
        {"pos":Vector2(14,107),"size":Vector2(551,127),"color":Color(0.22,0.29,0.36,0.38)},
        {"pos":Vector2(377,234),"size":Vector2(188,146),"color":Color(0.18,0.3,0.2,0.42)},
        {"pos":Vector2(14,10),"size":Vector2(551,97),"color":Color(0.34,0.24,0.16,0.42)}
    ]
    for district in districts:
        var zone := ColorRect.new()
        zone.position = district.pos
        zone.size = district.size
        zone.color = district.color
        zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
        canvas.add_child(zone)
    for x_world in [-26.0,0.0,26.0]:
        var road := ColorRect.new()
        road.position = Vector2((x_world+40.0)/80.0*580.0-29.0,0)
        road.size = Vector2(58,390)
        road.color = Color(0.32,0.34,0.35)
        road.mouse_filter = Control.MOUSE_FILTER_IGNORE
        canvas.add_child(road)
    for z_world in [-30.0,-5.0,20.0]:
        var road := ColorRect.new()
        road.position = Vector2(0,(z_world+40.0)/80.0*390.0-19.5)
        road.size = Vector2(580,39)
        road.color = Color(0.32,0.34,0.35)
        road.mouse_filter = Control.MOUSE_FILTER_IGNORE
        canvas.add_child(road)
    for district_label in [{"text":"ЦЕНТР","pos":Vector2(255,350)},{"text":"ДЕЛОВОЙ / СИЛОВОЙ","pos":Vector2(195,120)},{"text":"СОЦИАЛЬНЫЙ","pos":Vector2(420,350)},{"text":"ПРОМЫШЛЕННЫЙ","pos":Vector2(205,24)}]:
        var district_name := Label.new()
        district_name.text = district_label.text
        district_name.position = district_label.pos
        district_name.add_theme_font_size_override("font_size",12)
        district_name.add_theme_color_override("font_color",Color(0.82,0.88,0.86,0.82))
        district_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
        canvas.add_child(district_name)
    for point in points:
        var marker := Button.new()
        marker.text = "● "+str(point.title)
        marker.position = Vector2((point.pos.x+40.0)/80.0*580.0-45.0,(point.pos.z+40.0)/80.0*390.0-18.0)
        marker.size = Vector2(150,38)
        var point_id: String = point.id
        var point_pos: Vector3 = point.pos
        marker.pressed.connect(func(): destination_selected.emit(point_id,point_pos); close_map())
        canvas.add_child(marker)
    free_marker = Label.new()
    free_marker.text = "◆"
    free_marker.add_theme_font_size_override("font_size",28)
    free_marker.add_theme_color_override("font_color",Color(1,0.85,0.1))
    free_marker.visible = false
    free_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.add_child(free_marker)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ КАРТУ"
    close.pressed.connect(close_map)
    map_box.add_child(close)
    fade_rect = ColorRect.new()
    fade_rect.color = Color(0,0,0,0)
    fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(fade_rect)
func _on_map_input(event: InputEvent) -> void:
    var tap := false
    var local_pos := Vector2.ZERO
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        tap = true
        local_pos = event.position
    elif event is InputEventScreenTouch and event.pressed:
        tap = true
        local_pos = event.position
    if not tap or local_pos.x < 0 or local_pos.y < 0 or local_pos.x > 580 or local_pos.y > 390:
        return
    var world_x := (local_pos.x / 580.0) * 80.0 - 40.0
    var world_z := (local_pos.y / 390.0) * 80.0 - 40.0
    free_marker.position = local_pos - Vector2(10,25)
    free_marker.visible = true
    destination_selected.emit("custom",Vector3(world_x,0,world_z))
    close_map()

func show_personal_vehicle_interact(show: bool, inside: bool = false) -> void:
    personal_vehicle_button.visible = show
    personal_vehicle_button.text = "ВЫЙТИ ИЗ ЛИЧНОГО АВТО" if inside else "СЕСТЬ В ЛИЧНОЕ АВТО"

func show_desk_interact(show: bool) -> void:
    desk_button.visible = show

func show_vehicle_interact(show: bool, inside: bool = false) -> void:
    vehicle_button.visible = show
    vehicle_button.text = "ВЫЙТИ ИЗ ЛИМУЗИНА" if inside else "СЕСТЬ В ЛИМУЗИН"

func _button(parent: Control,label: String,pos: Vector2,size: Vector2) -> Button:
    var button := Button.new()
    button.text = label
    button.position = pos
    button.size = size
    button.add_theme_font_size_override("font_size",17)
    button.add_theme_color_override("font_color",Color(0.82,0.9,0.96))
    button.add_theme_color_override("font_hover_color",Color(1.0,0.82,0.42))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.035,0.075,0.11,0.94)
    normal.border_color = Color(0.18,0.42,0.55)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(7)
    normal.content_margin_left = 10
    normal.content_margin_right = 10
    button.add_theme_stylebox_override("normal",normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.08,0.15,0.2,0.98)
    hover.border_color = Color(0.85,0.62,0.25)
    button.add_theme_stylebox_override("hover",hover)
    button.add_theme_stylebox_override("pressed",hover)
    button.pressed.connect(_play_ui_click)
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
    tween.tween_property(fade_rect,"color:a",1.0,duration)
    await tween.finished
func fade_from_black(duration: float) -> void:
    var tween := create_tween()
    tween.tween_property(fade_rect,"color:a",0.0,duration)
    await tween.finished
func _input(event: InputEvent) -> void:
    if map_open:
        return
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x*0.45 and event.position.y > 300:
            _joystick_touch = event.index
            _joy_origin = event.position
            joystick_changed.emit(Vector2.ZERO)
        elif event.pressed and event.position.x > get_viewport().get_visible_rect().size.x*0.45:
            _look_touch = event.index
        elif not event.pressed:
            if event.index == _joystick_touch:
                _joystick_touch = -1
                joystick_changed.emit(Vector2.ZERO)
            if event.index == _look_touch:
                _look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == _joystick_touch:
            joystick_changed.emit(((event.position-_joy_origin)/75.0).limit_length(1.0))
        elif event.index == _look_touch:
            look_dragged.emit(event.relative)
func set_objective(value: String) -> void:
    objective_label.text = "Цель: "+value
func update_health(value: float,maximum: float) -> void:
    status_label.text = "ЗДОРОВЬЕ: "+str(roundi(value))+"/"+str(roundi(maximum))+"    РЕЙТИНГ: "+str(current_rating)

func update_ammo(loaded: int,reserve: int,capacity: int,weapon: String) -> void:
    ammo_label.text = "ПАТРОНЫ: %d/%d +%d | %s" % [loaded,capacity,reserve,weapon]

func open_operations() -> void:
    if is_instance_valid(operations_panel):
        operations_panel.queue_free()
    operations_panel = PanelContainer.new()
    operations_panel.set_anchors_preset(Control.PRESET_CENTER)
    operations_panel.position = Vector2(-260,-180)
    operations_panel.size = Vector2(520,360)
    operations_panel.z_index = 70
    add_child(operations_panel)
    var box := VBoxContainer.new()
    operations_panel.add_child(box)
    var heading := Label.new()
    heading.text = "ЦЕНТР СПЕЦИАЛЬНЫХ ОПЕРАЦИЙ"
    box.add_child(heading)
    var entries := [{"id":"clearance","title":"Зачистка точки","desc":"Уничтожить всех вооружённых противников."},{"id":"hostages","title":"Освобождение заложников","desc":"Уничтожить бандитов, не задев гражданских."},{"id":"arrest","title":"Задержание","desc":"Найти цель и задержать её рядом, не убивая."}]
    for entry in entries:
        var b := Button.new()
        b.text = str(entry.title)+" — "+str(entry.desc)
        b.custom_minimum_size.y = 54
        b.pressed.connect(func(): operation_selected.emit(str(entry.id)); operations_panel.queue_free())
        box.add_child(b)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ"
    close.pressed.connect(func(): operations_panel.queue_free())
    box.add_child(close)

func show_death_screen() -> void:
    if is_instance_valid(death_panel):
        return
    death_panel = Control.new()
    death_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    death_panel.z_index = 100
    add_child(death_panel)
    var shade := ColorRect.new()
    shade.color = Color(0,0,0,0.88)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    death_panel.add_child(shade)
    var box := VBoxContainer.new()
    box.set_anchors_preset(Control.PRESET_CENTER)
    box.position = Vector2(-180,-90)
    box.size = Vector2(360,180)
    death_panel.add_child(box)
    var title := Label.new()
    title.text = "ВЫ ПОГИБЛИ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",34)
    box.add_child(title)
    var restart := Button.new()
    restart.text = "ПЕРЕЗАПУСТИТЬ"
    restart.custom_minimum_size.y = 64
    restart.pressed.connect(func(): restart_pressed.emit())
    box.add_child(restart)

func show_operation_report(success: bool,operation_name: String,reward: int) -> void:
    var report := PanelContainer.new()
    report.set_anchors_preset(Control.PRESET_CENTER)
    report.position = Vector2(-240,-130)
    report.size = Vector2(480,260)
    report.z_index = 85
    add_child(report)
    var box := VBoxContainer.new()
    report.add_child(box)
    var title := Label.new()
    title.text = "ОПЕРАЦИЯ ВЫПОЛНЕНА" if success else "ОПЕРАЦИЯ ПРОВАЛЕНА"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(title)
    var details := Label.new()
    details.text = operation_name+"\nИзменение рейтинга: %+d" % reward
    box.add_child(details)
    var close := Button.new()
    close.text = "ВОЗВРАТ В ПРАВИТЕЛЬСТВО"
    close.pressed.connect(func(): report.queue_free(); operation_report_closed.emit())
    box.add_child(close)
func show_interact(title: String) -> void:
    nearby_building = title
    interact_button.text = "ВЗАИМОДЕЙСТВИЕ: "+title
    interact_button.visible = true
    identity_present_button.visible = true
func hide_interact() -> void:
    nearby_building = ""
    interact_button.visible = false
    identity_present_button.visible = false

func show_identity_card() -> void:
    if is_instance_valid(identity_card_panel):
        identity_card_panel.queue_free()
    identity_card_panel = PanelContainer.new()
    identity_card_panel.set_anchors_preset(Control.PRESET_CENTER)
    identity_card_panel.position = Vector2(-210,-150)
    identity_card_panel.size = Vector2(420,300)
    identity_card_panel.z_index = 80
    add_child(identity_card_panel)
    var card := VBoxContainer.new()
    identity_card_panel.add_child(card)
    var heading := Label.new()
    heading.text = "РЕСПУБЛИКА ВЕЛОРИЯ"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",24)
    card.add_child(heading)
    var subtitle := Label.new()
    subtitle.text = "УДОСТОВЕРЕНИЕ ЛИЧНОСТИ • ПРЕЗИДЕНТ"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    card.add_child(subtitle)
    card.add_child(HSeparator.new())
    for line in ["Фамилия, имя: Президент Республики Велория","Должность: Президент Республики Велория","Страна: Республика Велория","Номер: VL-PRES-0001","Статус: Действительно"]:
        var row := Label.new()
        row.text = line
        row.add_theme_font_size_override("font_size",18)
        card.add_child(row)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ УДОСТОВЕРЕНИЕ"
    close.pressed.connect(func(): identity_card_panel.queue_free(); identity_card_panel = null)
    card.add_child(close)
func open_inspection(title: String) -> void:
    panel.visible = true
    for child in panel.get_children():
        child.queue_free()
    var box := VBoxContainer.new()
    panel.add_child(box)
    var heading := Label.new()
    heading.text = "ПРОВЕРКА: "+title
    box.add_child(heading)
    _add_decree(box,"Усилить финансирование",4)
    _add_decree(box,"Провести служебную проверку",2)
    _add_decree(box,"Антикоррупционный указ",6)
    _add_decree(box,"Сократить расходы ведомства",-3)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ"
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
func _add_decree(parent: VBoxContainer,title: String,effect: int) -> void:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size.y = 42
    button.pressed.connect(func(): decree_selected.emit(title,effect); panel.visible = false)
    parent.add_child(button)
func apply_decree(title: String,effect: int) -> void:
    current_rating = clampi(current_rating+effect,0,100)
    update_health(100.0,100.0)
    set_objective("Подписан указ: "+title)

func _play_ui_click() -> void:
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("play_sfx"):
        audio.call("play_sfx","ui")
