class_name BossCard
extends VBoxContainer
## The name of a boss in the middle of the screen as it wakes, and its title
## under a thin line. It fades by itself.
##
##   BossCard.show_name(hud, boss)

const _GOLD: Color = Color("d9b26a")
const _IN: float = 0.7
const _STAY: float = 1.9
const _OUT: float = 0.9


static func show_name(hud: Control, boss: BigEnemy) -> void:
	var card: BossCard = BossCard.new()
	hud.add_child(card)
	card._build(boss)


func _build(boss: BigEnemy) -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	anchor_top = 0.24
	anchor_bottom = 0.24
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	_add_line(boss.display_name.to_upper(), 46, Color("f3ead8"))
	var rule: ColorRect = ColorRect.new()
	rule.color = _GOLD
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(rule)
	_add_line(boss.title, 21, _GOLD)
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, _IN)
	tween.parallel().tween_property(rule, "custom_minimum_size:x", 620.0, _IN * 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(_STAY)
	tween.tween_property(self, "modulate:a", 0.0, _OUT)
	tween.tween_callback(queue_free)


func _add_line(text: String, size: int, color: Color) -> void:
	var line: Label = UiKit.outlined(text, size)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_color_override("font_color", color)
	add_child(line)
