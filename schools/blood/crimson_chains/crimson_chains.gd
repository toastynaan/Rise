extends Ability
## Crimson Chains: shoots a barbed chain at the nearest enemy. It nails them to the spot
## and hurts them for as long as it holds.
##
##   crimson_chains.tres    its numbers, upgrades and forms
##   chain_hook.gd          one chain: how it flies and how it holds
##   look/                  the chains round a body, and the heart of Heartstring
##
## Values read from the data file: damage (each second), cooldown, range, chains,
## duration, greedy (1: takes the next enemy when one dies), shares (One Flesh:
## share of the damage that goes to the others), leash (1: Short Leash), razor
## (Razor Links: share of the damage for those who run into a chain), bursts
## (Heartstring: damage for each wound when the time is up).
##
## Its forms can all be on at the same time.

const _HAND: Vector3 = Vector3(0.35, 1.2, 0.5)

## All that are out, of this volley and the last ones.
var _hooks: Array[ChainHook] = []


## Extra projectiles are further chains.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = maxi(int(value("chains", 1.0)), 1)
	var taken: Dictionary = _get_held()
	var volley: Array[ChainHook] = []
	for n in own + get_extra_count():
		var prey: Prey = Prey.nearest(self, global_position, value("range", 13.0), taken)
		if prey == null:
			break
		taken[prey.key] = true
		set_share(n, own)
		volley.append(_shoot(prey))
	shot_share = 1.0
	for hook in volley:
		hook.volley = volley
	_hooks.append_array(volley)
	if volley.is_empty():
		return false
	Sfx.play(&"grasp", -4.0)
	return true


## Those who hang on a chain already. One chain is enough for anybody.
func _get_held() -> Dictionary:
	var held: Dictionary = {}
	# Backward, and by number: one that is gone must not be touched.
	for n in range(_hooks.size() - 1, -1, -1):
		if not is_instance_valid(_hooks[n]) or _hooks[n].state == ChainHook.State.GONE:
			_hooks.remove_at(n)
		else:
			held[_hooks[n].prey.key] = true
	return held


func _shoot(prey: Prey) -> ChainHook:
	var way: Vector3 = (prey.get_place() - global_position).slide(Vector3.UP)
	way = way.normalized() if way.length() > 0.1 else player.get_facing_direction()
	var hook: ChainHook = ChainHook.new()
	hook.player = player
	hook.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * ChainHook.WOUND_GAP, 0.0)
	hook.duration = value("duration", 3.5) * player.stats.get_duration_multiplier()
	hook.is_greedy = is_on("greedy")
	hook.shares = value("shares")
	hook.is_short = is_on("leash")
	if value("razor") > 0.0:
		hook.razor_hit = make_lasting_hit(HitInfo.Kind.CUT, value("damage") * value("razor"), 0.0)
	if value("bursts") > 0.0:
		hook.on_burst = _burst
	Level.of(self).add_child(hook)
	hook.global_position = global_position + Vector3.UP * _HAND.y + way * _HAND.z + way.cross(Vector3.UP) * _HAND.x
	hook.shoot(prey)
	return hook


## Heartstring: the chains are torn out, and every wound with them.
func _burst(prey: Prey) -> void:
	var place: Vector3 = prey.get_place() + Vector3.UP * prey.get_size()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("bursts"), 0.0)
	prey.burst(maxf(hit.damage, hit.wound_damage), 0.0, definition.id)
	SpikeBurst.star(self, place, 1.0)
	BloodSplash.hit(self, place, Vector3.UP, 1.3)
	Sfx.play(&"impact", -6.0)
