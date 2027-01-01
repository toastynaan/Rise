extends ManualSkill
## Trapdoor, the class skill of the Riftfire line. The near rift drops flat
## onto the floor where the player aims. Light enemies on it fall through and
## rain out of the far rift, on fire, onto the crowd there. Heavy enemies and
## bosses do not fall. They burn on its edge.
##
## Values read from the data file: cooldown, damage (of a landing, and of the
## edge), range, width, duration, bodies (the most that fall), status_time,
## status_power, and for the class steps pillar, pillar_body (what each body
## adds) and gate (damage of the Hellgate).
##
## Traits of the class line:
##   rift_pyrarch              a pillar of fire comes up as it shuts
##   lord_of_the_burning_door  a Hellgate stands over the far rift meanwhile

const _LEAST: float = 3.0
const _EDGE_BEAT: float = 0.5
const _EDGE_FLAMES: int = 11
const _EDGE_SHARE: float = 0.5
const _EMBER_REACH: float = 1.5
const _EMBER_EVERY: int = 3
const _GATE_WIDTH: float = 7.5

var _door: Portal
var _hit: HitInfo
var _edge_wait: float = 0.0
var _rule: RiftfireRule


func _on_pressed() -> void:
	_rule = RiftfireRule.find(self)
	var horde: HordeSim = HordeSim.find(self)
	if _rule == null or horde == null or not horde.is_running():
		return
	var place: Vector3 = _find_place(horde)
	var width: float = value("width", 5.0) * player.stats.get_area_multiplier()
	var seconds: float = value("duration", 2.5) * player.stats.get_duration_multiplier()
	_door = _rule.open_trapdoor(place, width, seconds)
	if _door == null:
		return
	_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0)
	_door.enemies_left = int(value("bodies", 25.0))
	_door.pace = 40.0
	_door.landing = _hit.damage
	_door.source = definition.id
	_door.on_enemy = _on_fall
	_rule.trapdoor_shut.connect(_on_shut, CONNECT_ONE_SHOT)
	_light_edge(seconds)
	if player.traits.has(&"lord_of_the_burning_door"):
		_open_gate(seconds)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"well")
	start_cooldown()


func _physics_process(delta: float) -> void:
	super(delta)
	if _door == null:
		return
	_edge_wait -= delta
	if _edge_wait <= 0.0:
		_edge_wait = _EDGE_BEAT
		_burn_tough()


## Where the player aims, a few steps ahead at least, on open floor.
func _find_place(horde: HordeSim) -> Vector3:
	var here: Vector3 = player.global_position
	var way: Vector3 = RiftSpots.flat(SkillAim.get_ground_point(player, value("range", 14.0)) - here)
	if way.length() < _LEAST:
		way = SkillAim.get_flat_direction(player) * _LEAST
	for n in 6:
		var spot: Vector3 = here + way * (1.0 - n * 0.16)
		if horde.is_reachable(spot):
			return RiftSpots.on_floor(horde, spot)
	return RiftSpots.on_floor(horde, here)


## Called for every enemy that comes out of the air.
func _on_fall(index: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	horde.status.burn.ignite(index, _hit.status_time, _hit.status_power, definition.id)
	if _door.passed % _EMBER_EVERY == 0:
		var place: Vector3 = horde.agents.positions[index]
		FlyingEmbers.toss(self, place, RiftSpots.on_floor(horde, place), 0.55, _share_hit(_EDGE_SHARE), _EMBER_REACH, 0.4)


## Flames all around the door. They do not go through it.
func _light_edge(seconds: float) -> void:
	var hit: HitInfo = _share_hit(0.2)
	for n in _EDGE_FLAMES:
		var side: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _EDGE_FLAMES) * _door.width * 0.5
		var patch: FirePatch = FirePatches.light(self, _door.near + side, 0.62, seconds, hit)
		if patch != null:
			patch.has_crossed = true


func _burn_tough() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var reach: float = _door.width * 0.5 + 0.6
	var hit: HitInfo = _share_hit(_EDGE_SHARE)
	for index in horde.query_circle(_door.near, reach):
		if horde.is_agent_heavy(index):
			horde.damage_agent(index, hit, Vector3.ZERO)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(_door.near) <= reach + enemy.radius:
			enemy.take_hit(hit, Vector3.ZERO)


func _on_shut(portal: Portal) -> void:
	_door = null
	if not is_inside_tree() or not player.traits.has(&"rift_pyrarch"):
		return
	# Rift Pyrarch: what fell in feeds a pillar that comes back up.
	var fallen: int = mini(portal.passed, int(value("bodies", 25.0)))
	var radius: float = portal.width * 0.35 + value("pillar_body", 0.08) * fallen
	Hits.circle(self, portal.near, radius, make_hit(HitInfo.Kind.BLUNT, value("pillar", 60.0), 12.0))
	FireFx.pillar(self, portal.near, radius, 7.0, 0.8)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast")


## Lord of the Burning Door.
func _open_gate(seconds: float) -> void:
	var gate: HellgateFall = HellgateFall.new()
	gate.width = _GATE_WIDTH * player.stats.get_area_multiplier()
	gate.time_left = seconds + 1.0
	gate.hit = make_hit(HitInfo.Kind.BLUNT, value("gate", 14.0), 3.0)
	gate.floor_hit = make_hit(HitInfo.Kind.BLUNT, value("gate", 14.0) * 0.3, 0.0)
	gate.open(self, _door.far)


func _share_hit(share: float) -> HitInfo:
	return make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 2.0)
