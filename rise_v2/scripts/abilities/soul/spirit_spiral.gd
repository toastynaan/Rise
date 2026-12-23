extends Ability
## Spirit Spiral (Soul). With enemies close, spirits spiral outward from the
## player, and hurt and Mark all they pass. See SpiritDance.
##
## Values read from the data file: damage, cooldown, spirits, reach, life,
## turns, size (how close a spirit must come), and
##   dive     damage of the last dive, as a multiple (Last Breath)
##   returns  1: they wind back to the player first (Homeward)
##   scythes  1: Scythe Dance, with Death Warrant. They carry scythes, and
##            their hits are cuts
##   most     how many there are at most when the dead join (The Procession)
##   pack     1: they end as small white wolves (Snow Pack, Spirit of Winter)


func _activate() -> bool:
	if not Targeting.found(Targeting.nearest(self, global_position, value("reach", 7.0))):
		return false
	var count: int = maxi(int(value("spirits", 2.0)), 1)
	var kind: HitInfo.Kind = HitInfo.Kind.CUT if is_on("scythes") else HitInfo.Kind.BLUNT
	var hit: HitInfo = make_hit(kind, value("damage"), value("force", 2.0))
	var dive: HitInfo = null
	if value("dive") > 0.0:
		dive = make_hit(kind, value("damage") * value("dive"), 6.0)
	var turn: float = randf() * TAU
	for n in count:
		var spirit: SpiritDance.Spirit = SpiritDance.Spirit.new()
		spirit.center = global_position
		spirit.angle = turn + TAU * n / count
		spirit.life = value("life", 2.6)
		spirit.turns = value("turns", 1.5)
		spirit.reach = scaled_area(value("reach", 7.0))
		spirit.size = scaled_area(value("size", 1.0))
		spirit.returns = is_on("returns")
		spirit.stays = player.offense.double_share > 0.0
		spirit.most = int(value("most"))
		spirit.pack = is_on("pack")
		spirit.has_scythe = is_on("scythes")
		spirit.hit = hit
		spirit.dive_hit = dive
		SpiritDance.of(self).add(spirit)
	if is_on("scythes"):
		player.offense.report_cut(player.get_facing_direction(), self)
		SearingEdgeRule.leave_arc(self, global_position + Vector3.UP, scaled_area(value("reach", 7.0)) * 0.6, turn, PI, hit)
	Sfx.play(&"spell", -8.0)
	return true
