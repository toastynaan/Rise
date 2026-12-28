class_name ChoiceScreen
extends CanvasLayer
## Shows cards and waits for the player to pick one. Used for the first
## ability, level-up cards, ability forms and class evolution. More than four
## cards make two rows of smaller ones.
##
## Attach to a CanvasLayer in the HUD, named "ChoiceScreen". The controls
## are built in code. A card is a ChoiceCard. The game is paused while it is
## open.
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
## Seconds between one card sliding in and the next.
const _STAGGER: float = 0.05
const _MOST_IN_A_ROW: int = 4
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
		var card: ChoiceCard = ChoiceCard.new(options[index], index, options.size() > _MOST_IN_A_ROW)
		card.pressed.connect(_pick.bind(index))
		_cards.add_child(card)
		card.arrive(index * _STAGGER)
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
	for card: ChoiceCard in _cards.get_children():
		card.light = UiKit.GOLD
		if _is_banishing:
			card.light = UiKit.DANGER


func _unlock_after_delay() -> void:
	await get_tree().create_timer(_INPUT_DELAY, true, false, true).timeout
	_accepts_input = true


func _build() -> void:
	add_child(UiKit.shade(0.72))
	var column: VBoxContainer = UiKit.centered_column()
	add_child(column)

	_title = UiKit.label("", 50)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	column.add_child(UiOrnament.new())
	_subtitle = UiKit.label("", 20, UiKit.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Room for a card to rise without touching the line.
	_subtitle.custom_minimum_size = Vector2(0.0, 44.0)
	column.add_child(_subtitle)

	_cards = GridContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cards.add_theme_constant_override("h_separation", 30)
	_cards.add_theme_constant_override("v_separation", 40)
	column.add_child(_cards)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 18.0)
	column.add_child(gap)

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
