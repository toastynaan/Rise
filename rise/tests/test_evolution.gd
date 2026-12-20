extends "res://tests/test_harness.gd"
## Evolution checks: the character's look follows the build, and it is
## looks only.

const AWAKENING_LEVEL: int = 5

var _evolution: EvolutionComponent
var _upgrades: UpgradeManager
var _experience: Experience
var _visual_root: Node3D


func _run_tests() -> void:
	_evolution = player.get_node("Evolution")
	_upgrades = player.get_node("Upgrades")
	_experience = player.get_node("Experience")
	_visual_root = player.get_node("VisualRoot")
	var collision_shapes_before: int = _count_collision_shapes()

	_test_base_form_and_fallback()
	_test_build_pieces()
	await _test_looks_only(collision_shapes_before)


func _take(id: String) -> void:
	_upgrades.acquire(load("res://resources/upgrades/%s.tres" % id))


## The id of the evolution a slot shows, or "" for an empty slot.
func _shown(slot_name: StringName) -> StringName:
	var evolution: EvolutionDefinition = _evolution.get_shown(slot_name)
	if evolution == null:
		return &""
	return evolution.id


func _count_collision_shapes() -> int:
	return player.find_children("*", "CollisionShape3D", true, false).size()


func _test_base_form_and_fallback() -> void:
	section("base form and fallback")
	_take("sharpened_steel")
	check("the base form has no evolution pieces", _evolution.get_all_shown().is_empty())

	while _experience.get_level() < AWAKENING_LEVEL:
		_experience.add_xp(_experience.get_xp_needed())
	check("at the awakening level, a build with no strong tag gets only the fallback aura", _shown(&"aura") == &"hollow_glow" and _evolution.get_all_shown().size() == 1)


func _test_build_pieces() -> void:
	section("build-reactive pieces")
	_take("sharpened_steel")
	check("a martial build gets pauldrons, and its aura replaces the fallback", _shown(&"shoulders") == &"martial_pauldrons" and _shown(&"aura") == &"martial_aura")
	check("slots for tags the build lacks stay empty", _shown(&"head") == &"" and _shown(&"weapon") == &"")

	_take("bloodlust")
	_take("vitality")
	check("a mixed build shows pieces from both tags at once", _shown(&"shoulders") == &"martial_pauldrons" and _shown(&"weapon") == &"blood_blade")
	check("on a tie the contested slot keeps the earlier evolution", _shown(&"aura") == &"martial_aura")

	_take("vitality")
	check("the contested slot goes to the tag the build has more of", _shown(&"aura") == &"blood_aura")


func _test_looks_only(collision_shapes_before: int) -> void:
	section("looks only")
	await frames(40)
	var shoulders: EvolutionSlot = _visual_root.get_node("ShouldersSlot")
	var body: MeshInstance3D = _visual_root.get_node("PlaceholderBody")
	check("the pieces are really on the character, and the original body is still shown", shoulders.has_piece() and body.visible)
	check("evolution adds no collision", _count_collision_shapes() == collision_shapes_before, "shapes=%d" % collision_shapes_before)
