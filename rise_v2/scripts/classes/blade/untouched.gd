extends TraitRule
## Untouched (Bladedancer, Rare). After a few seconds without being hit,
## every cut lands a second time from the other side. A hit ends it. Two
## swords standing at the player's back show that it is on.
##
## With the "parting_gift" trait (Epic) the hit that ends it sets off
## Sheathe for free.

const _WAIT: float = 5.0
const _GIFT_PAUSE: float = 20.0

var _time_untouched: float = 0.0
var _gift_wait: float = 0.0
var _swords: Node3D


func _ready() -> void:
	player.health.damaged.connect(_on_player_hurt)


func _exit_tree() -> void:
	super()
	_set_active(false)


func _step(delta: float) -> void:
	_gift_wait -= delta
	_time_untouched += delta
	if _time_untouched >= _WAIT and not player.offense.cuts_strike_back:
		_set_active(true)
		Sfx.play(&"slash", -6.0)
	if _swords != null:
		var facing: Vector3 = player.get_facing_direction()
		var back: Vector3 = player.global_position - facing * 0.45 + Vector3.UP * 1.35
		_swords.look_at_from_position(back, back + facing)


func _on_player_hurt(_amount: float) -> void:
	_time_untouched = 0.0
	if not player.offense.cuts_strike_back:
		return
	_set_active(false)
	if player.traits.has(&"parting_gift") and _gift_wait <= 0.0:
		var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
		if skill != null and skill.has_method(&"cut_passed") and skill.call(&"cut_passed"):
			_gift_wait = _GIFT_PAUSE


func _set_active(is_on: bool) -> void:
	player.offense.cuts_strike_back = is_on
	if is_on:
		_swords = Node3D.new()
		_swords.top_level = true
		add_child(_swords)
		for side: float in [-1.0, 1.0]:
			var sword: MeshInstance3D = SwordMesh.make_phantom()
			sword.rotation = Vector3(-PI * 0.5, 0.0, 0.5 * side)
			sword.position = Vector3(0.22 * side, 0.0, 0.0)
			_swords.add_child(sword)
	elif _swords != null:
		_swords.queue_free()
		_swords = null
