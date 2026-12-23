extends Ability
## Soul Chains (Soul). Shackles the toughest enemy near to others around it.
## What one of them suffers partly reaches the others. See SoulChain.
##
## Values read from the data file: cooldown, damage (of the shackles as they
## close), targets (enemies besides the tough one), share, duration, range,
## reach (how far from the tough one the others may stand), and
##   snaps   shackles that close on another when a prisoner dies (Open Shackle)
##   leash   meters a prisoner may be from the tough one (Dead Weight)
##   moves   1: goes over to the next tough enemy, once (Next in Line)
##   bolted  1: the chain is bolted to the hole (Devouring Abyss). See
##           AnchorChain
##   fate    1: an execution on the chain takes them all (One Fate)
##   ice     1: Frozen prisoners weigh the tough one down (Frozen Shackles,
##           Spirit of Winter)
##   loose   1: the shackles go with the soul of the tough one (Loose Anchor,
##           an Out of Body transformation)
##   gang    1: the shackled dead get up and turn on the tough one (Chain
##           Gang, a Death Dominion transformation)


func _activate() -> bool:
	var foe: Foe = LightningTargets.toughest(self, global_position, value("range", 12.0), SoulChain.get_bound(self))
	if foe == null:
		return false
	var chain: SoulChain = SoulChain.new()
	chain.anchor = foe
	chain.most = maxi(int(value("targets", 5.0)), 1)
	chain.share = value("share", 0.33)
	chain.seconds = value("duration", 5.0) * player.stats.get_duration_multiplier()
	chain.reach = scaled_area(value("reach", 5.0))
	chain.snaps_left = int(value("snaps"))
	chain.leash = value("leash")
	chain.can_move = is_on("moves")
	chain.is_loose = is_on("loose")
	if is_on("gang"):
		chain.gang = ChainGang.new()
	chain.has_one_fate = is_on("fate")
	chain.has_ice = is_on("ice")
	if is_on("bolted"):
		chain.bolt = AnchorChain.make(self)
	chain.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	Level.of(self).add_child(chain)
	Sfx.play(&"spell", -6.0)
	return true
