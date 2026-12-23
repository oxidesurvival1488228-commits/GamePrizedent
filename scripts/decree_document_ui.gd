extends Control
signal signed(document_data: Dictionary)
signal closed
const BRAND := "STATE OF LOVE"
const OFFICE := "OFFICE OF THE PRESIDENT"
const COUNTRY := "Республика Велория"
const PRESIDENT_NAME := "Александр Воронцов"
const PRESIDENT_TITLE := "Президент Республики Велория"
const CITY_DEFAULT := "Новоград"
const DATE_DEFAULT := "23 декабря 2026 года"
const BORDER := Color(0.35,0.07,0.12)
# TODO assets: assets/ui/decree_crest.svg, decree_seal.svg, decree_signature.png, decree_building.svg. Current art is procedural.
var document_data: Dictionary = {}
var seal_applied := false
var already_signed := false
var seal_node: Control
var signature_node: Label
var status_label: Label
var clauses_label: RichTextLabel
var paper: PanelContainer
func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build()
    _populate()
func setup(data: Dictionary) -> void:
    document_data = data.duplicate(true)
    if is_node_ready():
        _populate()
func _build() -> void:
    var dim := ColorRect.new()
    dim.color = Color(0,0,0,0.78)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var outer := VBoxContainer.new()
    outer.custom_minimum_size = Vector2(500,665)
    outer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    center.add_child(outer)
    paper = PanelContainer.new()
    paper.custom_minimum_size = Vector2(440,622)
    paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
    paper.add_theme_stylebox_override("panel",_paper_style())
    outer.add_child(paper)
    var frame := MarginContainer.new()
    frame.add_theme_constant_override("margin_left",25)
    frame.add_theme_constant_override("margin_right",25)
    frame.add_theme_constant_override("margin_top",20)
    frame.add_theme_constant_override("margin_bottom",16)
    paper.add_child(frame)
    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation",7)
    frame.add_child(page)
    var crest := _emblem()
    crest.custom_minimum_size = Vector2(82,82)
    page.add_child(crest)
    var brand := _center_label(BRAND,19,true)
    page.add_child(brand)
    page.add_child(_center_label(OFFICE,12,true))
    var number_label := _center_label("Executive Order № —",14,true)
    number_label.name = "NumberLabel"
    page.add_child(number_label)
    page.add_child(_center_label("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━",10,false))
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(scroll)
    var text_col := VBoxContainer.new()
    text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(text_col)
    var title := Label.new()
    title.name = "DocumentTitle"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.add_theme_font_size_override("font_size",18)
    title.add_theme_color_override("font_color",BORDER)
    text_col.add_child(title)
    var preamble := RichTextLabel.new()
    preamble.name = "Preamble"
    preamble.bbcode_enabled = true
    preamble.fit_content = true
    preamble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text_col.add_child(preamble)
    clauses_label = RichTextLabel.new()
    clauses_label.bbcode_enabled = true
    clauses_label.fit_content = true
    clauses_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text_col.add_child(clauses_label)
    var footer_text := _center_label("В УДОСТОВЕРЕНИЕ ЧЕГО настоящий указ подписан и скреплён государственной печатью.",11,true)
    page.add_child(footer_text)
    var city_date := _center_label("",11,false)
    city_date.name = "CityDate"
    page.add_child(city_date)
    var signature_row := HBoxContainer.new()
    page.add_child(signature_row)
    var seal_wrap := CenterContainer.new()
    seal_wrap.custom_minimum_size = Vector2(115,100)
    signature_row.add_child(seal_wrap)
    seal_node = _seal()
    seal_node.custom_minimum_size = Vector2(86,86)
    seal_node.modulate.a = 0.25
    seal_wrap.add_child(seal_node)
    var sign_col := VBoxContainer.new()
    sign_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    signature_row.add_child(sign_col)
    signature_node = Label.new()
    signature_node.text = "________________________"
    signature_node.modulate.a = 0.15
    signature_node.add_theme_font_size_override("font_size",22)
    sign_col.add_child(signature_node)
    sign_col.add_child(_label(PRESIDENT_TITLE,10))
    sign_col.add_child(_label(PRESIDENT_NAME,12))
    var building := _building_mark()
    building.custom_minimum_size = Vector2(180,35)
    page.add_child(building)
    page.add_child(_center_label(BRAND,10,true))
    status_label = _center_label("ПРОЕКТ ДОКУМЕНТА — НЕ ПОДПИСАН",10,true)
    page.add_child(status_label)
    var controls := HBoxContainer.new()
    controls.alignment = BoxContainer.ALIGNMENT_CENTER
    outer.add_child(controls)
    var sign_button := Button.new()
    sign_button.text = "ПОДПИСАТЬ"
    sign_button.pressed.connect(_play_ui_click)
    sign_button.pressed.connect(_sign)
    controls.add_child(sign_button)
    var stamp_button := Button.new()
    stamp_button.text = "ПОСТАВИТЬ ПЕЧАТЬ"
    stamp_button.pressed.connect(_play_ui_click)
    stamp_button.pressed.connect(_stamp)
    controls.add_child(stamp_button)
    var close_button := Button.new()
    close_button.text = "ЗАКРЫТЬ"
    close_button.pressed.connect(_play_ui_click)
    close_button.pressed.connect(func(): closed.emit(); queue_free())
    controls.add_child(close_button)
func _populate() -> void:
    if not is_node_ready():
        return
    var number := int(document_data.get("number",1))
    var title := str(document_data.get("title","Без названия"))
    var goal := str(document_data.get("preamble_goal","обеспечение устойчивой работы государственных институтов"))
    var title_label := get_node("CenterContainer/VBoxContainer/PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/VBoxContainer/DocumentTitle") as Label
    title_label.text = title.to_upper()
    var preamble_label := get_node("CenterContainer/VBoxContainer/PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/VBoxContainer/Preamble") as RichTextLabel
    preamble_label.text = "Я, действующий %s, %s, руководствуясь полномочиями, установленными законодательством Республики Велория, с целью %s, постановляю:" % [PRESIDENT_TITLE,str(document_data.get("signer_name",PRESIDENT_NAME)),goal]
    var clauses: Array = document_data.get("clauses",[])
    var lines := ""
    for i in range(clauses.size()):
        lines += "[b]%d.[/b] %s\n\n" % [i+1,str(clauses[i])]
    lines += "[b]%d.[/b] Настоящий указ вступает в силу со дня подписания, если отдельным пунктом не установлен иной срок.\n\n" % [clauses.size()+1]
    lines += "Эффект рейтинга: %+d. Изменение порядка: %+d." % [int(document_data.get("rating_effect",0)),int(document_data.get("order_effect",0))]
    clauses_label.text = lines
    var number_label := get_node("CenterContainer/VBoxContainer/PanelContainer/MarginContainer/VBoxContainer/NumberLabel") as Label
    number_label.text = "Executive Order № %03d" % number
    var city_date_label := get_node("CenterContainer/VBoxContainer/PanelContainer/MarginContainer/VBoxContainer/CityDate") as Label
    city_date_label.text = "%s, %s" % [str(document_data.get("city",CITY_DEFAULT)),str(document_data.get("date",DATE_DEFAULT))]
func _sign() -> void:
    if already_signed:
        return
    if not seal_applied:
        _stamp()
    already_signed = true
    status_label.text = "ПОДПИСАНО • ГОСУДАРСТВЕННАЯ ПЕЧАТЬ ПОСТАВЛЕНА"
    signature_node.text = "✒  "+str(document_data.get("signer_name",PRESIDENT_NAME))
    var tween := create_tween()
    tween.tween_property(seal_node,"modulate:a",1.0,0.25)
    tween.parallel().tween_property(signature_node,"modulate:a",1.0,0.35)
    signed.emit(document_data)
func _stamp() -> void:
    if seal_applied:
        return
    seal_applied = true
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("play_sfx"):
        audio.call("play_sfx","stamp")
    var tween := create_tween()
    tween.tween_property(seal_node,"modulate:a",1.0,0.35)
    tween.tween_property(seal_node,"scale",Vector2.ONE*1.12,0.12)
    tween.tween_property(seal_node,"scale",Vector2.ONE,0.12)
func _paper_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(0.97,0.955,0.91)
    s.border_color = BORDER
    s.set_border_width_all(3)
    s.content_margin_left = 4
    s.content_margin_right = 4
    s.content_margin_top = 4
    s.content_margin_bottom = 4
    return s
func _center_label(value: String,size: int,bold: bool) -> Label:
    var l := _label(value,size)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if bold:
        l.add_theme_color_override("font_color",BORDER)
    return l
func _label(value: String,size: int) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_color",Color(0.12,0.1,0.09))
    return l
func _emblem() -> Control:
    var c := Control.new()
    c.draw.connect(func():
        var center := c.size/2.0
        c.draw_circle(center,38,Color(0.95,0.92,0.84))
        c.draw_arc(center,37,0,TAU,64,BORDER,2.0)
        c.draw_string(ThemeDB.fallback_font,center+Vector2(-24,4),"1907",HORIZONTAL_ALIGNMENT_LEFT,48,10,BORDER)
        c.draw_string(ThemeDB.fallback_font,center+Vector2(-25,-14),"♥",HORIZONTAL_ALIGNMENT_LEFT,50,20,BORDER)
        c.draw_line(center+Vector2(-27,13),center+Vector2(29,-10),BORDER,2.0)
        c.draw_line(center+Vector2(29,-10),center+Vector2(20,-11),BORDER,2.0)
        c.draw_line(center+Vector2(29,-10),center+Vector2(26,-1),BORDER,2.0)
    )
    return c
func _seal() -> Control:
    var c := Control.new()
    c.draw.connect(func():
        c.draw_circle(c.size/2,39,Color(0.72,0.54,0.2))
        c.draw_arc(c.size/2,38,0,TAU,48,Color(0.35,0.22,0.07),2.0)
        c.draw_string(ThemeDB.fallback_font,c.size/2+Vector2(-19,4),"SEAL",HORIZONTAL_ALIGNMENT_LEFT,42,11,Color(0.25,0.12,0.04))
    )
    return c
func _building_mark() -> Control:
    var c := Control.new()
    c.draw.connect(func():
        var w := c.size.x
        c.draw_rect(Rect2(Vector2(w*0.25,8),Vector2(w*0.5,23)),Color(0.35,0.32,0.28))
        c.draw_colored_polygon(PackedVector2Array([Vector2(w*0.2,9),Vector2(w*0.5,0),Vector2(w*0.8,9)]),Color(0.35,0.32,0.28))
        for i in range(5):
            c.draw_rect(Rect2(Vector2(w*0.31+i*w*0.09,14),Vector2(4,17)),Color(0.94,0.91,0.84))
    )
    return c

func _play_ui_click() -> void:
    var audio := get_tree().get_first_node_in_group("game_audio")
    if audio != null and audio.has_method("play_sfx"):
        audio.call("play_sfx","ui")
