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
    bg.color = Color(0.035,0.055,0.075)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)
    var shell := PanelContainer.new()
    shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shell.add_theme_stylebox_override("panel",_style(Color(0.07,0.1,0.13),Color(0.2,0.65,0.8)))
    root.add_child(shell)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation",10)
    shell.add_child(layout)
    var header := HBoxContainer.new()
    layout.add_child(header)
    var heading := Label.new()
    heading.text = "ВЕЛОРИЯ  /  ПРЕЗИДЕНТСКИЙ ТЕРМИНАЛ"
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_theme_font_size_override("font_size",24)
    header.add_child(heading)
    var close := Button.new()
    close.text = "ВЕРНУТЬСЯ В ИГРУ"
    close.pressed.connect(func(): terminal_closed.emit(); visible = false)
    header.add_child(close)
    status = Label.new()
    layout.add_child(status)
    var desktop := HBoxContainer.new()
    desktop.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(desktop)
    var sidebar := VBoxContainer.new()
    sidebar.custom_minimum_size.x = 185
    desktop.add_child(sidebar)
    for entry in ["Рабочий стол","Указы","Сводка города","Активные указы","Журнал указов"]:
        var b := Button.new()
        b.text = entry
        b.pressed.connect(_navigate.bind(entry))
        sidebar.add_child(b)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    desktop.add_child(content)
    var title := Label.new()
    title.text = "ЦЕНТР ПРИНЯТИЯ РЕШЕНИЙ"
    title.add_theme_font_size_override("font_size",20)
    content.add_child(title)
    var categories := HFlowContainer.new()
    content.add_child(categories)
    for cat in ["Все","Государственные органы","Экономика","Социальная политика","Безопасность","Внешние и символические"]:
        var b := Button.new()
        b.text = cat
        b.pressed.connect(_set_category.bind(cat))
        categories.add_child(b)
    var split := HSplitContainer.new()
    split.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(split)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size.x = 390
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
    var footer := Label.new()
    footer.text = "Документы сохраняются в журнале текущей сессии. Сохранение между запусками — следующий этап."
    layout.add_child(footer)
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
    if d.id == "emergency" and "emergency" in active_decrees:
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
    if page == "Указы":
        category = "Все"
        _refresh()
    elif page == "Сводка города":
        detail.text = "СВОДКА ГОРОДА\nРейтинг: %d\nПорядок: %d\nРепутация организаций:\n%s" % [rating,city_order,str(organization_reputation)]
    elif page == "Активные указы":
        detail.text = "АКТИВНЫЕ УКАЗЫ\n%s\n\nЧП можно отменить кнопкой ниже." % str(active_decrees)
        if "emergency" in active_decrees:
            var cancel := Button.new()
            cancel.text = "ОТМЕНИТЬ ЧРЕЗВЫЧАЙНОЕ ПОЛОЖЕНИЕ"
            cancel.pressed.connect(_cancel_emergency)
            list_box.add_child(cancel)
    elif page == "Журнал указов":
        detail.text = "ЖУРНАЛ ПОДПИСАНИЯ\n%s" % ("\n".join(decree_log) if not decree_log.is_empty() else "Подписанных указов пока нет.")
    else:
        detail.text = "РАБОЧИЙ СТОЛ\nУказы • Сводка города • Активные решения • Журнал указов"
func _cancel_emergency() -> void:
    active_decrees.erase("emergency")
    city_order = clampi(city_order+2,0,100)
    decree_log.append("%02d. Чрезвычайное положение — отменено" % (decree_log.size()+1))
    decree_signed.emit({"id":"cancel_emergency","name":"Отмена чрезвычайного положения","category":"Безопасность","rating":1,"order":2,"org":"МВД","reputation":2})
    _navigate("Активные указы")

func _sign_selected() -> void:
    if not selected.is_empty():
        _select(selected)
