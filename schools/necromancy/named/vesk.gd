class_name Vesk
extends NamedDead
## Vesk, the rogue with two curved swords. Raise Rogue's Epic form. He cuts everyone
## close to him, quickly. Every few seconds he is gone in black smoke, and five enemies
## are cut one after the other before he stands there again.

const _CUTS: int = 5
## With fewer enemies than this he stays as he is.
const _LEAST: int = 2
const _GAP: float = 0.1
const _REACH: float = 10.0
## How far it may be from one to the next.
const _NEXT_REACH: float = 7.0
const _DAMAGE: float = 30.0

var _cuts_left: int = 0
var _cut_wait: float = 0.0
## Where he is while nobody sees him, and who has been cut.
var _place: Vector3
var _struck: Dictionary = {}


func _init() -> void:
	kind = ArmySim.Kind.VESK
	title = "VESK, THE LAST SHADOW"
	skill_every = 5.0


func _begin_skill() -> bool:
	if LightningTargets.around(army, summon.position, _REACH).size() < _LEAST:
		return false
	_struck.clear()
	_place = summon.position
	_cuts_left = _CUTS
	_cut_wait = _GAP
	NecroFx.smoke(army, summon.position, summon.size)
	summon.is_led = true
	summon.set_state(Summon.State.HIDDEN)
	Sfx.play(&"raise", -6.0)
	return true


func _step(delta: float) -> void:
	if _cuts_left <= 0:
		return
	_cut_wait -= delta
	if _cut_wait > 0.0:
		return
	_cut_wait = _GAP
	_cuts_left -= 1
	if not _cut_next() or _cuts_left <= 0:
		_cuts_left = 0
		_come_back()


## Returns false when nobody is left.
func _cut_next() -> bool:
	var reach: float = _REACH if _struck.is_empty() else _NEXT_REACH
	var foe: Foe = LightningTargets.nearest(army, _place, reach, _struck)
	if foe == null:
		return false
	_struck[foe.get_key()] = true
	var at: Vector3 = foe.get_position()
	var way: Vector3 = (at - _place).slide(Vector3.UP)
	way = way.normalized() if way.length() > 0.1 else summon.get_forward()
	army.renderer.show_phantom(SummonLooks.Look.VESK, at - way * 1.0, way, summon.size)
	ShadowCut.spawn(Level.of(army), NecroMove.get_chest(foe), way, 2.0)
	foe.strike(make_hit(HitInfo.Kind.CUT, _DAMAGE, 3.0), way)
	_place = at + way * 0.9
	summon.face(way)
	Sfx.play(&"slash", -5.0)
	return true


func _come_back() -> void:
	var nav: NavGrid = army.horde.nav
	if not nav.is_walkable_at(_place):
		_place = summon.position
	_place.y = nav.height_at(_place)
	summon.position = _place
	summon.previous_position = _place
	summon.goal = _place
	summon.is_led = false
	summon.set_state(Summon.State.STANDING)
	NecroFx.smoke(army, _place, summon.size)
