extends CanvasLayer
var panel: PanelContainer
var body: RichTextLabel
var title: Label
var news: Array[String] = ["Сводка Новограда загружена. Обстановка штатная."]
var calls: Array[String] = ["ППС: патруль на связи.","МВД: дежурная часть готова принять распоряжения.","Телохранитель: охрана рядом."]
var messages: Array[String] = ["Защищённый канал Президента активен."]
func _ready() -> void:
    layer = 60
    visible = false
    _build()
func _build() -> void:
    panel = PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-210,-300)
    panel.size = Vector2(420,600)
    add_child(panel)
    var layout := VBoxContainer.new()
    panel.add_child(layout)
    title = Label.new()
    title.text = "ВЕЛОРИЯ • МОБИЛЬНАЯ СВЯЗЬ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(title)
    var tabs := HBoxContainer.new()
    layout.add_child(tabs)
    for tab in ["Новости","Звонки","Сообщения"]:
        var button := Button.new()
        button.text = tab
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(_show_tab.bind(tab))
        tabs.add_child(button)
    body = RichTextLabel.new()
    body.bbcode_enabled = true
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(body)
    var close := Button.new()
    close.text = "ЗАБЛОКИРОВАТЬ ТЕЛЕФОН"
    close.pressed.connect(func(): visible = false)
    layout.add_child(close)
    _show_tab("Новости")
func add_news(entry: String) -> void:
    news.push_front(entry)
    if news.size() > 30:
        news.resize(30)
    if visible:
        _show_tab("Новости")
func add_call(entry: String) -> void:
    calls.push_front(entry)
    if calls.size() > 20:
        calls.resize(20)
func add_message(entry: String) -> void:
    messages.push_front(entry)
    if messages.size() > 30:
        messages.resize(30)
func _show_tab(tab: String) -> void:
    title.text = "ВЕЛОРИЯ • "+tab.to_upper()
    var entries: Array = news if tab == "Новости" else calls if tab == "Звонки" else messages
    body.clear()
    for entry in entries:
        body.append_text("• "+str(entry)+"\n\n")
