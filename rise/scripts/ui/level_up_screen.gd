class_name LevelUpScreen
extends CanvasLayer
## The level-up screen: pauses the game and offers upgrade choices.
##
## Scene: scenes/ui/level_up_screen.tscn. It uses the player's Experience
## and Upgrades nodes, found through PlayerParts.
##
## Flow: the player levels up -> the game pauses and cards appear -> the
## player picks one -> the upgrade is applied and the game resumes. If the
## player gained several levels at once, the screen opens once per level.
##
## The cards ignore input for input_delay seconds after they appear. The
## screen opens in the middle of a fight, and without the delay a click or
## key press meant for the fight would pick a card.
##
## This node keeps running while the game is paused (Process Mode: Always).

@export var card_scene: PackedScene
@export var choice_count: int = 3
## Seconds the cards ignore input after the screen opens.
@export var input_delay: float = 0.5

var _upgrades: UpgradeManager
var _pending_level_ups: int = 0

@onready var _panel: Control = %Panel
@onready var _card_row: Container = %CardRow


func _ready() -> void:
	_panel.hide()
	_upgrades = PlayerParts.find_upgrades(get_tree())
	var experience: Experience = PlayerParts.find_experience(get_tree())
	if experience != null:
		experience.leveled_up.connect(_on_leveled_up)


func is_open() -> bool:
	return _panel.visible


func _on_leveled_up(_new_level: int) -> void:
	_pending_level_ups += 1
	if not is_open():
		_open()


func _open() -> void:
	var choices: Array[UpgradeDefinition] = _upgrades.get_choices(choice_count)
	if choices.is_empty():
		# Every upgrade is maxed out. There is nothing to offer.
		_pending_level_ups = 0
		return

	_clear_cards()
	for upgrade: UpgradeDefinition in choices:
		var card: UpgradeCard = card_scene.instantiate() as UpgradeCard
		_card_row.add_child(card)
		card.setup(upgrade, _upgrades.get_stacks(upgrade))
		card.chosen.connect(_on_card_chosen)

	_panel.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_set_cards_disabled(true)
	await get_tree().create_timer(input_delay).timeout
	if not is_open():
		return
	_set_cards_disabled(false)
	# Focus the first card so arrow keys and Enter also work.
	(_card_row.get_child(0) as Control).grab_focus()


func _on_card_chosen(upgrade: UpgradeDefinition) -> void:
	_upgrades.acquire(upgrade)
	_pending_level_ups -= 1
	if _pending_level_ups > 0:
		_open()
	else:
		_close()


func _close() -> void:
	_clear_cards()
	_panel.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_cards_disabled(disabled: bool) -> void:
	for card: Node in _card_row.get_children():
		(card as UpgradeCard).disabled = disabled


func _clear_cards() -> void:
	for card: Node in _card_row.get_children():
		_card_row.remove_child(card)
		card.queue_free()
