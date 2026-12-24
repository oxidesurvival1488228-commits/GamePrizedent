extends CanvasLayer
signal decree_signed(decree: Dictionary)
signal terminal_closed
const CATALOG = preload("res://scripts/decree_catalog.gd")
const DOCUMENT_DATA = preload("res://scripts/decree_document_data.gd")
const DOCUMENT_SCENE = preload("res://scenes/decree_document_ui.tscn")
var rating := 55
var city_order := 50
var organization_reputation: Dictionary = {"МВД":50,"ФСБ":50,"СК":50,"Больница":50,"Администрация":50}
var active_decrees: Array[String] = []
var decree_log: Array[String] = []
var selected: Dictionary = {}
var category := "Все"
var body: VBoxContainer
var detail: RichTextLabel
var status: Label
var list_box: VBoxContainer
var journal_mode := false
var document_instance
func _ready() -> void:
    layer = 30
    _build()
    _refresh()
func _build() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    var bg := ColorRect.new()
    bg.color = Color(0.025,0.045,0.07)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)
    var desktop := VBoxContainer.new()
    desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    desktop.add_theme_constant_override("separation",14)
    root.add_child(desktop)
    var bar := HBoxContainer.new()
    desktop.add_child(bar)
    var heading := Label.new()
    heading.text = "ВЕЛОРИЯ  /  РАБОЧИЙ СТОЛ ПРЕЗИДЕНТА"
    heading.add_theme_font_size_override("font_size",24)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.add_child(heading)
    status = Label.new()
    bar.add_child(status)
    var exit := Button.new()
    exit.text = "ВЫЙТИ"
    exit.pressed.connect(_play_ui_click)
    exit.pressed.connect(func(): terminal_closed.emit(); visible = false)
    bar.add_child(exit)
    var icon_grid := GridContainer.new()
    icon_grid.columns = 2
    icon_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    desktop.add_child(icon_grid)
    for entry in ["Указы","Активные указы","Сводка","Журнал","Настройки"]:
        var icon := Button.new()
        icon.text = "▣\n"+entry
        icon.custom_minimum_size = Vector2(220,120)
        icon.add_theme_font_size_override("font_size",22)
        icon.pressed.connect(_play_ui_click)
        icon.pressed.connect(_navigate.bind(entry))
        icon_grid.add_child(icon)
    var hint := Label.new()
    hint.text = "Выберите папку на рабочем столе. Окна открываются поверх рабочего стола."
    desktop.add_child(hint)
    var window := PanelContainer.new()
    window.name = "DesktopWindow"
    window.set_anchors_preset(Control.PRESET_CENTER)
    window.position = Vector2(-390,-260)
    window.size = Vector2(780,520)
    window.visible = false
    window.z_index = 10
    root.add_child(window)
    var window_layout := VBoxContainer.new()
    window.add_child(window_layout)
    var window_bar := HBoxContainer.new()
    window_layout.add_child(window_bar)
    var window_title := Label.new()
    window_title.name = "WindowTitle"
    window_title.text = "ОКНО"
    window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    window_bar.add_child(window_title)
    var minimize := Button.new()
    minimize.text = "СВЕРНУТЬ"
    minimize.pressed.connect(_play_ui_click)
    minimize.pressed.connect(func(): window.visible = false)
    window_bar.add_child(minimize)
    var close := Button.new()
    close.text = "ЗАКРЫТЬ"
    close.pressed.connect(_play_ui_click)
    close.pressed.connect(func(): window.visible = false)
    window_bar.add_child(close)
    var split := HSplitContainer.new()
    split.size_flags_vertical = Control.SIZE_EXPAND_FILL
    window_layout.add_child(split)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size.x = 360
    split.add_child(scroll)
    list_box = VBoxContainer.new()
    list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list_box)
    var details := PanelContainer.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    split.add_child(details)
    var detail_box := VBoxContainer.new()
    details.add_child(detail_box)
    detail = RichTextLabel.new()
    detail.bbcode_enabled = true
    detail.fit_content = true
    detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_box.add_child(detail)
    var sign := Button.new()
    sign.text = "ПОДПИСАТЬ УКАЗ"
    sign.custom_minimum_size.y = 54
    sign.pressed.connect(_sign_selected)
    detail_box.add_child(sign)
    _refresh()
func _style(fill: Color,border_color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = fill
    s.border_color = border_color
    s.set_border_width_all(1)
    s.set_corner_radius_all(8)
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 8
    s.content_margin_bottom = 8
    return s
func _refresh() -> void:
    status.text = "РЕЙТИНГ %d  |  ПОРЯДОК %d  |  АКТИВНЫЕ УКАЗЫ %d" % [rating,city_order,active_decrees.size()]
    for child in list_box.get_children():
        child.queue_free()
    for decree in CATALOG.DECREES:
        if category != "Все" and decree.category != category:
            continue
        var b := Button.new()
        b.text = "%s  [%s]  рейтинг %+d" % [decree.name,decree.category,decree.rating]
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.pressed.connect(_play_ui_click)
        b.pressed.connect(_select.bind(decree))
        list_box.add_child(b)
    if selected.is_empty():
        detail.text = "Выберите документ слева.\n\nТерминал: указы, городская сводка, активные решения и журнал подписания."
func _set_category(value: String) -> void:
    category = value
    _refresh()
func _select(value: Dictionary) -> void:
    selected = value
    var data: Dictionary = DOCUMENT_DATA.make_document(value,decree_log.size()+1)
    document_instance = DOCUMENT_SCENE.instantiate()
    add_child(document_instance)
    document_instance.setup(data)
    document_instance.signed.connect(_on_document_signed)
    document_instance.closed.connect(_on_document_closed)
func _on_document_signed(data: Dictionary) -> void:
    if selected.is_empty():
        return
    var d: Dictionary = selected.duplicate(true)
    if str(d.id) in active_decrees:
        status.text = "Этот указ уже действует или был подписан ранее."
        return
    rating = clampi(rating + int(d.rating),0,100)
    city_order = clampi(city_order + int(d.order),0,100)
    organization_reputation[d.org] = clampi(int(organization_reputation.get(d.org,50))+int(d.reputation),0,100)
    active_decrees.append(str(d.id))
    decree_log.append("%02d. %s — подписан" % [decree_log.size()+1,d.name])
    decree_signed.emit(d)
    status.text = "Указ подписан: "+str(data.get("title",d.name))
    _refresh()
func _on_document_closed() -> void:
    document_instance = null
func _navigate(page: String) -> void:
    var window := get_node_or_null("Control/DesktopWindow")
    if window == null:
        window = find_child("DesktopWindow",true,false)
    if window:
        window.visible = true
        var window_title := window.find_child("WindowTitle",true,false) as Label
        if window_title:
            window_title.text = page.to_upper()
    if page == "Указы":
        category = "Все"
        _refresh()
    elif page == "Активные указы":
        for child in list_box.get_children():
            child.queue_free()
        if active_decrees.is_empty():
            var empty_label := Label.new()
            empty_label.text = "Активных указов нет."
            list_box.add_child(empty_label)
        else:
            for decree_id in active_decrees:
                for decree in CATALOG.DECREES:
                    if str(decree.id) == decree_id:
                        var active_label := Label.new()
                        active_label.text = "ДЕЙСТВУЕТ: " + str(decree.name)
                        list_box.add_child(active_label)
                        break
        if "emergency" in active_decrees:
            var cancel := Button.new()
            cancel.text = "ОТМЕНИТЬ ЧРЕЗВЫЧАЙНОЕ ПОЛОЖЕНИЕ"
            cancel.pressed.connect(_cancel_emergency)
            list_box.add_child(cancel)
        detail.text = "АКТИВНЫЕ УКАЗЫ\\nПовторное подписание одного и того же указа не допускается. Чрезвычайное положение можно отменить отдельной командой."
    elif page == "Сводка" or page == "Настройки":
        for child in list_box.get_children():
            child.queue_free()
        detail.text = "СВОДКА ГОРОДА\nРейтинг: %d\nПорядок: %d\nАктивные указы: %d\nРепутация организаций:\n%s\n\nНАСТРОЙКИ\nИнтерфейс работает в локальном режиме." % [rating,city_order,active_decrees.size(),str(organization_reputation)]
    elif page == "Журнал":
        for child in list_box.get_children():
            child.queue_free()
        detail.text = "ЖУРНАЛ ПОДПИСАНИЯ\n%s" % ("\n".join(decree_log) if not decree_log.is_empty() else "Подписанных указов пока нет.")
func _cancel_emergency() -> void:
    if not active_decrees.has("emergency"):
        return
    active_decrees.erase("emergency")
    rating = clampi(rating+1,0,100)
    city_order = clampi(city_order+2,0,100)
    organization_reputation["МВД"] = clampi(int(organization_reputation.get("МВД",50))+2,0,100)
    decree_log.append("%02d. Чрезвычайное положение — отменено" % (decree_log.size()+1))
    decree_signed.emit({"id":"cancel_emergency","name":"Отмена чрезвычайного положения","category":"Безопасность","rating":1,"order":2,"org":"МВД","reputation":2})
    _navigate("Активные указы")

func _sign_selected() -> void:
    if not selected.is_empty():
        _select(selected)

func _play_ui_click() -> void:
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("play_sfx"):
        audio.call("play_sfx","ui")


func get_persistent_state() -> Dictionary:
    return {
        "rating": rating,
        "city_order": city_order,
        "organization_reputation": organization_reputation.duplicate(true),
        "active_decrees": active_decrees.duplicate(),
        "decree_log": decree_log.duplicate()
    }

func apply_persistent_state(data: Dictionary) -> void:
    rating = clampi(int(data.get("rating", rating)), 0, 100)
    city_order = clampi(int(data.get("city_order", city_order)), 0, 100)
    var saved_reputation: Variant = data.get("organization_reputation", {})
    if saved_reputation is Dictionary:
        for organization in organization_reputation.keys():
            organization_reputation[organization] = clampi(int(saved_reputation.get(organization, organization_reputation[organization])), 0, 100)
    active_decrees.clear()
    var saved_active: Variant = data.get("active_decrees", [])
    if saved_active is Array:
        for decree_id in saved_active:
            var id := str(decree_id)
            if not id.is_empty() and not active_decrees.has(id):
                active_decrees.append(id)
    decree_log.clear()
    var saved_log: Variant = data.get("decree_log", [])
    if saved_log is Array:
        for entry in saved_log:
            decree_log.append(str(entry))
    if is_node_ready():
        _refresh()
