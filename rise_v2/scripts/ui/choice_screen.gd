class_name ChoiceScreen
extends CanvasLayer
## Shows a row of cards and waits for the player to pick one. Used for the
## first ability, level-up cards and class evolution.
##
## Attach to a CanvasLayer in the HUD, named "ChoiceScreen". The controls
## are built in code. The game is paused while it is open.
##
##   var index: int = await screen.ask("LEVEL 4", "Choose one.", options)
##
## Pick with the mouse or the number keys.

signal picked(index: int)

const GROUP: String = "choice_screen"
## Clicks are ignored for this long after opening, so a click meant for a
## skill does not pick a card by accident.
const _INPUT_DELAY: float = 0.35
const _CARD_SIZE: Vector2 = Vector2(340.0, 400.0)

var _is_open: bool = false
var _accepts_input: bool = false
var _option_count: int = 0
var _title: Label
var _subtitle: Label
var _cards: HBoxContainer


func _ready() -> void:
	add_to_group(GROUP)
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


## Opens the screen and returns the index of the option the player picks.
func ask(title: String, subtitle: String, options: Array[ChoiceOption]) -> int:
	_title.text = title
	_subtitle.text = subtitle
	_option_count = options.size()
	for child in _cards.get_children():
		child.queue_free()
	for index in options.size():
		_cards.add_child(_make_card(options[index], index))

	_is_open = true
	_accepts_input = false
	visible = true
	GamePause.push()
	_unlock_after_delay()
	var index: int = await picked
	visible = false
	_is_open = false
	GamePause.pop()
	return index


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open or not _accepts_input:
		return
	var number: int = UiKit.number_key_index(event)
	if number >= 0 and number < _option_count:
		_pick(number)


func _pick(index: int) -> void:
	if _is_open and _accepts_input:
		Sfx.play(&"ui_pick")
		picked.emit(index)


func _unlock_after_delay() -> void:
	await get_tree().create_timer(_INPUT_DELAY, true, false, true).timeout
	_accepts_input = true


func _build() -> void:
	add_child(UiKit.shade(0.72))
	var column: VBoxContainer = UiKit.centered_column()
	add_child(column)

	_title = UiKit.label("", 46, UiKit.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_subtitle = UiKit.label("", 20, UiKit.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_subtitle)

	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 26)
	column.add_child(_cards)


func _make_card(option: ChoiceOption, index: int) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = _CARD_SIZE
	card.add_theme_stylebox_override("normal", UiKit.box(UiKit.PANEL, option.frame, _get_border(option)))
	card.add_theme_stylebox_override("hover", UiKit.box(Color(0.12, 0.12, 0.17, 0.96), option.frame.lightened(0.3), _get_border(option) + 1))
	card.add_theme_stylebox_override("pressed", UiKit.box(Color(0.16, 0.16, 0.22, 0.96), option.frame.lightened(0.3), _get_border(option) + 1))
	card.pressed.connect(_pick.bind(index))

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)

	column.add_child(UiKit.label(option.tag, 15, _get_tag_color(option)))
	var title: Label = UiKit.label(option.title, 30)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var body: Label = UiKit.label(option.body, 18, UiKit.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	column.add_child(UiKit.label("[%d]" % (index + 1), 16, UiKit.MUTED))
	return card


## Rare cards get a thicker border in their rarity's colour.
func _get_border(option: ChoiceOption) -> int:
	if option.rarity == CardRarity.Tier.COMMON:
		return 2
	return 4


func _get_tag_color(option: ChoiceOption) -> Color:
	if option.rarity == CardRarity.Tier.COMMON:
		return option.color
	return CardRarity.COLORS[option.rarity]
