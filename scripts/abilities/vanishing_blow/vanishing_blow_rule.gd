class_name VanishingBlowRule
extends TraitRule
## The rule of the Vanishing Blow Fusion (Void + Ki). Runs while the player
## has the "vanishing_blow" trait. See KiRules.
##
## A heavy blow knocks normal enemies out of the world for two seconds. Their
## outlines stay. See Outlines. On a heavy enemy or a boss the fist itself
## stays and lands again. See LateFists.
##
##   VanishingBlowRule.find(self)     null without the Fusion
##   rule.outlines, rule.fists
##
## Class step handled here: left_standing. Each outline punches the first
## enemy that comes near it, once. blow_from_nowhere is in shattered_air.gd.

const GROUP: String = "vanishing_blow_rule"
const SOURCE: StringName = &"vanishing_blow"
const _PRESS_WORTH: float = 4.0
const _STANDING_REACH: float = 1.9
const _STANDING_WORTH: float = 1.5
## An outline looks around every so many ticks.
const _LOOK_EVERY: int = 6
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var outlines: Outlines
var fists: LateFists
var corners: OpenCorners

var _ki: KiRules
var _view: OutlineView


static func find(node: Node) -> VanishingBlowRule:
	return node.get_tree().get_first_node_in_group(GROUP) as VanishingBlowRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	outlines = Outlines.new(horde, _ki)
	corners = OpenCorners.new(horde)
	fists = LateFists.new()
	fists.ki = _ki
	Level.of(horde).add_child(fists)
	_view = OutlineView.new()
	_view.outlines = outlines
	Level.of(horde).add_child(_view)
	_ki.heavy_landed.connect(_on_heavy)


func _step(delta: float) -> void:
	outlines.damage = _ki.get_punch_damage() * _PRESS_WORTH
	outlines.step(delta)
	corners.step(player)
	if player.traits.has(&"left_standing") and Engine.get_physics_frames() % _LOOK_EVERY == 0:
		_let_outlines_punch()


func _on_heavy(blow: HeavyBlow) -> void:
	for foe in blow.foes:
		if not foe.is_alive():
			continue
		var index: int = foe.get_index()
		if index == -1 or horde.is_agent_heavy(index):
			fists.leave(foe, blow.way, blow.hit.damage)
		else:
			outlines.take(index)


func _let_outlines_punch() -> void:
	for outline in outlines.all:
		if outline.has_punched:
			continue
		var foe: Foe = LightningTargets.nearest(self, outline.place, _STANDING_REACH)
		if foe == null:
			continue
		outline.has_punched = true
		var way: Vector3 = RiftSpots.flat(foe.get_position() - outline.place)
		way = way.normalized() if way.length_squared() > 0.01 else Vector3.FORWARD
		outline.yaw = atan2(-way.x, -way.z)
		var hit: HitInfo = _ki.make_hit(&"left_standing", _ki.get_punch_damage() * _STANDING_WORTH, 0.0)
		hit.is_secondary = true
		KiFx.punch(self, outline.place + _CHEST, foe.get_position() + _CHEST, 0.9, false)
		foe.strike(hit, way)


func _end() -> void:
	outlines.let_out()
	if is_instance_valid(_ki) and _ki.heavy_landed.is_connected(_on_heavy):
		_ki.heavy_landed.disconnect(_on_heavy)
	for node: Node in [fists, _view]:
		if is_instance_valid(node):
			node.queue_free()
