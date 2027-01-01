extends Ability
## Grave Eruption. Bones burst up under the thickest group and throw light
## enemies into the air. The spot becomes a grave. It needs no army.
##
##   Uncommon    open graves near the player erupt with it, at half size
##   Rare        Mass Grave: three passing dead climb out. Falling Bones:
##               what flew up comes down over twice the area
##   Epic        Grave Road: the floor splits from grave to grave. See
##               GraveCrack
##               Open Mouths, with Death Dominion. See OpenMouths
##   Legendary   The Crypt Opens: every fifth eruption. See CryptGate
##   Mythic      The Great Grave: when the crypt closes the floor sinks.
##               See SinkHole
##
## Values read from the data file: cooldown, damage, radius, range, lift
## (how high it throws), graves (how many join).

const _DELAY: float = 0.4
const _FORCE: float = 6.5
const _HALF: float = 0.5
const _GRAVE_RANGE: float = 15.0
const _DEAD: int = 3
const _DEAD_LIFE: float = 8.0
const _CRYPT_EVERY: int = 5
const _CRACK_SHARE: float = 0.7
const _CRACK_LINKS: int = 6

var _eruptions: int = 0


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return false
	var radius: float = scaled_area(value("radius", 2.4))
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), radius)
	if not Targeting.found(target):
		return false
	target.y = army.horde.nav.height_at(target)
	_eruptions += 1
	# Those that join stay open and make no new ones.
	var joining: Array[Grave] = []
	if is_on("graves_join"):
		joining = army.graves.find_near(global_position, _GRAVE_RANGE).slice(0, int(value("graves", 6.0)))
	BoneEruption.spawn(army, target, radius, _make_burst(1.0), _DELAY, is_on("falling_bones"), is_on("mouths"))
	for n in joining.size():
		BoneEruption.spawn(army, joining[n].position, radius * _HALF, _make_burst(_HALF), _DELAY + 0.06 * (n + 1), is_on("falling_bones"), is_on("mouths"))
	army.graves.add(target)
	if is_on("mass_grave"):
		for n in _DEAD:
			var angle: float = TAU * n / _DEAD
			army.raise_passing(target + Vector3(cos(angle), 0.0, sin(angle)) * 0.9, _DEAD_LIFE, definition.id)
	if is_on("grave_road"):
		_split_floor(army, target)
	if is_on("crypt") and _eruptions % _CRYPT_EVERY == 0:
		_open_crypt(army, target)
	return true


func _make_burst(share: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage", 16.0) * share, _FORCE)
	hit.lift = value("lift", 1.5)
	hit.throws = true
	hit.impact_damage = hit.damage * 0.25
	return hit


## Cracks run from the eruption to the nearest grave, on to the next one
## nearest to that, and so on.
func _split_floor(army: ArmySim, start: Vector3) -> void:
	var left: Array[Grave] = army.graves.find_near(global_position, _GRAVE_RANGE)
	var from: Vector3 = start
	var delay: float = _DELAY
	for link in _CRACK_LINKS:
		var next: Grave = null
		for grave in left:
			if grave.position.distance_to(from) > 0.5:
				if next == null or grave.position.distance_squared_to(from) < next.position.distance_squared_to(from):
					next = grave
		if next == null:
			return
		left.erase(next)
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage", 16.0) * _CRACK_SHARE, 3.0)
		GraveCrack.spawn(army, from, next.position, hit, delay)
		delay += from.distance_to(next.position) / GraveCrack.SPEED
		from = next.position


func _open_crypt(army: ArmySim, target: Vector3) -> void:
	var gate: CryptGate = CryptGate.spawn(army, target, definition.id)
	if is_on("great_grave"):
		gate.closed.connect(_open_great_grave.bind(army))


func _open_great_grave(army: ArmySim) -> void:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), 3.0)
	if not Targeting.found(target):
		target = global_position + player.get_facing_direction() * 6.0
	SinkHole.spawn(army, target, make_hit(HitInfo.Kind.BLUNT, value("damage", 16.0) * 3.0, 0.0))
