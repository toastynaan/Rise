class_name HeroFacts
extends RefCounted
## Fills the lists of the character screen and the codex with what the game really
## has: moves from the ability pool, Fusions, and the player's own numbers.

const _POOL: AbilityPool = preload("res://resources/abilities/ability_pool.tres")
const _PLAYER: String = "res://scenes/player/player.tscn"


static func list_moves(rows: MenuRows, hero: Hero) -> void:
	if hero.has_school():
		add_school(rows, hero.school)
		return
	rows.add_text("%s has no school of its own. Every school can come up in the first choice." % hero.display_name)
	for school in Schools.NAMES.size():
		add_school(rows, school)


## The automatic moves of a school. Its big moves, which only a class gives, come
## last.
static func add_school(rows: MenuRows, school: int) -> void:
	var moves: Array[AbilityDefinition] = []
	var big_moves: Array[AbilityDefinition] = []
	for move in _POOL.abilities:
		if move.school != school or move.kind != AbilityDefinition.Kind.AUTO or move.fusion != &"" or move.is_merged:
			continue
		if move.is_big_move:
			big_moves.append(move)
		else:
			moves.append(move)
	if moves.is_empty():
		return
	rows.add_heading(Schools.name_of(school), "%d moves" % (moves.size() + big_moves.size()))
	for move in moves:
		rows.add_row(move.display_name, "", move.summary, Schools.color_of(school))
	for move in big_moves:
		rows.add_row(move.display_name, "big move, from a class", move.summary, Schools.color_of(school))


static func list_fusions(rows: MenuRows, hero: Hero) -> void:
	var found: Array[FusionDefinition] = []
	for fusion in Fusions.ALL:
		if not hero.has_school() or hero.school in fusion.schools:
			found.append(fusion)
	if hero.has_school():
		rows.add_heading("Fusions with %s" % Schools.name_of(hero.school), str(found.size()))
	else:
		rows.add_heading("Fusions", str(found.size()))
	rows.add_text("Two schools that grow together become a Fusion, with a rule of its own.")
	for fusion in found:
		var names: PackedStringArray = PackedStringArray()
		var color: Color = MenuLook.VIOLET_LIGHT
		for school in fusion.schools:
			names.append(Schools.name_of(school))
			if school != hero.school:
				color = Schools.color_of(school)
		rows.add_row(fusion.display_name, " + ".join(names), fusion.rule, color)


static func list_stats(rows: MenuRows, hero: Hero) -> void:
	# Read from the player's own scene, so that they are always right.
	var player: Node = (load(_PLAYER) as PackedScene).instantiate()
	rows.add_heading("At the start of a run")
	rows.add_row("Health", str(roundi((player.get_node("Health") as HealthComponent).max_health)), "")
	rows.add_row("Run speed", "%.1f m/s" % MovementFeel.get_feel().run_speed, "")
	player.free()
	for line in hero.describe_gift():
		rows.add_row(line, "", "", hero.light)
	rows.add_heading("Attributes", "what one point gives")
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		rows.add_row(PlayerStats.NAMES[attribute], "", PlayerStats.DESCRIPTIONS[attribute])
