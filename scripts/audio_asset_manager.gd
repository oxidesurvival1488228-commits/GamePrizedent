extends Node
const FILES := {"step_walk":"res://assets/audio/footstep00.ogg","step_run":"res://assets/audio/footstep06.ogg","gunshot":"res://assets/audio/gunshot.ogg","reload":"res://assets/audio/metalClick.ogg","siren":"res://assets/audio/siren.ogg","rain":"res://assets/audio/rain_loop.ogg","ambient":"res://assets/audio/city_ambient.ogg","ui":"res://assets/audio/click_001.ogg","stamp":"res://assets/audio/bookPlace1.ogg","door":"res://assets/audio/doorOpen_1.ogg"}
var players: Dictionary = {}
func _ready() -> void:
    add_to_group("game_audio")
    for key in FILES:
        var p := AudioStreamPlayer.new()
        p.name = "Audio_"+key
        add_child(p)
        players[key] = p
        var path: String = FILES[key]
        if ResourceLoader.exists(path):
            p.stream = load(path)
            if key in ["rain","ambient","siren"]:
                p.finished.connect(_on_loop_finished.bind(p))
    if players.ambient.stream != null:
        players.ambient.volume_db = -22.0
        players.ambient.play()
func play_sfx(key: String) -> void:
    if players.has(key) and players[key].stream != null:
        (players[key] as AudioStreamPlayer).play()
func set_rain(enabled: bool) -> void:
    if not players.has("rain") or players.rain.stream == null:
        return
    if enabled and not players.rain.playing:
        players.rain.volume_db = -9.0
        players.rain.play()
    elif not enabled:
        players.rain.stop()
func set_siren(enabled: bool) -> void:
    if enabled:
        play_sfx("siren")
    elif players.has("siren"):
        players.siren.stop()

func _on_loop_finished(player: AudioStreamPlayer) -> void:
    if is_instance_valid(player) and player.stream != null and not player.playing:
        player.play()
