extends TraitRule
## Heart of the Volcano, the Ashwalker's Mythic step. At full Heat the crowd
## cannot push the player, and everything that touches them burns and is
## thrown off. Made by FireRules. It reads how hot the player is from Heat.

const _FULL: float = 0.95
## Once begun it lasts until the player has cooled to this.
const _END: float = 0.6
const _REACH: float = 1.9
const _BEAT: float = 0.3
const _DAMAGE: float = 14.0
const _FORCE: float = 9.0
const _BURN_POWER: float = 8.0

var is_active: bool = false

var _wait: float = 0.0
var _crown: MeshInstance3D
var _crowd: PlayerCrowdPush


func _ready() -> void:
	_crowd = player.get_node("CrowdPush")
	_crown = FireLook.make_visual(FireLook.tube(), FireLook.wall(9.0, 2.0))
	_crown.visible = false
	add_child(_crown)


func _end() -> void:
	_crowd.is_ignored = false


func _step(delta: float) -> void:
	var heat: Node = get_tree().get_first_node_in_group("player_heat")
	var level: float = heat.get("heat") if heat != null else 0.0
	var was_active: bool = is_active
	is_active = level >= (_END if is_active else _FULL)
	if is_active != was_active:
		_crowd.is_ignored = is_active
		if is_active:
			FireFx.burst(self, player.global_position + Vector3.UP * 0.5, 3.0)
			Sfx.play(&"blast", -4.0)
	_wait -= delta
	if is_active and _wait <= 0.0:
		_wait = _BEAT
		_burn_touching()


func _burn_touching() -> void:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, _FORCE, Schools.School.FIRE)
	hit.source = &"heart_of_the_volcano"
	hit.throws = true
	player.offense.add_status(hit, Status.Kind.BURNING, 4.0, _BURN_POWER)
	Hits.circle(self, player.global_position, _REACH, hit)


## A low crown of flame at the player's feet.
func _process(_delta: float) -> void:
	_crown.visible = is_active
	if is_active:
		var place: Vector3 = player.get_global_transform_interpolated().origin
		_crown.global_transform = Transform3D(Basis.from_scale(Vector3(1.15, 1.1, 1.15)), place + Vector3.UP * 0.55)
