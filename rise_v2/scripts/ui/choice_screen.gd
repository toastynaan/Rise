class_name ChoiceScreen
extends CanvasLayer
## Shows cards and waits for the player to pick one. Used for the first
## ability, level-up cards, ability forms and class evolution. More than four
## cards make two rows of smaller ones.
##
## Attach to a CanvasLayer in the HUD, named "ChoiceScreen". The controls
## are built in code. The game is paused while it is open.
##
##   var answer: ChoiceAnswer = await screen.ask("LEVEL 4", "Choose one.", options)
##
## Pick with the mouse or the number keys.
##
## Level-up cards can also be rerolled (R) or banished (B, then pick the
## card to remove). Pass how many of each the player has left to ask().
## Without them the two buttons stay hidden.

signal answered(answer: ChoiceAnswer)

const GROUP: String = "choice_screen"
## Clicks are ignored for this long after opening, so a click meant for a
## skill does not pick a card by accident.
const _INPUT_DELAY: float = 0.35
const _CARD_SIZE: Vector2 = Vector2(380.0, 440.0)
const _SMALL_CARD_SIZE: Vector2 = Vector2(340.0, 404.0)
const _MOST_IN_A_ROW: int = 4
## A card with more letters than this is written smaller.
const _LONG_TEXT: int = 320
const _BANISH_HINT: String = "Pick the card to banish. It will not be offered again this run.  [B] to cancel"

var _is_open: bool = false
var _accepts_input: bool = false
var _is_banishing: bool = false
var _option_count: int = 0
var _rerolls: int = 0
var _banishes: int = 0
var _subtitle_text: String = ""
var _title: Label
var _subtitle: Label
var _cards: GridContainer
var _reroll_button: Button
var _banish_button: Button


func _ready() -> void:
	add_to_group(GROUP)
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


## Opens the screen and returns what the player did. `rerolls` and
## `banishes` are how many of each the player may still use here.
func ask(title: String, subtitle: String, options: Array[ChoiceOption], rerolls: int = 0, banishes: int = 0) -> ChoiceAnswer:
	_title.text = title
	_subtitle_text = subtitle
	_option_count = options.size()
	_rerolls = rerolls
	_banishes = banishes
	_is_banishing = false
	for child in _cards.get_children():
		child.queue_free()
	_cards.columns = maxi(options.size(), 1)
	if options.size() > _MOST_IN_A_ROW:
		_cards.columns = ceili(options.size() * 0.5)
	for index in options.size():
		_cards.add_child(_make_card(options[index], index))
	_refresh_extras()

	_is_open = true
	_accepts_input = false
	visible = true
	GamePause.push()
	_unlock_after_delay()
	var answer: ChoiceAnswer = await answered
	visible = false
	_is_open = false
	GamePause.pop()
	return answer


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open or not _accepts_input:
		return
	var number: int = UiKit.number_key_index(event)
	if number >= 0 and number < _option_count:
		_pick(number)
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_R:
		_reroll()
	elif key.keycode == KEY_B:
		_toggle_banish()


func _pick(index: int) -> void:
	if not _is_open or not _accepts_input:
		return
	Sfx.play(&"ui_pick")
	if _is_banishing:
		answered.emit(ChoiceAnswer.make(ChoiceAnswer.Action.BANISH, index))
	else:
		answered.emit(ChoiceAnswer.pick(index))


func _reroll() -> void:
	if _is_open and _accepts_input and _rerolls > 0:
		Sfx.play(&"ui_pick")
		answered.emit(ChoiceAnswer.make(ChoiceAnswer.Action.REROLL, 0))


func _toggle_banish() -> void:
	if _is_open and _accepts_input and _banishes > 0:
		_is_banishing = not _is_banishing
		_refresh_extras()


func _refresh_extras() -> void:
	_reroll_button.visible = _rerolls > 0
	_reroll_button.text = "Reroll [R]  ·  %d left" % _rerolls
	_banish_button.visible = _banishes > 0
	_banish_button.text = "Banish [B]  ·  %d left" % _banishes
	_subtitle.text = _subtitle_text
	_subtitle.add_theme_color_override("font_color", UiKit.MUTED)
	if _is_banishing:
		_banish_button.text = "Cancel banish [B]"
		_subtitle.text = _BANISH_HINT
		_subtitle.add_theme_color_override("font_color", UiKit.DANGER)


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

	_cards = GridContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cards.add_theme_constant_override("h_separation", 22)
	_cards.add_theme_constant_override("v_separation", 18)
	column.add_child(_cards)

	var extras: HBoxContainer = HBoxContainer.new()
	extras.alignment = BoxContainer.ALIGNMENT_CENTER
	extras.add_theme_constant_override("separation", 26)
	column.add_child(extras)
	_reroll_button = UiKit.button("")
	# No keyboard focus, so Space or Enter can never press these by accident.
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.pressed.connect(_reroll)
	extras.add_child(_reroll_button)
	_banish_button = UiKit.button("")
	_banish_button.focus_mode = Control.FOCUS_NONE
	_banish_button.pressed.connect(_toggle_banish)
	extras.add_child(_banish_button)


func _make_card(option: ChoiceOption, index: int) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = _CARD_SIZE
	if _option_count > _MOST_IN_A_ROW:
		card.custom_minimum_size = _SMALL_CARD_SIZE
	card.add_theme_stylebox_override("normal", UiKit.box(UiKit.PANEL, option.frame, _get_border(option)))
	card.add_theme_stylebox_override("hover", UiKit.box(Color(0.12, 0.12, 0.17, 0.96), option.frame.lightened(0.3), _get_border(option) + 1))
	card.add_theme_stylebox_override("pressed", UiKit.box(Color(0.16, 0.16, 0.22, 0.96), option.frame.lightened(0.3), _get_border(option) + 1))
	card.pressed.connect(_pick.bind(index))

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)

	var is_small: bool = _option_count > _MOST_IN_A_ROW
	var tag: String = option.tag
	if is_small:
		tag = "[%d]   %s" % [index + 1, option.tag]
	column.add_child(UiKit.label(tag, 15, _get_tag_color(option)))
	var title: Label = UiKit.label(option.title, 30)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var body_size: int = 18
	if option.body.length() > _LONG_TEXT or is_small:
		body_size = 14
	var body: Label = UiKit.label(option.body, body_size, UiKit.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Text that is too long is cut off. It never leaves the card.
	body.clip_text = true
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	column.add_child(body)
	if not option.grades.is_empty():
		var grades: Label = UiKit.label(option.grades, 14, UiKit.GOLD)
		grades.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(grades)
	if not is_small:
		column.add_child(UiKit.label("[%d]" % (index + 1), 16, UiKit.MUTED))
	return card


## Tier-ups, Fusions and classes get a thicker border.
func _get_border(option: ChoiceOption) -> int:
	if option.is_special:
		return 4
	return 2


func _get_tag_color(option: ChoiceOption) -> Color:
	if option.is_special:
		return option.frame
	return option.color
