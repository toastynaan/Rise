extends Control
## The health bar of the boss the player is fighting.
##
## Attach to a full-screen Control in the HUD, named "BossBar". A boss
## announces itself with GameEvents.boss_awakened. The newest one that is
## still alive is shown.

var _bosses: Array[BigEnemy] = []
var _name: Label
var _bar: ProgressBar
var _column: VBoxContainer


func _ready() -> void:
	_build()
	GameEvents.boss_awakened.connect(_on_boss_awakened)


func _process(_delta: float) -> void:
	while not _bosses.is_empty() and not is_instance_valid(_bosses.back()):
		_bosses.pop_back()
	_column.visible = not _bosses.is_empty()
	if _bosses.is_empty():
		return
	var boss: BigEnemy = _bosses.back()
	_name.text = boss.display_name
	_bar.value = boss.health.get_ratio()


func _on_boss_awakened(enemy: BigEnemy) -> void:
	_bosses.append(enemy)


func _build() -> void:
	_column = VBoxContainer.new()
	_column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_column.offset_top = 112.0
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.visible = false
	add_child(_column)
	_name = UiKit.label("", 20, UiKit.GOLD)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_name)
	_bar = UiKit.bar(UiKit.HEALTH, Vector2(620.0, 14.0))
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_bar)
