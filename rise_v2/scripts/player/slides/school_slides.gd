class_name SchoolSlides
extends Node
## The schools that change the player's slide right now.
##
## A child of Tech in the player, named "SchoolSlides". With enough cards in
## a school (MovementFeel, group "School slides") the slide gains what that
## school does. It follows from the cards alone, so it comes along to the
## next floor with them.
##
## PlayerSlide and SlideBash ask here and know no school. A new school needs
## a script that extends SchoolSlide and a line in _KINDS.

## The order in which they act. Force comes after Blade: it throws what the
## cut leaves. Fire comes after Frost: its flames lie on the ice.
const _KINDS: Dictionary[int, GDScript] = {
	Schools.School.FROST: preload("res://scripts/player/slides/frost_slide.gd"),
	Schools.School.FIRE: preload("res://scripts/player/slides/fire_slide.gd"),
	Schools.School.BLOOD: preload("res://scripts/player/slides/blood_slide.gd"),
	Schools.School.BLADE: preload("res://scripts/player/slides/blade_slide.gd"),
	Schools.School.FORCE: preload("res://scripts/player/slides/force_slide.gd"),
}

var _active: Dictionary[int, SchoolSlide] = {}
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _loadout: AbilityLoadout = _player.get_node("Abilities")


func _ready() -> void:
	_loadout.mastery_changed.connect(_update)


## What this school does to the slide, or null.
func find(school: int) -> SchoolSlide:
	return _active.get(school)


## Call every tick in which the player slides over the ground.
func slide(delta: float) -> void:
	for school in _active:
		_active[school].slide(delta)


## Call when the player has jumped out of a slide.
func jump_out() -> void:
	for school in _active:
		_active[school].jump_out()


## True if the slide must not strike the enemy at `index`.
func is_spared(index: int) -> bool:
	for school in _active:
		if _active[school].is_spared(index):
			return true
	return false


## Call before the slide strikes the enemy at `index`.
func change_blow(hit: HitInfo, index: int) -> void:
	for school in _active:
		_active[school].before_blow(hit, index)


## Times the speed that striking an enemy costs.
func get_enemy_cost() -> float:
	var cost: float = 1.0
	for school in _active:
		cost *= _active[school].get_enemy_cost()
	return cost


## Times the speed the slide loses to the ground and the air. What the run has
## added is not in it. See PlayerSlide.loss_share.
func get_loss_share() -> float:
	var share: float = 1.0
	for school in _active:
		share *= _active[school].get_loss_share()
	return share


## Built anew each time, so that the order is always that of _KINDS.
func _update() -> void:
	var active: Dictionary[int, SchoolSlide] = {}
	for school in _KINDS:
		var held: SchoolSlide = _active.get(school)
		if _loadout.get_school_cards(school) < _feel.school_slide_cards:
			if held != null:
				held.queue_free()
		elif held != null:
			active[school] = held
		else:
			active[school] = _gain(school)
	_active = active


func _gain(school: int) -> SchoolSlide:
	var gained: SchoolSlide = _KINDS[school].new()
	gained.player = _player
	add_child(gained)
	# A build from the floor above is not news.
	if not Ascent.has_carried():
		GameEvents.announced.emit(gained.get_news())
	return gained
