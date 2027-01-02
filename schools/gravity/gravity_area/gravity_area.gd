extends Ability
## Gravity Area (Gravity). The ground around the player pulls hard: everyone in the
## circle is slowed, and hurt again and again.
##
##   gravity_area.tres   its numbers, upgrades and forms
##   look/               the circle on the ground
##
## Values read from the data file: damage, cooldown (seconds between two pulls),
## radius, slow (the share of their speed that they lose), and
##   core     how many times as hard it hurts in the inner half. 0 is off
##   floors   every this many pulls it puts light enemies on their backs. 0 is off
##   grows    the most that staying inside multiplies the damage. 0 is off

## Enemies stay heavy a little longer than it takes until the next pull.
const _WEIGHT_TIME: float = 0.25
const _CORE_SHARE: float = 0.5
## Each pull hurts this much more than the last, with Growing Weight.
const _GROWTH: float = 0.25

var _look: AreaLook
var _pulls: int = 0
## How many pulls in a row each enemy has felt, by Foe key.
var _felt: Dictionary = {}


func _physics_process(delta: float) -> void:
	super(delta)
	if _look != null:
		_look.radius = _get_radius()


func _on_upgraded() -> void:
	if _look == null:
		_look = AreaLook.new()
		_look.player = player
		add_child(_look)


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var radius: float = _get_radius()
	var hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	var plain: float = hit.damage
	var pace: float = 1.0 - clampf(value("slow"), 0.0, 0.85)
	var seconds: float = value("cooldown") / get_rate() + _WEIGHT_TIME
	var floors: int = int(value("floors"))
	_pulls += 1
	var felt: Dictionary = {}
	for index in horde.query_circle(global_position, radius):
		var serial: int = horde.agents.serials[index]
		var gap: float = horde.get_agent_position(index).distance_to(global_position)
		hit.damage = plain * _get_scale_at(gap / radius, serial, felt)
		horde.damage_agent(index, hit, Vector3.ZERO)
		if horde.get_agent_health(index) <= 0.0:
			continue
		horde.bodies.weigh_down(index, seconds, pace)
		if floors > 0 and _pulls % floors == 0 and not horde.is_agent_heavy(index):
			horde.bodies.put_down(index)
	for enemy in Hits.get_big_enemies(self):
		var away: float = enemy.get_flat_distance_to(global_position) - enemy.radius
		if away <= radius:
			hit.damage = plain * _get_scale_at(maxf(away, 0.0) / radius, -enemy.get_instance_id(), felt)
			enemy.take_hit(hit, Vector3.ZERO)
			enemy.status.weigh_down(seconds, pace)
	_felt = felt
	if felt.is_empty():
		return false
	_look.pull()
	return true


## How many times as hard it hurts an enemy. `out` is 0 in the middle and 1 at the edge.
func _get_scale_at(out: float, key: int, felt: Dictionary) -> float:
	var times: int = _felt.get(key, 0)
	felt[key] = times + 1
	var result: float = 1.0
	if value("core") > 0.0 and out <= _CORE_SHARE:
		result = value("core")
	if value("grows") > 0.0:
		result *= minf(1.0 + times * _GROWTH, value("grows"))
	return result


func _get_radius() -> float:
	return scaled_area(value("radius", 3.2))
