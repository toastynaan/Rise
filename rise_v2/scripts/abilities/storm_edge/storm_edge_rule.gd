class_name StormEdgeRule
extends TraitRule
## The rule of the Storm Edge Fusion (Lightning + Blade). Runs while the
## player has the "storm_edge" trait. See LightningRules.
##
## A cut on a Shocked enemy travels along its arc: whoever the arc reaches
## is cut the same way, at 60% strength. It takes arms, legs and armor. On a
## heavy enemy or a boss it lands on an open side if there is one. A repeated
## cut is a side effect: it does not repeat, discharge or execute.
##
## ShockRules gives each arc the cut that set it off, and ShockArcs calls
## repeat() where the arc lands, through `shock.edge`, which is null without
## the Fusion.
##
## It also keeps `blades`, the swords that Thunder Verdict leaves in enemies.

const SOURCE: StringName = &"storm_edge"
const MOST_PER_SECOND: int = 20
const _SHARE: float = 0.6
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

## Repeated cuts since the level began.
var repeat_count: int = 0
var blades: DrivenBlades

var _limit: PerSecond = PerSecond.new(MOST_PER_SECOND)


## The rule, or null without the Fusion.
static func find(node: Node) -> StormEdgeRule:
	var shock: ShockRules = ShockRules.find(node)
	return shock.edge if shock != null else null


func _on_horde_ready() -> void:
	horde.status.shock.edge = self
	blades = DrivenBlades.new()
	add_child(blades)


func _end() -> void:
	if horde.status.shock.edge == self:
		horde.status.shock.edge = null


## The cut that `hit` sends along its arc, or null if it is no cut.
func copy_cut(hit: HitInfo) -> HitInfo:
	if hit == null or hit.kind != HitInfo.Kind.CUT:
		return null
	return _copy(hit)


## Cuts the enemy that an arc from `from` has reached. `cut` is from
## copy_cut().
func repeat(cut: HitInfo, from: Vector3, foe: Foe) -> void:
	if not foe.is_alive() or not _limit.claim():
		return
	repeat_count += 1
	var place: Vector3 = foe.get_position()
	var way: Vector3 = place - from
	way.y = 0.0
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	way = _find_open_side(foe, way.normalized())
	foe.strike(cut, way)
	LightningBolts.draw(horde, from + _CHEST, place + _CHEST, 0.42, 0.26, 0.15, StormSteel.TINT)
	SlashFlash.along(Level.of(horde), place + _CHEST, way.cross(Vector3.UP) + Vector3.UP * randf_range(-0.7, 0.7), 2.6, 0.085, Schools.School.LIGHTNING)


## Lightning struck the enemy with this key. See DrivenBlades.
func note_lightning(key: int) -> void:
	blades.note_lightning(key)


## The way a cut must travel to land on an open side. `way` if there is none.
func _find_open_side(foe: Foe, way: Vector3) -> Vector3:
	var index: int = foe.get_index()
	var openings: int = 0
	var yaw: float = 0.0
	if index != -1:
		openings = horde.agents.openings[index]
		yaw = horde.agents.yaws[index]
	else:
		openings = foe.get_boss().openings
		yaw = foe.get_boss().get_yaw()
	if openings == 0 or ArmorSides.is_open(openings, way, yaw):
		return way
	for side in ArmorSides.SIDE_COUNT:
		if openings & (1 << side):
			return ArmorSides.way_onto(side, yaw)
	return way


func _copy(cut: HitInfo) -> HitInfo:
	var copy: HitInfo = HitInfo.new()
	copy.kind = HitInfo.Kind.CUT
	copy.school = Schools.School.BLADE
	copy.damage = cut.damage * _SHARE
	copy.force = cut.force
	copy.lift = cut.lift
	copy.cut_height = cut.cut_height
	copy.cut_diagonal = cut.cut_diagonal
	copy.takes_arm = cut.takes_arm
	copy.takes_leg = cut.takes_leg
	copy.finds_gap = cut.finds_gap
	copy.opens_both = cut.opens_both
	copy.shreds = cut.shreds
	copy.is_secondary = true
	copy.source = SOURCE
	return copy
