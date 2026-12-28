extends Control
## The health bars of the bosses the player is fighting.
##
## Attach to a full-screen Control in the HUD, named "BossBar". A boss
## announces itself with GameEvents.boss_awakened. Up to three living
## bosses are shown, newest first, so a party of adventurers gets a bar
## each. One with a title is one of the six: its bar is wide, and its name
## comes up in the middle of the screen. See BossCard.

const _MAX_ROWS: int = 3
const _SMALL: Vector2 = Vector2(440.0, 13.0)
const _WIDE: Vector2 = Vector2(760.0, 17.0)

var _bosses: Array[BigEnemy] = []
var _names: Array[Label] = []
var _bars: Array[HudBar] = []
var _column: VBoxContainer


func _ready() -> void:
	_build()
	GameEvents.boss_awakened.connect(_on_boss_awakened)


func _process(_delta: float) -> void:
	_bosses = _bosses.filter(is_instance_valid)
	for row in _MAX_ROWS:
		var is_used: bool = row < _bosses.size()
		_names[row].visible = is_used
		_bars[row].visible = is_used
		if is_used:
			var boss: BigEnemy = _bosses[_bosses.size() - 1 - row]
			_names[row].text = boss.display_name
			_bars[row].value = boss.health.get_ratio()
			_bars[row].custom_minimum_size = _SMALL
			if boss.title != "":
				_bars[row].custom_minimum_size = _WIDE


func _on_boss_awakened(enemy: BigEnemy) -> void:
	if enemy in _bosses:
		return
	_bosses.append(enemy)
	if enemy.title != "":
		BossCard.show_name(self, enemy)
		enemy.died.connect(_on_boss_died)


## Its body falls first. Then the word.
func _on_boss_died(enemy: BigEnemy) -> void:
	var boss_name: String = enemy.display_name
	await get_tree().create_timer(1.4).timeout
	BossCard.show_fall(self, boss_name)


func _build() -> void:
	_column = VBoxContainer.new()
	_column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_column.offset_top = 74.0
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	for row in _MAX_ROWS:
		var boss_name: Label = UiKit.outlined("", 19)
		boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_name.visible = false
		_column.add_child(boss_name)
		_names.append(boss_name)
		var bar: HudBar = HudBar.new(UiKit.DANGER, _SMALL)
		bar.has_trail = true
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.visible = false
		_column.add_child(bar)
		_bars.append(bar)
