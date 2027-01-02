class_name HeroGift
extends VBoxContainer
## The right side of the character screen: what the character is called and what
## gift it brings.

const _WIDE: float = 560.0


func _init(hero: Hero) -> void:
	custom_minimum_size = Vector2(_WIDE, 0.0)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 14)
	add_child(MenuLook.centered(hero.display_name.to_upper(), 22, MenuLook.QUIET))
	add_child(HeroEmblem.new(hero))
	add_child(MenuLook.centered(hero.gift_name, 44))
	add_child(MenuLine.new(hero.light, 1.0))
	add_child(MenuLook.centered(hero.gift_text, 25))
	add_child(MenuLine.new(MenuLook.VIOLET_LIGHT, 0.55))
	add_child(MenuLook.centered("Passive Effects", 25))
	var effects: VBoxContainer = VBoxContainer.new()
	effects.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	effects.add_theme_constant_override("separation", 8)
	for line in hero.describe_gift():
		effects.add_child(MenuRows.make_point(line))
	add_child(effects)
