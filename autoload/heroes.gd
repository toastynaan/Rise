extends Node
## Knows which character the player has chosen, and remembers it between two
## starts of the game. Registered as the autoload "Heroes".
##
##   Heroes.current                 the chosen Hero
##   Heroes.choose(hero)            from the character screen
##
## The player's parts ask for the rest: PlayerFacing lets dress() put the right
## body in place, and PlayerController lets give_gift() hand out the bonuses.
##
## Tests always play the Risen, whatever is chosen on this computer. To see
## another one in a test or a film, add "hero=the_snowbound" after the "--".

signal chosen(hero: Hero)

const _ROSTER: String = "res://resources/characters/hero_roster.tres"
const _PATH: String = "user://hero.cfg"
const _GIFT: StringName = &"hero"

## Loaded at the start and not with this script: the bodies in it have scripts
## that need this one.
var roster: HeroRoster = load(_ROSTER)
var current: Hero = roster.heroes[0]


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("hero="):
			_take(argument.trim_prefix("hero="))
			return
	if is_test():
		return
	var file: ConfigFile = ConfigFile.new()
	if file.load(_PATH) == OK:
		_take(file.get_value("hero", "id", ""))


func choose(hero: Hero) -> void:
	current = hero
	chosen.emit(hero)
	if is_test():
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value("hero", "id", String(hero.id))
	file.save(_PATH)


## Puts the chosen body into the player's VisualRoot, in the place of the one
## that player.tscn has. Call it before the children enter the tree, so that no
## other part ever sees the old one.
func dress(visual_root: Node3D) -> void:
	var old: Node = visual_root.get_node("Body")
	if old.scene_file_path == current.body.resource_path:
		return
	var place: int = old.get_index()
	visual_root.remove_child(old)
	old.free()
	var body: Node = current.body.instantiate()
	body.name = &"Body"
	visual_root.add_child(body)
	visual_root.move_child(body, place)


func give_gift(player: PlayerController) -> void:
	if current.has_school():
		player.offense.school_scales[current.school] = 1.0 + current.school_damage
	for kind in current.bonuses:
		player.stats.set_bonus(_GIFT, kind as PlayerStats.Bonus, current.bonuses[kind])


func _take(id: StringName) -> void:
	var found: Hero = roster.find(id)
	if found != null:
		current = found


## Every test is a script that stands in for the SceneTree. See run_test.gd.
func is_test() -> bool:
	return get_tree().get_script() != null
