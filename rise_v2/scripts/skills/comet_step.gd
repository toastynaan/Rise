extends ManualSkill
## Comet Step, the movement skill of both Fire classes. A dash that cannot
## be hit, burns everything it passes and leaves flames behind.
##
## Values read from the data file: cooldown, distance, time, damage, force,
## ground (damage of each tick of the flames), ground_time.

const _REACH: float = 1.7
const _PATCH_GAP: float = 1.1
const _PATCH_RADIUS: float = 0.95
const _GRACE: float = 0.15

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _last_place: Vector3 = Vector3.ZERO
var _patch_left: float = 0.0
var _hit: HitInfo
var _touched: CutOnce = CutOnce.new()
var _shell: MeshInstance3D


func _ready() -> void:
	_shell = FireLook.make_visual(FireLook.funnel(), FireLook.wall(7.0, 3.0))
	_shell.top_level = true
	_shell.visible = false
	add_child(_shell)


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.24)
	_last_place = player.global_position
	_patch_left = 0.0
	_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	_hit.throws = true
	_hit.impact_damage = _hit.damage * 0.3
	_touched.forget()
	player.health.block_damage_for(_time_left + _GRACE)
	FireFx.burst(self, player.global_position + Vector3.UP * 0.8, 1.9)
	start_cooldown()
	Sfx.play(&"dash")


func ignores_crowd() -> bool:
	return _time_left > 0.0


func blocks_jump() -> bool:
	return _time_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _time_left <= 0.0:
		return velocity
	_time_left -= delta
	return _direction * value("distance", 9.0) / value("time", 0.24)


func after_move(_on_floor: bool) -> void:
	if _hit == null:
		return
	var place: Vector3 = player.global_position
	_burn_along(_last_place, place)
	_last_place = place
	if _time_left <= 0.0:
		_hit = null
		FireFx.burst(self, place + Vector3.UP * 0.5, 2.1)


## Whoever stands in the way is thrown aside, not carried along.
func _burn_along(from: Vector3, to: Vector3) -> void:
	_touched.strip(self, from, to, _REACH, _hit, (_direction + _direction.cross(Vector3.UP) * signf(randf() - 0.5) * 1.2).normalized())
	var step: float = from.distance_to(to)
	var ground_hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("ground"), 0.0)
	while _patch_left <= step:
		var place: Vector3 = from.lerp(to, _patch_left / maxf(step, 0.01))
		FirePatches.light(self, place, _PATCH_RADIUS, value("ground_time", 3.0) * player.stats.get_duration_multiplier(), ground_hit)
		_patch_left += _PATCH_GAP
	_patch_left -= step


## A tail of flame around the player while the dash lasts.
func _process(_delta: float) -> void:
	_shell.visible = _hit != null
	if _hit == null:
		return
	var back: Vector3 = -_direction
	var side: Vector3 = back.cross(Vector3.UP).normalized()
	var middle: Vector3 = player.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	_shell.global_transform = Transform3D(Basis(side * 0.95, back * 3.4, side.cross(back) * 0.95), middle + back * 1.2)
	FireLights.offer(self, middle, 5.0)
