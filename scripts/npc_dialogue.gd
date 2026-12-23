extends Node3D
const MODEL_LOADER := preload("res://scripts/asset_model_loader.gd")
@export var npc_name := "Илья Соколов"
@export var role := "Прохожий"
@export var show_body := true
var lines: Dictionary = {}
var speech_label: Label3D
var name_label: Label3D
var speech_clock := 0.0
var greeted := false
var player_ref: Node3D
const LINES := {
"Бандит":{
"greeting":["Чего уставился? Иди своей дорогой.","Не ищешь неприятностей? Тогда проходи.","У меня сегодня день не задался. Не проверяй."],
"approach":["Эй, дистанцию держи.","Ты ко мне? Смотри, не ошибись адресом.","Ещё шаг — и разговор будет другим."],
"identity":["Президентское удостоверение? Ха, бумажкой меня не напугаешь.","Ого, важная персона. А охрана где?","Покажи поближе... Хотя нет, мне всё равно."],
"decree":["Опять ваши указы. На улице от них не теплее.","Слышал про новый указ. Посмотрим, кто его исполнит.","Власть меняет бумаги, а район живёт по-своему."],
"attack":["Ты сам напросился!","Ну всё, разговор окончен!","Думал, я просто так стоять буду?"],
"combat":["За ним! Не дай уйти!","Слева обходи!","Прижми его к стене!"]},
"ППС":{
"greeting":["Добрый день. Обстановка спокойная, пока без происшествий.","Гражданин, проходите, не задерживайтесь.","На службе. Если нужна помощь — обращайтесь."],
"approach":["Гражданин, остановитесь на секунду.","Вы что-то хотели уточнить?","Прошу не мешать проходу, здесь служебная зона."],
"identity":["Так точно, господин Президент. Разрешите доложить обстановку.","Удостоверение проверено. Проход свободен.","Принято. Организую беспрепятственный проход."],
"decree":["Указ получен, доведём до личного состава.","Порядок распоряжения понятен. Приступаем.","Будет исполнено в рамках закона."],
"attack":["Нападение! Всем сохранять дистанцию!","Прекратить сопротивление!","Вызвать подкрепление, немедленно!"],
"combat":["Сектор чистый, двигаемся дальше.","Нужна помощь на перекрёстке!","Контролирую проход, не приближаться!"]},
"Сотрудник учреждения":{
"greeting":["Добрый день. Приём граждан сегодня по расписанию.","Рад вас видеть. Чем могу помочь?","Документы подготовлены, ожидаем распоряжений."],
"approach":["Вы по вопросу работы учреждения?","Одну минуту, сейчас освобожу проход.","Если это срочно, я готов выслушать."],
"identity":["Господин Президент, разрешите доложить о текущих задачах.","Удостоверение принято. Мы готовы исполнить поручение.","Для нас честь принять вас. Чем могу быть полезен?"],
"decree":["Указ уже поступил в канцелярию, начинаем исполнение.","Новые правила доведём до каждого отдела.","Надеюсь, финансирование дойдёт до людей, а не потеряется в отчётах."],
"attack":["Охрана! Здесь нападение!","Помогите, вызовите полицию!","Отойдите! Я вызываю помощь!"],
"combat":["Я не боец, укройтесь за стеной!","Полиция уже должна быть в пути!","Не подходите, здесь опасно!"]},
"Телохранитель":{
"greeting":["Периметр под контролем, сэр.","Маршрут свободен. Готов сопровождать.","Докладываю: угроз рядом не обнаружено."],
"approach":["Сэр, прошу держаться ближе к охраняемой зоне.","Проверяю сектор. Одну минуту.","Не подходите к Президенту без согласования."],
"identity":["Удостоверение подтверждено. Пропускаю.","Личность установлена, сэр. Периметр открыт.","Принято. Перехожу на сопровождение."],
"decree":["Распоряжение принято. Охрану перестроим.","Новые условия безопасности учтены.","Обеспечим исполнение без лишнего шума."],
"attack":["Угроза Президенту! Закрыть его!","Контакт справа! Увести Президента!","Лечь! Я прикрываю!"],
"combat":["Сектор два, держать позицию!","Не покидать укрытие!","Угроза нейтрализована, проверяю периметр!"]},
"Прохожий":{
"greeting":["Хорошего дня. Надеюсь, сегодня в городе будет спокойно.","Опять перекрыли улицу? Ладно, обойду.","Здравствуйте. Погода сегодня хоть радует."],
"approach":["Простите, вы меня спрашивали?","Я просто иду домой, никаких проблем.","Осторожнее, тут дорога неровная."],
"identity":["Вот это да... Президент лично? Не ожидал встретить вас здесь.","Удостоверение настоящее? Тогда прошу прощения.","Передайте, пожалуйста, что людям нужны нормальные дороги."],
"decree":["Слышал про новый указ. Посмотрим, станет ли легче жить.","Если это поможет району — я только за.","Главное, чтобы обещания не остались на бумаге."],
"attack":["Караул! Здесь драка!","Помогите, вызовите полицию!","Я не хочу в это вмешиваться!"],
"combat":["Все в сторону!","Там опасно, уходите!","Полиция, скорее сюда!"]}
}
func _ready() -> void:
    add_to_group("dialogue_npcs")
    add_to_group("dialogue_npcs")
    lines = LINES.get(role,LINES["Прохожий"])
    if show_body:
        var token := "civilian"
        match role:
            "ППС": token = "police_officer"
            "Бандит": token = "bandit"
            "Телохранитель": token = "bodyguard"
        var model := MODEL_LOADER.instantiate_model("characters",[token])
        if model != null:
            model.name = "Imported_"+role
            model.scale = Vector3.ONE * 0.95
            add_child(model)
            MODEL_LOADER.play_first_animation(model)
        else:
            var mesh_instance := MeshInstance3D.new()
            var capsule := CapsuleMesh.new()
            capsule.radius = 0.34
            capsule.height = 1.65
            mesh_instance.mesh = capsule
            mesh_instance.position.y = 0.83
            var material := StandardMaterial3D.new()
            material.albedo_color = _role_color()
            mesh_instance.material_override = material
            add_child(mesh_instance)
        var hit_area := Area3D.new()
        hit_area.name = "NPC_HitArea"
        var hit_shape_node := CollisionShape3D.new()
        var hit_shape := CapsuleShape3D.new()
        hit_shape.radius = 0.36
        hit_shape.height = 1.7
        hit_shape_node.shape = hit_shape
        hit_shape_node.position.y = 0.83
        hit_area.add_child(hit_shape_node)
        add_child(hit_area)
    name_label = Label3D.new()
    name_label.text = npc_name+" • "+role
    name_label.position.y = 2.0
    name_label.font_size = 24
    name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(name_label)
    speech_label = Label3D.new()
    speech_label.position.y = 2.45
    speech_label.font_size = 22
    speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech_label.modulate = Color(1,0.95,0.8)
    speech_label.visible = false
    add_child(speech_label)
    player_ref = get_tree().get_first_node_in_group("player") as Node3D
func _process(delta: float) -> void:
    if speech_clock > 0.0:
        speech_clock -= delta
        if speech_clock <= 0.0 and is_instance_valid(speech_label):
            speech_label.visible = false
    if not greeted and is_instance_valid(player_ref) and global_position.distance_to(player_ref.global_position) < 6.0:
        greeted = true
        speak("approach")
func _role_color() -> Color:
    match role:
        "Бандит": return Color(0.35,0.12,0.1)
        "ППС": return Color(0.08,0.18,0.36)
        "Сотрудник учреждения": return Color(0.25,0.32,0.38)
        "Телохранитель": return Color(0.08,0.1,0.14)
        _: return Color(0.32,0.29,0.24)
func speak(context: String) -> String:
    var options: Array = lines.get(context,lines.get("greeting",["Слушаю вас."]))
    var phrase := str(options[randi_range(0,options.size()-1)])
    if is_instance_valid(speech_label):
        speech_label.text = phrase
        speech_label.visible = true
        speech_clock = 4.5
    return phrase
func interact() -> String:
    return speak("greeting")
func present_identity() -> String:
    match role:
        "ППС":
            return "Проверка удостоверения завершена. "+speak("identity")
        "Сотрудник учреждения":
            return "Сотрудник признаёт президентские полномочия. "+speak("identity")
        "Бандит":
            return "Бандит замечает удостоверение, но не гарантирует подчинение. "+speak("identity")
        "Телохранитель":
            return "Личность подтверждена, протокол охраны активен. "+speak("identity")
        _:
            return "Гражданин узнаёт Президента. "+speak("identity")
func react_to_decree(decree_name: String) -> String:
    var phrase := speak("decree")
    return phrase
func react_to_attack() -> String:
    return speak("attack")
func combat_line() -> String:
    return speak("combat")

func take_damage(amount: float) -> void:
    react_to_attack()
    combat_line()
