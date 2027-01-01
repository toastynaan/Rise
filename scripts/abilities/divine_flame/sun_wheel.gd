class_name SunWheel
extends RefCounted
## Sunwheel, what Shield Throw becomes with Divine Flame: the heat of the
## barrier rides along on a ThrownShield. At every enemy it strikes some of the
## heat spills and burns those around. What is left comes home.
##
##   shield.wheel = SunWheel.load_up(self, 0.12, 1)    share, shields thrown

const SOURCE: StringName = &"sunwheel"
const _DAMAGE: float = 2.0
const _DAMAGE_PER_HEAT: float = 1.6
const _RADIUS: float = 1.7
const _FORCE: float = 2.0
## Less heat than this is not worth a fire.
const _LEAST: float = 0.4

var heat: float = 0.0
var share: float = 0.12


static func load_up(source: Node, spill_share: float, shields: int) -> SunWheel:
	var wheel: SunWheel = SunWheel.new()
	wheel.share = spill_share
	var rule: DivineFlameRule = DivineFlameRule.find(source)
	if rule != null:
		wheel.heat = rule.heat / shields
		rule.heat -= wheel.heat
	return wheel


## A rim of flame around the shield, brighter with more heat.
func show_on(shield: Node3D, size: float) -> void:
	var look: ShaderMaterial = FireLook.wall(9.0, 4.0, 0.4)
	FireLook.make_holy(look)
	look.set_shader_parameter("opacity", 0.75)
	look.set_shader_parameter("speed", 4.0)
	var rim: MeshInstance3D = FireLook.make_visual(FireLook.tube(), look)
	rim.scale = Vector3(0.75, 0.55, 0.75) * size
	rim.position = Vector3.UP * 0.12
	shield.add_child(rim)


func spill(shield: Node3D, foe: Foe) -> void:
	var player: PlayerController = PlayerController.find(shield)
	var spilled: float = minf(heat, maxf(heat * share, _LEAST))
	heat -= spilled
	var place: Vector3 = foe.get_position()
	var hit: HitInfo = DivineFlameRule.make_hit(player, SOURCE, _DAMAGE + spilled * _DAMAGE_PER_HEAT, _FORCE)
	if spilled < _LEAST:
		foe.strike(hit, Vector3.ZERO)
		FireFx.embers(shield, place + Vector3.UP)
		return
	Hits.circle(shield, place, _RADIUS, hit)
	FireFx.ring(shield, place, _RADIUS)
	FireFx.embers(shield, place + Vector3.UP)


func bring_home(shield: Node3D) -> void:
	var rule: DivineFlameRule = DivineFlameRule.find(shield)
	if rule != null:
		rule.add_heat(heat)
	heat = 0.0
