extends Ability
## Flying Sword (Blade). A sword hangs in the air beside the swordsman and guards
## them. Whoever comes close, it flies at, cuts through, and comes back.
##
##   flying_sword.tres    its numbers, upgrades and forms
##   guard_sword.gd       one sword: how it hangs, flies and swings
##
## Values read from the data file: damage, cooldown (between two flights), reach
## (how close enemies must come), speed, swords, size (length of a blade),
## width (how far to each side it cuts).
## Switches the tiers set:
##   restless      Restless: how many times in a row a kill sends it on at once
##   weaves        Weaving Steel: how many more enemies each flight goes through
##   dance_every   Dance of Steel: every so many flights the swords sweep round
##                 the swordsman
##   dance_damage  what that sweep deals, in times the damage
##
## Extra projectiles are further swords.

const _CUT_FORCE: float = 3.5
## Where the swords hang, seen from the feet: to the side, up and behind. Each
## further pair hangs further out.
const _PLACE: Vector3 = Vector3(0.95, 1.35, 0.25)
const _PLACE_STEP: Vector3 = Vector3(0.5, 0.3, 0.3)
const _SPREAD: float = 1.0
const _DANCE_RADIUS: float = 0.8

var _swords: Array[GuardSword] = []
var _flights: int = 0
## How often in a row each sword has been sent on by a kill.
var _rows: Dictionary = {}


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	_keep_count()
	var forward: Vector3 = player.get_facing_direction()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	for n in _swords.size():
		var place: Vector3 = _PLACE + _PLACE_STEP * (n / 2)
		# Right and left in turn.
		var side: float = 1.0 - 2.0 * (n % 2)
		_swords[n].hang(player.global_position + right * place.x * side + Vector3.UP * place.y - forward * place.z, forward, delta)
	super(delta)


func _on_upgraded() -> void:
	# They may have another size or colour now.
	for sword in _swords:
		sword.queue_free()
	_swords.clear()


func _keep_count() -> void:
	var wanted: int = int(value("swords", 1.0)) + get_extra_count()
	while _swords.size() > wanted:
		_swords.pop_back().queue_free()
	while _swords.size() < wanted:
		var sword: GuardSword = GuardSword.new()
		sword.length = scaled_area(value("size", 1.55))
		sword.half_width = scaled_area(value("width", 0.9))
		sword.speed = value("speed", 26.0)
		sword.school = BladePaint.of(self)
		sword.make_hit = _make_cut.bind(_swords.size())
		sword.landed.connect(_on_landed.bind(sword))
		add_child(sword)
		sword.global_position = player.global_position + Vector3.UP * _PLACE.y
		sword.appear()
		_swords.append(sword)


func _activate() -> bool:
	var has_flown: bool = false
	var resting: Array[GuardSword] = _swords.filter(func(sword: GuardSword) -> bool: return sword.is_hanging())
	var foes: Array[Foe] = _find_foes(resting.size())
	for n in mini(resting.size(), foes.size()):
		_rows[resting[n]] = 0
		_send(resting[n], foes[n])
		has_flown = true
	if has_flown:
		_flights += 1
		player.offense.report_cut((foes[0].get_position() - global_position).slide(Vector3.UP).normalized(), self)
		if value("dance_every") > 0.0 and _flights % int(value("dance_every")) == 0:
			_dance()
	return has_flown


func _find_foes(count: int) -> Array[Foe]:
	return BladeTargets.nearest(self, global_position, scaled_area(value("reach", 4.5)), count, _SPREAD)


## Sends a sword at `foe`, and on through those beside them.
func _send(sword: GuardSword, foe: Foe) -> void:
	var targets: Array[Foe] = [foe]
	var more: int = int(value("weaves"))
	if more > 0:
		for other in BladeTargets.nearest(self, foe.get_position(), value("reach", 4.5), more + 1, _SPREAD):
			if other.get_key() != foe.get_key() and targets.size() <= more:
				targets.append(other)
	sword.fly(targets)


## Restless: after a kill it looks for the next one at once.
func _on_landed(has_killed: bool, sword: GuardSword) -> void:
	if not has_killed or int(_rows.get(sword, 0)) >= int(value("restless")):
		return
	var foes: Array[Foe] = _find_foes(1)
	if not foes.is_empty():
		_rows[sword] = int(_rows.get(sword, 0)) + 1
		_send(sword, foes[0])


func _make_cut(number: int) -> HitInfo:
	set_share(number, int(value("swords", 1.0)))
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	shot_share = 1.0
	return hit


## Dance of Steel: one sweep round the swordsman.
func _dance() -> void:
	var sweep: BladeSweep = BladeSweep.new()
	sweep.radius = scaled_area(value("reach", 4.5)) * _DANCE_RADIUS
	sweep.half_angle = PI
	sweep.weight = 1.2
	sweep.school = BladePaint.of(self)
	add_child(sweep)
	sweep.position = Vector3.UP
	sweep.start(player.get_facing_direction(), make_hit(HitInfo.Kind.CUT, value("damage") * value("dance_damage", 1.0), _CUT_FORCE))
	Sfx.play(&"blade_sweep", -5.0)
