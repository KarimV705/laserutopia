extends Node
## Sounds of the terminal (autoload Sfx). Every key on the screen clicks by
## itself; everything else calls Sfx.play(name) with a file name of audio/sfx.
## The sounds are made by tools/sounds/make_sounds.py.

const DIR := "res://audio/sfx/%s.wav"
const NAMES := ["key_down", "key_up", "open", "close", "type", "select", "place",
		"stamp", "paper", "printer", "beep", "hum", "turn", "glitch",
		"laser", "boom", "coin", "march"]
const SETTINGS := "user://settings.cfg"
const BUS := &"Sfx"
const VOICES := 8
const HUM_DB := -22.0

## 0..1, kept between launches.
var volume := 0.7:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		var bus := AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(bus, volume <= 0.0)

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _hum: AudioStreamPlayer


func _enter_tree():
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	for sound in NAMES:
		_streams[sound] = load(DIR % sound)
	for i in VOICES:
		_voices.append(_make_voice())
	_hum = _make_voice()
	_hum.volume_db = HUM_DB
	var loop: AudioStreamWAV = _streams["hum"].duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_hum.stream = loop

	var config := ConfigFile.new()
	config.load(SETTINGS)
	volume = config.get_value("sound", "sfx", volume)
	get_tree().node_added.connect(_on_node_added)


func play(sound: String):
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound]
	voice.play()


## The hum of the monitor. A browser lets it start only after the first tap.
func start_hum():
	if not _hum.playing:
		_hum.play()


func save_volume():
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("sound", "sfx", volume)
	config.save(SETTINGS)


func _make_voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = BUS
	add_child(voice)
	return voice


func _on_node_added(node: Node):
	if node is BaseButton:
		node.button_down.connect(play.bind("key_down"))
		node.button_up.connect(play.bind("key_up"))
