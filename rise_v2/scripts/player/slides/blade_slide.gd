class_name BladeSlide
extends SchoolSlide
## Blade: the slide cuts what it hits and does not knock it aside.
##
## Made by SchoolSlides. The numbers are in MovementFeel, group "School
## slides".
##
## Whoever survives stays where they are, and the slide goes through them. In
## place of many small blows they get one cut that deals and costs as much as
## several, and the next one only after a moment. A normal slide could else
## strike someone it no longer pushes away again and again.

## Next to nothing. A harder push makes an enemy stagger, and cuts hurt a
## staggering enemy half as much again. See HordeDamage.
const _FORCE: float = 0.4
const _LIFT: float = 0.2
const _DIAGONAL_CHANCE: float = 0.3
## One swing is shown for all cuts within this many ticks.
const _SWING_TICKS: int = 16
const _SWING_RADIUS: float = 2.0
const _SWING_HEIGHT: float = 0.8
## The swing rises over the heads in front, this many meters up for each one
## ahead. Lying flat, it would be hidden among the bodies.
const _SWING_RISE: float = 1.3
const _SWING_SLANT: float = 0.35
## Thicker and brighter than other blades, because it passes at full speed.
const _SWING_THICKNESS: float = 0.065
const _SWING_COLOR: Color = Color(1.29, 1.365, 1.5)

var _cuts: CutOnce = CutOnce.new()
var _next_swing_tick: int = 0
## Which way the blade goes, 1 or -1. It turns with every swing.
var _swing_side: float = 1.0
var _feel: MovementFeel = MovementFeel.get_feel()


func _ready() -> void:
	_cuts.again_after = _feel.blade_pause


func get_news() -> String:
	return "BLADE  ·  YOUR SLIDE CUTS WHAT IT HITS"


func is_spared(index: int) -> bool:
	return _cuts.was_cut(HordeSim.find(self).agents.serials[index])


func get_enemy_cost() -> float:
	return _feel.blade_worth


func before_blow(hit: HitInfo, index: int) -> void:
	_cuts.spare(HordeSim.find(self).agents.serials[index])
	hit.kind = HitInfo.Kind.CUT
	hit.damage *= _feel.blade_worth
	hit.force = _FORCE
	hit.lift = _LIFT
	hit.cut_height = SliceRules.random_cut_height()
	hit.cut_diagonal = randf() < _DIAGONAL_CHANCE
	var tick: int = Engine.get_physics_frames()
	if tick >= _next_swing_tick:
		_next_swing_tick = tick + _SWING_TICKS
		_show_swing()


func _physics_process(_delta: float) -> void:
	if not player.slide.is_coasting():
		_cuts.forget()


## The swing moves along with the player. Left behind, it would be out of sight
## at once.
func _show_swing() -> void:
	var way: Vector3 = player.slide.get_flat_velocity().normalized()
	var forward: Vector3 = way + Vector3.UP * _SWING_RISE
	var side: Vector3 = way.cross(Vector3.UP) * _swing_side + Vector3.UP * _SWING_SLANT
	var center: Vector3 = player.global_position + Vector3.UP * _SWING_HEIGHT
	var arc: BladeArc = BladeArc.spawn(player, center, forward, side, _SWING_RADIUS)
	arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	arc.reset_physics_interpolation()
	var steel: ShaderMaterial = arc.material_override
	steel.set_shader_parameter("thickness", _SWING_THICKNESS)
	steel.set_shader_parameter("color", _SWING_COLOR)
	Sfx.play(&"slash", -10.0)
	_swing_side = -_swing_side
