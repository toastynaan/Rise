extends CanvasLayer
## The end-of-run screen: how the run ended and what the build was.
##
## Attach to a CanvasLayer in the HUD, named "EndScreen". It opens when
## the RunDirector reports that the run has ended.
##
## When the floor falls in, the screen goes white first, then shows the result.
## When the player is killed, it waits until he has fallen.

const _TITLES: Array[String] = ["YOU TOOK THE CORE", "THE DUNGEON KEEPS YOU", "THE FLOOR FELL IN"]
const _SUBTITLES: Array[String] = [
	"One wish, and it is yours.",
	"Your soul stays, one more minion.",
	"The dungeon closed over you.",
]

## Game seconds from a death to the screen. The fall is the clip "death" of
## the Risen.
const _FALL_TIME: float = 1.9
## How many sources the damage breakdown lists.
const _DAMAGE_LINES: int = 8

var _title: Label
var _subtitle: Label
var _stats: Label
var _flash: ColorRect
var _content: VBoxContainer


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	_connect.call_deferred()


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.run_ended.connect(_on_run_ended.bind(run))


func _on_run_ended(outcome: RunDirector.Outcome, run: RunDirector) -> void:
	if outcome == RunDirector.Outcome.KILLED:
		await get_tree().create_timer(_FALL_TIME, false).timeout
	_title.text = _TITLES[outcome]
	_subtitle.text = _SUBTITLES[outcome]
	if outcome == RunDirector.Outcome.ESCAPED:
		_title.add_theme_color_override("font_color", UiKit.GOLD)
	else:
		_title.add_theme_color_override("font_color", UiKit.DANGER)
	_stats.text = _describe(run)
	visible = true
	GamePause.push()

	_content.modulate.a = 0.0
	var tween: Tween = create_tween()
	if outcome == RunDirector.Outcome.CORE_BROKEN:
		# The explosion: white out, then fade to the result.
		_flash.color = Color(1.0, 1.0, 1.0, 1.0)
		tween.tween_interval(0.5)
		tween.tween_property(_flash, "color", Color(UiKit.INK.darkened(0.4), 0.85), 1.2)
	else:
		_flash.color = Color(UiKit.INK.darkened(0.4), 0.0)
		tween.tween_property(_flash, "color:a", 0.85, 0.8)
	tween.tween_property(_content, "modulate:a", 1.0, 0.4)


func _describe(run: RunDirector) -> String:
	var player: PlayerController = PlayerController.find(self)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Floor reached:  %d of %d" % [Ascent.depth, Ascent.get_floor_count()])
	lines.append("Time survived:  " + UiKit.clock_text(Ascent.total_time + run.elapsed))
	lines.append("Enemies killed:  %d" % (Ascent.total_kills + run.kills))
	if player == null:
		return "\n".join(lines)
	lines.append("Level:  %d" % player.experience.level)
	lines.append("Class:  " + player.classes.get_display_name())
	lines.append("")
	for ability in player.loadout.get_abilities():
		lines.append("%s  %s, rank %d%s" % [ability.definition.display_name, AbilityTier.NAMES[ability.tier], ability.get_shown_rank(), ability.get_form_text()])
	var damage: PackedStringArray = player.damage_log.describe(_DAMAGE_LINES)
	if not damage.is_empty():
		lines.append("")
		lines.append("DAMAGE DEALT")
		lines.append_array(damage)
	return "\n".join(lines)


func _build() -> void:
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	_flash.add_child(UiMotes.new())
	_content = UiKit.centered_column()
	add_child(_content)

	_title = UiKit.label("", 54)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_title)
	_content.add_child(UiOrnament.new())
	_subtitle = UiKit.label("", 20, UiKit.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_subtitle)
	_stats = UiKit.label("", 22)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sheet: PanelContainer = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.panel())
	sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sheet.add_child(_stats)
	_content.add_child(sheet)

	var again: Button = UiKit.button("Run again")
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(GamePause.restart_level)
	_content.add_child(again)
	var menu: Button = UiKit.button("Main menu")
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(Ascent.open_menu)
	_content.add_child(menu)
	var quit: Button = UiKit.button("Quit")
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(get_tree().quit)
	_content.add_child(quit)
