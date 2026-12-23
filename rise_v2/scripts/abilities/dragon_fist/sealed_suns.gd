class_name SealedSuns
extends Node3D
## Sleeping Sun, Palm Strike with the Dragon Fist Fusion. The fire of a struck
## enemy is sealed inside it. It walks on, glowing. Then the fire leaves on
## the side that faces away from the player, or at once if it dies.
##
## Made by DragonFistRule: suns.seal(foe, seconds, burned).


class Sun:
	var foe: Foe
	var place: Vector3
	var age: float = 0.0
	var time: float
	var burned: float
	var visual: MeshInstance3D


## Sealed fire grows: it counts for this many more seconds of burning.
const _RIPENS: float = 2.0
const _MOST: int = 8
const _SIZE: float = 0.34

var rule: DragonFistRule
var _suns: Array[Sun] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func seal(foe: Foe, seconds: float, burned: float) -> bool:
	for sun in _suns:
		if sun.foe.get_key() == foe.get_key():
			sun.burned += burned
			return true
	if _suns.size() >= _MOST:
		return false
	var sun: Sun = Sun.new()
	sun.foe = foe
	sun.time = seconds
	sun.burned = burned
	sun.place = foe.get_position()
	sun.visual = FireLook.make_visual(FireLook.sphere(), FireLook.ball(3.0))
	add_child(sun.visual)
	_suns.append(sun)
	return true


func get_count() -> int:
	return _suns.size()


func _physics_process(delta: float) -> void:
	for n in range(_suns.size() - 1, -1, -1):
		var sun: Sun = _suns[n]
		sun.age += delta
		if sun.foe.is_alive():
			sun.place = sun.foe.get_position()
			if sun.age < sun.time:
				continue
		_suns.remove_at(n)
		sun.visual.queue_free()
		var away: Vector3 = RiftSpots.flat(sun.place - rule.player.global_position)
		away = away.normalized() if away.length() > 0.1 else rule.player.get_facing_direction()
		rule.throw_cone(sun.place, away, sun.burned + _RIPENS, {sun.foe.get_key(): true})
		Sfx.play(&"blast", -7.0)


func _process(_delta: float) -> void:
	for sun in _suns:
		var share: float = clampf(sun.age / sun.time, 0.0, 1.0)
		var scale_now: float = 1.0
		if sun.foe.get_boss() != null and sun.foe.is_alive():
			scale_now = sun.foe.get_boss().body_scale
		var beat: float = 1.0 + 0.18 * sin(sun.age * lerpf(8.0, 30.0, share))
		sun.visual.global_position = sun.visual.global_position.lerp(sun.place + Vector3.UP * 1.25 * scale_now, 0.5) if sun.age > 0.05 else sun.place + Vector3.UP * 1.25 * scale_now
		sun.visual.scale = Vector3.ONE * _SIZE * scale_now * (0.7 + 0.8 * share) * beat
		FireLights.offer(self, sun.place, 0.6 + 0.8 * share)
