extends LightningMove
## Chain Lightning: one bolt leaps from the player's hand to the nearest enemy and
## stays on it for a moment. Upgrades add more bolts, each at an enemy of its own. With
## others it jumps on from enemy to enemy, one
## jump a tick. No enemy is struck twice by one cast.
##
##   chain_lightning.tres    its numbers, upgrades and forms
##   chain_run.gd            one current on its way
##   chain_cast.gd           what the currents of one cast share
##
## Values read from the data file, besides those in LightningMove: cooldown,
## range, jumps, jump_range, chains (bolts at once, each at another enemy), keep
## (the share of its strength that a chain has after each jump), peak (most it can
## grow to, in times the first strike), seeks (1: looks for Shocked enemies first,
## and those cost no jump), circuit (1: leaps back to the player at the end and out
## again), living (jumps it can make while a fresh enemy is in reach. 0 is off),
## grid (strength of the last strike along the whole line. 0 is off).
##
## With a Fusion: wire (Hot Wire: seconds that beams stay, see PlasmaRule),
## conducts (Red Conductor: enemies it can reach along spilled blood), departed
## (Line of the Departed: souls it takes along, see SpiritCurrent).

## Extra jumps that each jump rank adds to a Living Current.
const _LIVING_PER_RANK: int = 2


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 12.0)
	var start: Vector3 = LightningRods.next(self, global_position)
	var first: Foe = null
	if Targeting.found(start):
		first = LightningTargets.nearest(self, start, LightningRods.CROWD_REACH)
	else:
		first = _find_first(reach, {})
	if first == null:
		return false
	var cast: ChainCast = _make_cast()
	var own: int = int(value("chains", 1.0))
	for n in own + get_extra_count():
		set_share(n, own)
		if n > 0:
			first = _find_first(reach, cast.struck)
		var through: Foe = Portals.strike_through(self, cast.struck) if first != null else null
		if through != null:
			_start_run(cast, through, through.get_position())
		elif first != null:
			_start_run(cast, first)
	shot_share = 1.0
	Sfx.play(&"bolt", -4.0)
	return true


func _find_first(reach: float, struck: Dictionary) -> Foe:
	if is_on("seeks"):
		var shocked: Foe = LightningTargets.nearest(self, global_position, reach, struck, true)
		if shocked != null:
			return shocked
	return LightningTargets.nearest(self, global_position, reach, struck)


func _make_cast() -> ChainCast:
	var cast: ChainCast = ChainCast.new()
	cast.has_circuit = is_on("circuit")
	if value("living") > 0.0:
		cast.living_left = int(value("living")) + _LIVING_PER_RANK * int(_steps.get("jumps", 0))
	cast.spirits = SpiritCurrent.make(self, int(value("departed")), value("damage"))
	cast.wire_time = value("wire") * player.stats.get_duration_multiplier()
	if value("grid") > 0.0:
		cast.grid_hit = make_strike(value("grid"))
	return cast


func _start_run(cast: ChainCast, first: Foe, from: Vector3 = Vector3.INF) -> void:
	var run: ChainRun = ChainRun.new()
	run.cast = cast
	run.player = player
	run.hand = get_hand
	run.jumps = int(value("jumps"))
	run.jump_range = value("jump_range", 4.5)
	run.first_range = value("range", 12.0)
	run.keep = value("keep", 0.85)
	run.peak = value("peak", 3.0)
	run.seeks = is_on("seeks")
	run.blood_left = int(value("conducts"))
	run.hit = make_strike()
	Level.of(self).add_child(run)
	run.begin(first, from)
