extends Panel
## "Now playing" widget: plays every track found in res://audio/music in a loop.

const MUSIC_DIR := "res://audio/music"
const EXTENSIONS := ["ogg", "mp3", "wav"]

@onready var track_label: Label = %TrackLabel
@onready var play_button: Button = %PlayButton
@onready var prev_button: Button = %PrevButton
@onready var next_button: Button = %NextButton
@onready var volume_slider: HSlider = %VolumeSlider
@onready var player: AudioStreamPlayer = %Player

var tracks: Array[String] = []
var current := 0


func _ready():
	get_viewport().size_changed.connect(_arrange)
	_arrange()
	tracks = _find_tracks()
	play_button.pressed.connect(toggle_play)
	prev_button.pressed.connect(step.bind(-1))
	next_button.pressed.connect(step.bind(1))
	volume_slider.value_changed.connect(_on_volume_changed)
	player.finished.connect(step.bind(1))
	_on_volume_changed(volume_slider.value)

	var has_music := not tracks.is_empty()
	for button in [play_button, prev_button, next_button]:
		button.disabled = not has_music
	if has_music:
		_load(0)
	else:
		track_label.text = "нет записей"
		track_label.tooltip_text = "Положите музыку (.ogg, .mp3, .wav) в папку audio/music"


## Wide: a small window in the corner. Tall: a bar under the date.
func _arrange():
	var tall := ScreenLayout.is_tall(get_viewport_rect().size)
	if tall:
		ScreenLayout.put(self, [0, 12], [0, 52], [1, -12], [0, 130])
	else:
		ScreenLayout.put(self, [0, 16], [0, 16], [0, 316], [0, 132])
	ScreenLayout.put(track_label, [0, 12], [0, 39 if tall else 40], [0.5 if tall else 1.0, -4 if tall else -12], [0, 67 if tall else 68])
	ScreenLayout.put($Controls, [0.5 if tall else 0.0, 4 if tall else 12], [0, 39 if tall else 76], [1, -12], [0, 67 if tall else 104])


func _find_tracks() -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(MUSIC_DIR):
		return found
	for file in ResourceLoader.list_directory(MUSIC_DIR):
		if file.get_extension().to_lower() in EXTENSIONS:
			found.append(MUSIC_DIR.path_join(file))
	found.sort()
	return found


func _load(index: int):
	current = posmod(index, tracks.size())
	player.stream = load(tracks[current])
	track_label.text = tracks[current].get_file().get_basename().replace("_", " ")


func toggle_play():
	if tracks.is_empty():
		return
	if player.playing:
		player.stream_paused = not player.stream_paused
	else:
		player.play()
	_update_play_icon()


func step(direction: int):
	if tracks.is_empty():
		return
	_load(current + direction)
	player.play()
	_update_play_icon()


func _update_play_icon():
	play_button.text = "║" if player.playing and not player.stream_paused else "►"


func _on_volume_changed(value: float):
	player.volume_db = linear_to_db(maxf(value, 0.0001))
