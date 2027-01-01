class_name RisingTower
extends BreakableWall
## A tower that comes apart upward. When its foot breaks, its floors let go of
## each other and float up, turning. They hang there for a moment. Then they
## come down around it, one after the other, on whoever stands there. They
## never hurt the player.
##
## Its origin is the middle of its foot.

const FLOORS: int = 5
const _FLOOR_HEIGHT: float = 3.1
const _RADIUS: float = 2.7
const _RISE_SECONDS: float = 1.7
const _HANG_SECONDS: float = 0.9
const _BETWEEN: float = 0.28
const _FALL_SECONDS: float = 0.55
const _LAND_REACH: float = 3.6
const _SHARE: float = 0.9
const _LAND_FORCE: float = 18.0
const _FIND: int = 6

var _parts: Array[MeshInstance3D] = []


func _init() -> void:
	size = Vector3(_RADIUS * 1.85, _FLOOR_HEIGHT * FLOORS, _RADIUS * 1.85)
	break_force = 13.0


func _build_chunk_meshes() -> void:
	for n in FLOORS:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = _make_floor(n)
		part.material_override = AstralLook.get_marble(0.9)
		part.position.y = n * _FLOOR_HEIGHT
		part.rotation.y = n * 0.35
		add_child(part)
		_parts.append(part)


func _get_dust_color() -> Color:
	return AstralLook.DUST


func _throw_pieces(origin: Vector3, force: float) -> void:
	RockPieces.throw(self, global_position + Vector3.UP * 1.5, 1.8, 10, (global_position - origin).slide(Vector3.UP).normalized() * force * 0.4, AstralLook.get_marble(0.9))
	_parts[0].hide()
	Sfx.play(&"spell")
	for n in range(1, FLOORS):
		_send_up(_parts[n], n)


func _send_up(part: MeshInstance3D, n: int) -> void:
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var angle: float = n * 2.4 + global_position.x
	var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * (3.0 + n * 1.5)
	var tween: Tween = create_tween()
	tween.set_parallel()
	tween.tween_property(part, "position", part.position + out * 0.7 + Vector3.UP * (3.0 + n * 1.6), _RISE_SECONDS + n * 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "rotation", part.rotation + Vector3(0.5 * cos(angle), 1.2, 0.5 * sin(angle)), _RISE_SECONDS + _HANG_SECONDS + n * _BETWEEN)
	tween.chain().tween_interval(_HANG_SECONDS + n * _BETWEEN)
	tween.chain().tween_callback(_drop.bind(part, out))


func _drop(part: MeshInstance3D, out: Vector3) -> void:
	var place: Vector3 = global_position + out
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		place.y = horde.nav.height_at(place)
	Telegraph.circle(Level.of(self), place, _LAND_REACH, _FALL_SECONDS, AstralLook.GOLD)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(part, "global_position", place, _FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(part, "rotation:x", part.rotation.x + 1.2, _FALL_SECONDS)
	tween.chain().tween_callback(_land.bind(part, place))


func _land(part: MeshInstance3D, place: Vector3) -> void:
	part.hide()
	Crush.line(self, place, place, _LAND_REACH, _SHARE, &"falling_tower", {}, 11.0)
	RockPieces.throw(self, place + Vector3.UP, 1.5, 7, Vector3.ZERO, AstralLook.get_marble(0.9))
	ForestRemains.scatter(self, place, 5.0, 8)
	DustClouds.puff(self, place + Vector3.UP * 0.6, 2.4, AstralLook.DUST)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -6.0)
	Destruction.blast(get_tree(), place + Vector3.UP, 2.6, _LAND_FORCE)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(place, _FIND, 3)


## Drums with windows of dark, and a broken crown on the last one.
func _make_floor(n: int) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var radius: float = _RADIUS * (1.0 - 0.075 * n)
	blocks.add_drum(Vector3.DOWN * 0.3, radius, radius * 0.95, _FLOOR_HEIGHT + 0.05, 10)
	blocks.add_drum(Vector3.UP * (_FLOOR_HEIGHT - 0.5), radius * 1.10, radius * 1.10, 0.34, 10)
	for side in 5:
		var angle: float = TAU * side / 5.0
		blocks.add_box(Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.97 + Vector3.UP * 1.2, Vector3(0.42, 2.3, 0.62), Basis(Vector3.UP, -angle))
	if n == FLOORS - 1:
		for side in 5:
			var angle: float = TAU * (side + 0.5) / 7.0
			blocks.add_box(Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.86 + Vector3.UP * (_FLOOR_HEIGHT + 0.6), Vector3(0.5, 1.6 + 0.7 * sin(side * 2.0), 0.9), Basis(Vector3.UP, -angle))
	return blocks.make()
