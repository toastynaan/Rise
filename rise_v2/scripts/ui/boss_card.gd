class_name BossCard
extends VBoxContainer
## The name of a boss in the middle of the screen as it wakes, and its title
## under a thin line. And the word that it is over. Both fade by themselves.
##
##   BossCard.show_name(hud, boss)
##   BossCard.show_fall(hud, boss_name)

const _GOLD: Color = Color("d9b26a")
const _IN: float = 0.7
const _STAY: float = 1.9
const _OUT: float = 0.9
## The name stands low, so that it never covers the head of a tall boss.
const _NAME_HEIGHT: float = 0.77
const _FALL_HEIGHT: float = 0.22


static func show_name(hud: Control, boss: BigEnemy) -> void:
	var card: BossCard = BossCard.new()
	hud.add_child(card)
	card._build(boss.display_name.to_upper(), boss.title, 46, _NAME_HEIGHT)


static func show_fall(hud: Control, boss_name: String) -> void:
	var card: BossCard = BossCard.new()
	hud.add_child(card)
	card._build("SEAL BROKEN", "%s has fallen" % boss_name, 64, _FALL_HEIGHT)


func _build(text: String, below: String, size: int, height: float) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	anchor_top = height
	anchor_bottom = height
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	_add_line(text, size, Color("f3ead8"))
	var rule: ColorRect = ColorRect.new()
	rule.color = _GOLD
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(rule)
	_add_line(below, 21, _GOLD)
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
