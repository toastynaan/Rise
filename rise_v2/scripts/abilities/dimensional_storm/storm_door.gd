class_name StormDoor
extends Node3D
## Storm Door, what Rift Portal becomes with Dimensional Storm. Whoever
## touches the near mouth is Shocked. Those who go through then draw a bolt
## of the Fusion's rule to the far mouth. Heavy enemies and bosses stay, and
## are Shocked.
##
##   StormDoor.put_on(self, portal, 4.0, 6.0)    seconds Shocked, arc damage

const _TOUCH_TICKS: int = 12
const _RIM_TICKS: int = 9
const _RIM_HEIGHT: float = 1.15

var _portal: Portal
var _seconds: float
var _power: float
var _shock: ShockRules


static func put_on(source: Node, portal: Portal, seconds: float, power: float) -> void:
	var door: StormDoor = StormDoor.new()
	door._portal = portal
	door._seconds = seconds
	door._power = power
	door._shock = ShockRules.find(source)
	portal.on_enemy = door._on_enemy
	Level.of(source).add_child(door)


func _on_enemy(index: int) -> void:
	_shock.shock(index, _seconds, _power)


func _physics_process(_delta: float) -> void:
	if _portal.is_closed:
		queue_free()
		return
	var now: int = Engine.get_physics_frames()
	if now % _TOUCH_TICKS == 0:
		_shock_tough()
	if now % _RIM_TICKS == 0:
		_crackle()


func _shock_tough() -> void:
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(_portal.near, _portal.width * 0.5 + 1.2):
		if horde.is_agent_heavy(index) and _portal.is_touched_by(horde.agents.positions[index], horde.agents.radii[index]):
			_on_enemy(index)
	for enemy in Hits.get_big_enemies(self):
		if _portal.is_touched_by(enemy.global_position, enemy.radius):
			_shock.shock_foe(Foe.from_boss(enemy), _seconds, _power)


## A current jumps from one side of the rim to the other.
func _crackle() -> void:
	var side: Vector3 = _portal.near_way.cross(Vector3.UP) * _portal.width * 0.5
	var up: Vector3 = Vector3.UP * _RIM_HEIGHT
	var middle: Vector3 = _portal.near + up
	if _portal.is_flat:
		up = _portal.near_way * _portal.width * 0.5
		middle = _portal.near + Vector3.UP * 0.12
	var angle: float = randf() * TAU
	var from: Vector3 = middle + side * cos(angle) + up * sin(angle)
	angle += randf_range(1.2, 2.6)
	LightningBolts.draw(self, from, middle + side * cos(angle) + up * sin(angle), 0.2, 0.2, 0.4)
