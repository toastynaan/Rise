extends CanvasLayer
## The end-of-run screen: how the run ended and what the build was.
##
## Attach to a CanvasLayer in the HUD, named "EndScreen". It opens when
## the RunDirector reports that the run has ended.
##
## When the core breaks, the screen goes white first, then shows the result.

const _TITLES: Array[String] = ["YOU ESCAPED THE FLOOR", "THE DUNGEON KEEPS YOU", "THE CORE BROKE"]
const _SUBTITLES: Array[String] = [
	"The way up is open. The next floor waits.",
	"Your soul stays below, one more minion.",
	"The raiders shattered the core, and you with it.",
]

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
		tween.tween_property(_flash, "color", Color(0.0, 0.0, 0.02, 0.85), 1.2)
	else:
		_flash.color = Color(0.0, 0.0, 0.02, 0.0)
		tween.tween_property(_flash, "color:a", 0.85, 0.8)
	tween.tween_property(_content, "modulate:a", 1.0, 0.4)


func _describe(run: RunDirector) -> String:
	var player: PlayerController = get_tree().get_first_node_in_group("player") as PlayerController
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Time survived:  " + UiKit.clock_text(run.elapsed))
	lines.append("Enemies killed:  %d" % run.kills)
	if player == null:
		return "\n".join(lines)
	lines.append("Level:  %d" % player.experience.level)
	lines.append("Class:  " + player.classes.get_display_name())
	lines.append("")
	for ability in player.loadout.get_abilities():
		lines.append("%s  rank %d" % [ability.definition.display_name, ability.rank])
	return "\n".join(lines)


func _restart() -> void:
	GamePause.reset()
	get_tree().reload_current_scene()


func _build() -> void:
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	_content = VBoxContainer.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_theme_constant_override("separation", 14)
	add_child(_content)

	_title = UiKit.label("", 54)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_title)
	_subtitle = UiKit.label("", 20, UiKit.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_subtitle)
	_stats = UiKit.label("", 22)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_stats)

	var again: Button = UiKit.button("Run again")
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(_restart)
	_content.add_child(again)
	var quit: Button = UiKit.button("Quit")
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(get_tree().quit)
	_content.add_child(quit)
