extends Control
## The health bars of the bosses the player is fighting.
##
## Attach to a full-screen Control in the HUD, named "BossBar". A boss
## announces itself with GameEvents.boss_awakened. Up to three living
## bosses are shown, newest first, so a party of adventurers gets a bar
## each.

const _MAX_ROWS: int = 3

var _bosses: Array[BigEnemy] = []
var _names: Array[Label] = []
var _bars: Array[ProgressBar] = []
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


func _on_boss_awakened(enemy: BigEnemy) -> void:
	_bosses.append(enemy)


func _build() -> void:
	_column = VBoxContainer.new()
	_column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_column.offset_top = 112.0
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	for row in _MAX_ROWS:
		var boss_name: Label = UiKit.label("", 20, UiKit.GOLD)
		boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_name.visible = false
		_column.add_child(boss_name)
		_names.append(boss_name)
		var bar: ProgressBar = UiKit.bar(UiKit.HEALTH, Vector2(620.0, 14.0))
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.visible = false
		_column.add_child(bar)
		_bars.append(bar)
