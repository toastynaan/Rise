extends Control
## The top-left of the HUD: health, experience, level, class, a marker
## when there are attribute points to spend, and the Soul and army counts
## once the player uses Necromancy.
##
## Attach to a full-screen Control in the HUD, named "Vitals". The controls
## are built in code.

var _player: PlayerController
var _health_bar: ProgressBar
var _health_text: Label
## Only shown while the player has an Aegis barrier.
var _barrier_bar: ProgressBar
var _xp_bar: ProgressBar
var _level_text: Label
var _points_text: Label
var _souls_text: Label
var _army: ArmySim


func _ready() -> void:
	_build()
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _player == null:
		return
	var health: HealthComponent = _player.health
	_health_bar.value = health.get_ratio()
	_health_text.text = "%d / %d" % [ceili(health.get_current_health()), roundi(health.max_health)]
	_barrier_bar.visible = _player.barrier.is_active()
	_barrier_bar.value = _player.barrier.get_share()
	var experience: Experience = _player.experience
	_xp_bar.value = float(experience.current_xp) / float(experience.get_needed_xp())
	_level_text.text = "Level %d  ·  %s" % [experience.level, _player.classes.get_display_name()]
	var free_points: int = _player.stats.free_points
	_points_text.visible = free_points > 0
	_points_text.text = "▲ Attribute points to spend: %d  [Tab]" % free_points
	var souls: Souls = _player.souls
	_souls_text.visible = souls.is_in_use()
	if _souls_text.visible and _army != null:
		_souls_text.text = "Souls %d / %d   ·   Army %d" % [souls.current, souls.capacity, _army.get_count()]


func _connect() -> void:
	_player = PlayerController.find(self)
	_army = ArmySim.find(self)


func _build() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(28.0, 24.0)
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	_health_bar = UiKit.bar(UiKit.HEALTH, Vector2(340.0, 24.0))
	column.add_child(_health_bar)
	_health_text = UiKit.label("", 15)
	_health_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_health_bar.add_child(_health_text)

	_barrier_bar = UiKit.bar(Schools.color_of(Schools.School.AEGIS), Vector2(340.0, 9.0))
	_barrier_bar.visible = false
	column.add_child(_barrier_bar)
	_xp_bar = UiKit.bar(UiKit.XP, Vector2(340.0, 9.0))
	column.add_child(_xp_bar)
	_level_text = UiKit.label("", 19)
	column.add_child(_level_text)
	_points_text = UiKit.label("", 17, UiKit.GOLD)
	column.add_child(_points_text)
	_souls_text = UiKit.label("", 17, Schools.color_of(Schools.School.NECROMANCY))
	_souls_text.visible = false
	column.add_child(_souls_text)
