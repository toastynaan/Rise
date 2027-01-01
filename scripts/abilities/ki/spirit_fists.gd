extends Ability
## Spirit Fists (Ki). Ghost fists fly at enemies further away, punch through
## some and knock them back. See SpiritFist.
##
## Values read from the data file: damage, cooldown, bolts (fists), pierce
## (enemies one fist goes through), range, force, speed, size (times a fist).
##
## Switches set by tiers:
##   hunts_shooters  archers and mages first, and it stops what they prepare
##   is_heavy        each fist is a heavy blow
##   follows_heavy   a heavy blow sends one more fist, once a second
##   heavens_palm    every so many volleys one huge hand. See HeavensPalm
##   drumroll        up to so many wait around the player, and each heartbeat
##                   sends one (Heartbeat). See Drumroll
##   collar          this many of a volley open and grab Branded enemies far
##                   off (Broken Guard). See CollarHand

## Those closer than this are left to the player's own fists.
const _NEAR: float = 3.0
const _HEIGHT: float = 1.25
const _FOLLOW_WAIT: float = 1.0
const _GROUP_RADIUS: float = 4.0
const _MOST_BRANDED: int = 60

var _volleys: int = 0
var _follow_wait: float = 0.0
var _ki: KiRules
var _drum: Drumroll


func _physics_process(delta: float) -> void:
	super(delta)
	_follow_wait -= delta
	# A double's copy sends none of its own.
	if _ki == null and get_parent() == player.loadout:
		_ki = KiRules.find(self)
		_ki.heavy_landed.connect(_on_heavy)


func _activate() -> bool:
	var reach: float = value("range", 12.0)
	if is_on("heavens_palm") and (_volleys + 1) % int(value("heavens_palm")) == 0:
		var group: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
		if not Targeting.found(group):
			return false
		_volleys += 1
		_drop_palm(group)
		return true
	var skip: Dictionary = {}
	var fists: int = maxi(int(value("bolts", 2.0)), 1)
	if is_on("drumroll") and get_parent() == player.loadout:
		if not _get_drum().add(fists):
			return false
		_volleys += 1
		return true
	var hands: int = _send_hands(mini(fists, int(value("collar"))), reach, skip)
	for n in fists - hands:
		var foe: Foe = _find_target(reach, skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		var place: Vector3 = Portals.aim(self, foe.get_position())
		_launch(RiftSpots.flat(place - global_position).normalized(), n, false)
	if skip.is_empty():
		return false
	_volleys += 1
	Sfx.play(&"bolt", -6.0)
	return true


func _find_target(reach: float, skip: Dictionary) -> Foe:
	if is_on("hunts_shooters"):
		for enemy in Hits.get_big_enemies(self):
			if enemy.is_shooter() and enemy.get_flat_distance_to(global_position) <= reach and not skip.has(-enemy.get_instance_id()):
				return Foe.from_boss(enemy)
	var near: Dictionary = skip.duplicate()
	for foe in LightningTargets.around(self, global_position, _NEAR):
		near[foe.get_key()] = true
	var target: Foe = LightningTargets.nearest(self, global_position, reach, near)
	return target if target != null else LightningTargets.nearest(self, global_position, reach, skip)


## One fist flies out from `from`, for Drumroll. False with nobody in range.
func send_from(from: Vector3, strength: float) -> bool:
	var foe: Foe = _find_target(value("range", 12.0), {})
	if foe == null:
		return false
	_launch(RiftSpots.flat(foe.get_position() - from).normalized(), 0, false, strength, from)
	Sfx.play(&"bolt", -7.0)
	return true


func _get_drum() -> Drumroll:
	if _drum == null:
		_drum = Drumroll.new()
		_drum.ability = self
		add_child(_drum)
	return _drum


## Collar Hands. Archers and mages first, then the furthest: those are the ones
## worth fetching. Returns how many went out.
func _send_hands(most: int, reach: float, skip: Dictionary) -> int:
	if most <= 0 or player.offense.double_share > 0.0:
		return 0
	var horde: HordeSim = HordeSim.find(self)
	var branded: Array[Foe] = AegisBrand.find(self, global_position, reach, _MOST_BRANDED)
	branded.reverse()
	branded.sort_custom(func(a: Foe, b: Foe) -> bool: return _shoots(a) and not _shoots(b))
	var sent: int = 0
	for foe in branded:
		if sent >= most:
			break
		if RiftSpots.flat_distance(foe.get_position(), global_position) < _NEAR or not horde.nav.has_clear_line(global_position, foe.get_position()):
			continue
		skip[foe.get_key()] = true
		_grab(foe, sent)
		sent += 1
	return sent


func _shoots(foe: Foe) -> bool:
	return foe.get_boss() != null and foe.get_boss().is_shooter()


func _grab(foe: Foe, number: int) -> void:
	var hand: CollarHand = CollarHand.new()
	hand.player = player
	hand.foe = foe
	hand.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	hand.is_heavy = is_on("is_heavy") and not hand.hit.is_secondary
	hand.stops_attacks = is_on("hunts_shooters")
	hand.aside = (float(number) - 1.0) * 0.7
	Level.of(self).add_child(hand)
	hand.launch(global_position + Vector3.UP * _HEIGHT)


func _launch(way: Vector3, number: int, is_extra: bool, strength: float = 1.0, from: Vector3 = Vector3.INF) -> void:
	if way == Vector3.ZERO:
		return
	var fist: SpiritFist = SpiritFist.new()
	fist.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 11.0))
	fist.hit.is_secondary = fist.hit.is_secondary or is_extra
	fist.is_heavy = is_on("is_heavy") and not fist.hit.is_secondary
	fist.speed = value("speed", 17.0)
	fist.reach = value("range", 12.0) + 3.0
	fist.pierce = maxi(int(value("pierce", 2.0)), 1)
	fist.size = scaled_area(value("size", 1.0))
	fist.stops_attacks = is_on("hunts_shooters")
	Level.of(self).add_child(fist)
	var side: Vector3 = way.cross(Vector3.UP) * (0.35 if number % 2 == 0 else -0.35)
	if not from.is_finite():
		from = global_position + Vector3.UP * _HEIGHT + side
	fist.launch(from, way)


func _on_heavy(blow: HeavyBlow) -> void:
	if is_on("follows_heavy") and _follow_wait <= 0.0:
		_follow_wait = _FOLLOW_WAIT
		_launch(RiftSpots.flat(blow.way).normalized(), 0, true)


func _drop_palm(place: Vector3) -> void:
	var palm: HeavensPalm = HeavensPalm.new()
	palm.radius = scaled_area(value("palm_radius", 4.0))
	palm.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("palm_damage", 5.0), 3.0)
	Level.of(self).add_child(palm)
	palm.drop(place, atan2(-(place.x - global_position.x), -(place.z - global_position.z)))
