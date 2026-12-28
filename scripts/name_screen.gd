class_name NameScreen
extends ColorRect
## The terminal asks who sits down at it. A Roman name is put together like a
## decree, from three words: press one or drag it into its field.

signal chosen

const GIVEN := ["Гай", "Марк", "Луций", "Публий", "Квинт", "Тит",
		"Тиберий", "Гней", "Авл", "Децим", "Секст", "Сервий"]
const FAMILY := ["Юлий", "Клавдий", "Корнелий", "Эмилий", "Фабий", "Валерий",
		"Антоний", "Помпей", "Ульпий", "Элий", "Флавий", "Аврелий"]
## Nicknames and titles of honour with their meaning.
const NICKNAME := {
	"Цезарь": "густоволосый",
	"Калигула": "сапожок",
	"Август": "возвеличенный богами",
	"Африканский": "победитель Африки",
	"Максим": "величайший",
	"Феликс": "счастливый",
	"Катон": "проницательный",
	"Цицерон": "горошина",
	"Красс": "толстый",
	"Брут": "тугодум",
	"Назон": "носатый",
	"Страбон": "косоглазый",
}
const KINDS := ["given", "family", "nickname"]
const CAPTIONS := ["Личное имя", "Родовое имя", "Прозвище"]
const WIDE := 860.0

var _slots: Array[DecreeSlot] = []
var _grids: Array[GridContainer] = []
var _blocks: Array[DecreeBlock] = []
var _page := VBoxContainer.new()
var _name := Label.new()
var _meaning := Label.new()
var _confirm := Button.new()


func _ready():
	color = UiStyle.INK
	theme = preload("res://ui/roman_theme.tres")
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.add_theme_constant_override("separation", 10)
	add_child(_page)

	var intro := Label.new()
	intro.text = ("Терминал вас не узнаёт. Как вас зовут, Цезарь?" if GameState.caesar_name.is_empty()
			else "Новое правление. Как вас зовут, Цезарь?") + ("\nСоберите имя: нажмите слова или перетащите в поля.")
	intro.theme_type_variation = "DosText"
	_page.add_child(intro)
	_name.theme_type_variation = "DosName"
	_name.custom_minimum_size.y = 40
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page.add_child(_name)
	_meaning.theme_type_variation = "DosText"
	_page.add_child(_meaning)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	_page.add_child(columns)
	var words := [GIVEN, FAMILY, NICKNAME.keys()]
	for i in 3:
		columns.add_child(_make_column(i, words[i]))

	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 12)
	_page.add_child(keys)
	var lot := _make_key("Бросить жребий")
	lot.pressed.connect(_cast_lots)
	keys.add_child(lot)
	_confirm = _make_key("Вступить в должность")
	_confirm.pressed.connect(_on_confirmed)
	keys.add_child(_confirm)

	# Somebody who comes back finds the old name in the fields.
	var known := GameState.caesar_name.split(" ")
	if known.size() == 3:
		for i in 3:
			if known[i] in words[i]:
				_put(i, known[i])
	get_viewport().size_changed.connect(_arrange)
	_arrange()
	_update()


func _make_column(index: int, words: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	var slot := DecreeSlot.new()
	slot.accepts = KINDS[index]
	slot.caption = CAPTIONS[index]
	slot.style = "DosSlot"
	slot.changed.connect(_update)
	column.add_child(slot)
	slot.custom_minimum_size = Vector2(0, 48)
	_slots.append(slot)
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	_grids.append(grid)
	for word in words:
		var block := DecreeBlock.create(KINDS[index], word)
		block.picked.connect(func(data): _slots[index].set_block(data))
		grid.add_child(block)
		_blocks.append(block)
	return column


func _make_key(text: String) -> Button:
	var key := Button.new()
	key.text = text
	key.theme_type_variation = "DosButton"
	key.focus_mode = FOCUS_NONE
	key.custom_minimum_size.y = 48
	key.size_flags_horizontal = SIZE_EXPAND_FILL
	return key


## Wide: two names in a row of a column. Tall: one under another.
func _arrange():
	var screen := get_viewport_rect().size
	var tall := ScreenLayout.is_tall(screen)
	_page.position = Vector2(UiStyle.SPACE_XL, UiStyle.SPACE_XL)
	for grid in _grids:
		grid.columns = 1 if tall else 2
	for block in _blocks:
		block.custom_minimum_size = Vector2(0, 37 if tall else 40)
	_page.size = Vector2(minf(screen.x - UiStyle.SPACE_XL * 2, WIDE), 0)
	_update()


func _put(index: int, word: String):
	_slots[index].set_block({"kind": KINDS[index], "text": word})


func _cast_lots():
	_put(0, GIVEN.pick_random())
	_put(1, FAMILY.pick_random())
	_put(2, NICKNAME.keys().pick_random())


func _words() -> PackedStringArray:
	var words := PackedStringArray()
	for slot in _slots:
		words.append("…" if slot.is_empty() else slot.block_data["text"])
	return words


func _update():
	var words := _words()
	_name.text = " ".join(words)
	var fits := _name.text.length() * UiStyle.TEXT_BIG / 2.0 <= _page.size.x
	_name.add_theme_font_size_override("font_size", UiStyle.TEXT_BIG if fits else UiStyle.TEXT)
	_meaning.text = "> Прозвище значит «%s»" % NICKNAME[words[2]] if NICKNAME.has(words[2]) else "> Прозвище дают за дела или за внешность"
	_confirm.disabled = "…" in words
	# The words in use stand back in their columns.
	for block in _blocks:
		block.modulate.a = 0.45 if block.text in words else 1.0


func _on_confirmed():
	GameState.set_caesar_name(" ".join(_words()))
	Sfx.play("stamp")
	chosen.emit()
