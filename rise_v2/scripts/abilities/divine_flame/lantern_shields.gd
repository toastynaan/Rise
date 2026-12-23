class_name LanternShields
extends RefCounted
## Lantern Shields, what Guardian Shields becomes with Divine Flame. A shield
## does not shatter when it catches a blow: it keeps it and burns brighter. When
## it is full it leaves the circle and flies at whoever struck it last. See
## LanternFlight. guardian_shields.gd calls store() and step().

const _REGROW: float = 1.75
const _WORTH: float = 3.0
const _LAMP: float = 0.13

## By shield: how many blows it holds, and the damage they carried.
var _stored: Dictionary = {}
var _damage: Dictionary = {}
var _lamps: Dictionary = {}
## Shields that are full: [place, way, foe, damage].
var _due: Array[Array] = []


func get_stored(shield: OrbitShield) -> int:
	return _stored.get(shield, 0)


## Called in the middle of a blow, so it only takes notes.
func store(shield: OrbitShield, blow: AegisBlow, most: int, regrow: float) -> void:
	_stored[shield] = get_stored(shield) + 1
	_damage[shield] = float(_damage.get(shield, 0.0)) + blow.amount
	if get_stored(shield) < most:
		return
	_due.append([shield.global_position, blow.way, blow.striker, _damage[shield]])
	_stored[shield] = 0
	_damage[shield] = 0.0
	shield.shatter(regrow * _REGROW)


func step(ability: Ability, shields: Array[OrbitShield]) -> void:
	for one in _due:
		var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage") * _WORTH + float(one[3]), 9.0)
		ability.player.offense.add_status(hit, Status.Kind.BURNING, 4.0, 5.0)
		LanternFlight.launch(ability.player, one[0], one[1], one[2], hit)
	_due.clear()
	for shield in shields:
		_light(shield)


func _light(shield: OrbitShield) -> void:
	var lamp: MeshInstance3D = _lamps.get(shield)
	if lamp == null:
		var look: ShaderMaterial = FireLook.ball(3.0)
		FireLook.make_holy(look)
		look.set_shader_parameter("opacity", 0.8)
		lamp = FireLook.make_visual(FireLook.sphere(), look)
		shield.add_child(lamp)
		_lamps[shield] = lamp
	lamp.visible = get_stored(shield) > 0 and shield.is_whole()
	lamp.scale = Vector3.ONE * _LAMP * (0.6 + 0.6 * get_stored(shield))
