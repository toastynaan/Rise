extends Control
## The top left of the HUD: the Risen's face with his level, his health and
## his experience. Small extras appear only when they matter: the Aegis
## barrier, attribute points to spend, and Souls with the army's size.
##
## Attach to a full-screen Control in the HUD, named "Vitals". The controls
## are built in code. Exact numbers and the class are in the status window.

const _CORNER: Vector2 = Vector2(34.0, 30.0)
const _HEALTH_SIZE: Vector2 = Vector2(236.0, 14.0)
const _XP_SIZE: Vector2 = Vector2(180.0, 8.0)
const _BARRIER_SIZE: Vector2 = Vector2(208.0, 9.0)
## Below this share of health the bar beats like a heart.
const _LOW_HEALTH: float = 0.3
## Damage that jolts the portrait the most.
const _HARD_HIT: float = 25.0

var _player: PlayerController
var _army: ArmySim
var _portrait: HudPortrait = HudPortrait.new()
var _health_bar: HudBar = HudBar.new(UiKit.HEALTH, _HEALTH_SIZE)
var _xp_bar: HudBar = HudBar.new(UiKit.XP, _XP_SIZE)
var _barrier_bar: HudBar = HudBar.new(Schools.color_of(Schools.School.AEGIS), _BARRIER_SIZE)
var _points_text: Label
var _souls_text: Label
var _beat: float = 0.0


func _ready() -> void:
	_build()
	_connect.call_deferred()


func _process(delta: float) -> void:
	if _player == null:
		return
	_show_health(delta)
	var experience: Experience = _player.experience
	_xp_bar.value = float(experience.current_xp) / float(experience.get_needed_xp())
	_portrait.set_level(experience.level)
	if _barrier_bar.visible != _player.barrier.is_active():
		_barrier_bar.visible = not _barrier_bar.visible
		queue_redraw()
	_barrier_bar.value = _player.barrier.get_share()
	_points_text.visible = _player.stats.free_points > 0
	_points_text.text = "▲ %d  [Tab]" % _player.stats.free_points
	var souls: Souls = _player.souls
	_souls_text.visible = souls.is_in_use() and _army != null
	if _souls_text.visible:
		_souls_text.text = "Souls %d   Army %d" % [souls.current, _army.get_count()]


func _show_health(delta: float) -> void:
	var share: float = _player.health.get_ratio()
	_health_bar.value = share
	if share > _LOW_HEALTH or share <= 0.0:
		_beat = 0.0
		_set_alarm(0.0)
		return
	# Faster the closer he is to death.
	_beat += delta * lerpf(11.0, 6.0, share / _LOW_HEALTH)
	_set_alarm(maxf(sin(_beat), 0.0))


func _set_alarm(alarm: float) -> void:
	_health_bar.alarm = alarm
	_portrait.alarm = alarm


## One slab of ink behind the bars, so that they read on bright mist.
func _draw() -> void:
	var top: float = _health_bar.position.y - 7.0
	if _barrier_bar.visible:
		top = _barrier_bar.position.y - 7.0
	var bottom: float = _xp_bar.position.y + _XP_SIZE.y + 7.0
	var left: float = _CORNER.x + HudPortrait.RADIUS
	var right: float = _health_bar.position.x + _HEALTH_SIZE.x + 30.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(left, top), Vector2(right, top), Vector2(right - (bottom - top) * 0.7, bottom), Vector2(left, bottom)]), Color(UiKit.INK, UiKit.STRIP))


func _connect() -> void:
	_army = ArmySim.find(self)
	_player = PlayerController.find(self)
	if _player == null:
		return
	_portrait.show_body(_player.get_node("VisualRoot/Body") as RisenBody)
	_player.health.damaged.connect(func(amount: float) -> void: _portrait.jolt(amount / _HARD_HIT))
	_player.experience.leveled_up.connect(func(_level: int) -> void: _portrait.shine())


func _build() -> void:
	# The bars start behind the frame, so they seem to grow out of it.
	var middle: Vector2 = _CORNER + Vector2.ONE * HudPortrait.RADIUS
	var left: float = middle.x + HudPortrait.RADIUS - 6.0
	_barrier_bar.position = Vector2(left, middle.y - 27.0)
	_health_bar.position = Vector2(left, middle.y - 15.0)
	_health_bar.has_trail = true
	_xp_bar.position = Vector2(left, middle.y + 3.0)
	for bar: HudBar in [_barrier_bar, _health_bar, _xp_bar]:
		add_child(bar)
	_barrier_bar.visible = false
	_portrait.position = _CORNER
	add_child(_portrait)

	var row: HBoxContainer = HBoxContainer.new()
	row.position = Vector2(left + 18.0, middle.y + 19.0)
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_points_text = UiKit.outlined("", 16, UiKit.GOLD)
	row.add_child(_points_text)
	_souls_text = UiKit.outlined("", 16, Schools.color_of(Schools.School.NECROMANCY).lightened(0.35))
	row.add_child(_souls_text)
