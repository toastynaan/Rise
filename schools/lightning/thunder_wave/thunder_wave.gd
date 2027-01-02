extends LightningMove
## Thunder Wave: lightning runs over the ground at the nearest enemy. It climbs up
## the first one it meets and holds it for a long time. Of all Lightning moves this
## one stuns the longest and burns the hottest.
##
##   thunder_wave.tres    its numbers, upgrades and forms
##   wave_front.gd        one wave: how it runs, whom it takes, what it looks like
##
## Values read from the data file, besides those in LightningMove: cooldown,
## range, speed, half_width, pierce (enemies one wave takes), waves (how many run
## at once, side by side in a fan).

const _FAN: float = 0.42
const _START: float = 0.7


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var foe: Foe = LightningTargets.nearest(self, global_position, value("range", 11.0))
	if foe == null:
		return false
	var way: Vector3 = (foe.get_position() - global_position).slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var own: int = int(value("waves", 1.0))
	for n in own + get_extra_count():
		set_share(n, own)
		_send(way.rotated(Vector3.UP, _FAN * get_fan_place(n, own)))
	shot_share = 1.0
	Sfx.play(&"bolt", -5.0)
	return true


func _send(way: Vector3) -> void:
	var front: WaveFront = WaveFront.new()
	front.way = way
	front.speed = value("speed", 15.0)
	front.reach = value("range", 11.0) + 2.0
	front.half_width = scaled_area(value("half_width", 0.8))
	front.takes = int(value("pierce", 1.0))
	front.hit = make_strike()
	Level.of(self).add_child(front)
	front.global_position = global_position + way * _START
