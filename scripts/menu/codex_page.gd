class_name CodexPage
extends MenuPage
## The codex: every move, every Fusion, and the classes the player has found. A
## class that was never earned has no name here.

const _CLASSES: ClassCatalog = preload("res://resources/classes/class_catalog.tres")
const _WIDE: float = 1180.0


func _get_title() -> String:
	return "Codex"


func _get_tabs() -> Dictionary[StringName, String]:
	return {&"classes": "Classes", &"moves": "Moves", &"fusions": "Fusions"}


func _show(id: StringName) -> void:
	var rows: MenuRows = MenuRows.new()
	rows.anchor_left = 0.5
	rows.anchor_right = 0.5
	rows.anchor_bottom = 1.0
	rows.offset_left = -_WIDE * 0.5
	rows.offset_right = _WIDE * 0.5
	rows.offset_top = 196.0
	rows.offset_bottom = -110.0
	match id:
		&"classes":
			_list_classes(rows)
		&"moves":
			for school in Schools.NAMES.size():
				HeroFacts.add_school(rows, school)
		&"fusions":
			# The first character has no school, so this lists them all.
			HeroFacts.list_fusions(rows, Heroes.roster.heroes[0])
	content.add_child(rows)


func _list_classes(rows: MenuRows) -> void:
	var found: Array[ClassDefinition] = []
	for definition in _CLASSES.classes:
		if Codex.is_discovered(definition.id):
			found.append(definition)
	rows.add_heading("Classes found", "%d of %d" % [found.size(), _CLASSES.classes.size()])
	if found.is_empty():
		rows.add_text("You earn a class during a run. Every class you have held once is written down here.")
	for definition in found:
		var names: PackedStringArray = PackedStringArray()
		for school in definition.schools:
			names.append(Schools.name_of(school))
		var color: Color = MenuLook.VIOLET_LIGHT
		if not definition.schools.is_empty():
			color = Schools.color_of(definition.schools[0])
		rows.add_row(definition.display_name, " + ".join(names), definition.summary, color)
	var missing: int = _CLASSES.classes.size() - found.size()
	if missing > 0:
		rows.add_row("???", "%d more to find" % missing, "", MenuLook.QUIET)
