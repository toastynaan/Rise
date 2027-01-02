class_name Corvane
extends NamedDead
## Corvane, the knight, with the sword of a headsman. Raise Warrior's Epic form. He cuts
## down everyone before him and holds five in place. Every few seconds he brings the
## sword down with both hands, and the ground splits: a row of bone spears runs out.

const _SEE: float = 8.0
const _MOVEMENT: float = 1.05
const _ROW_LENGTH: float = 9.5
const _ROW_WIDTH: float = 1.35
const _ROW_DAMAGE: float = 44.0
const _SPEARS: int = 11
## How fast the row runs, in seconds for each spear.
const _SPEAR_GAP: float = 0.025


func _init() -> void:
	kind = ArmySim.Kind.CORVANE
	title = "CORVANE, THE GRAVE KNIGHT"
	skill_every = 6.0


func _begin_skill() -> bool:
	var foe: Foe = LightningTargets.nearest(army, summon.position, _SEE)
	if foe == null:
		return false
	summon.face(get_way_to(foe.get_position()))
	_raise_arms(_MOVEMENT)
	return true


func _on_skill_blow() -> void:
	var way: Vector3 = summon.get_forward()
	var from: Vector3 = summon.position + way * 1.1
	var to: Vector3 = from + way * _ROW_LENGTH
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, _ROW_DAMAGE, 6.0)
	hit.lift = 1.3
	hit.throws = true
	Hits.strip(army, from, to, _ROW_WIDTH, hit, way)
	_show_row(from, way)
	GroundMarks.scar(army, from, to, 0.4, Schools.School.NECROMANCY)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"grave_burst", -3.0)


func _on_blow() -> void:
	var front: Vector3 = summon.position + summon.get_forward() * 1.5
	NecroFx.hit(army, front + Vector3.UP * 0.5, summon.get_forward(), 1.25)
	army.bones.dirt(front, 4, 3.5, 0.5)


## Spears to the left and right in turn, taller toward the end, with fire between them.
func _show_row(from: Vector3, way: Vector3) -> void:
	var side: Vector3 = way.cross(Vector3.UP)
	var flames: SoulFlames = SoulFlames.of(army)
	for n in _SPEARS:
		var share: float = (n + 0.5) / _SPEARS
		var out: float = 1.0 if n % 2 == 0 else -1.0
		var place: Vector3 = from + way * _ROW_LENGTH * share + side * out * randf_range(0.1, 0.5)
		place.y = army.horde.nav.height_at(place)
		army.sprouts.spear(place, (side * out + way).normalized(), lerpf(0.9, 1.9, share), n * _SPEAR_GAP, 0.5)
		flames.add(place, 0.6, lerpf(0.7, 1.15, share), way * 0.4, 0.42, n * _SPEAR_GAP)
