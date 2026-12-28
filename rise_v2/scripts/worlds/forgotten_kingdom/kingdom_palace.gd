class_name KingdomPalace
extends Node3D
## The palace of the last king, over the way down. It is the largest thing in
## the kingdom and seen from nearly everywhere: a broken dome between towers,
## and a gate as high as a house, out of which cold light climbs. The caves
## are down there. It never breaks.
##
## Add it at the foot of its front. It faces +Z, to the south. `sun_way` points
## to the sun.

const _SHADER: Shader = preload("res://shaders/forgotten_kingdom_palace.gdshader")
const _GATE_HALF: float = 7.4
const _GATE_SPRING: float = 13.0
const _DOME_FOOT: float = 38.0
const _DOME_REACH: float = 17.0
const _RIBS: int = 12
## Ribs between which the shell of the dome still hangs.
const _SHELLS: Array[int] = [0, 1, 4, 5, 6, 7, 10]
## For each tower: x, z, half its width, its height and whether its roof stands.
const _TOWERS: Array[Array] = [
	[-25.0, -4.0, 5.0, 58.0, true], [25.0, -4.0, 5.0, 45.0, false], [-47.0, -9.0, 4.2, 38.0, false], [49.0, -9.0, 4.4, 50.0, true],
	[-13.5, 1.5, 2.6, 30.0, true], [13.5, 1.5, 2.6, 30.0, true]]
const _DOOM_SECONDS: float = 3.5

var mood: WorldMood
var sun_way: Vector3 = Vector3(-0.5, 0.5, 0.6)

var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	# Its shader knows no light, so the sun is already in the colour.
	_add(_make_stone(), mood.rock_color.lerp(mood.sun_color, 0.45), mood.rock_dark.lerp(mood.ambient_color, 0.25))
	_add(_make_copper(), KingdomLook.COPPER, KingdomLook.COPPER.darkened(0.45))
	_add(_make_hollows(), Color(0.10, 0.20, 0.24), Color(0.10, 0.17, 0.21))
	_connect.call_deferred()


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase == RunDirector.Phase.BREACH:
		create_tween().tween_method(_set_doom, 0.0, 0.8, _DOOM_SECONDS)


func _set_doom(share: float) -> void:
	for material in _materials:
		material.set_shader_parameter("doom", share)


func _add(mesh: Mesh, color: Color, dark: Color) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter("stone_color", color)
	material.set_shader_parameter("dark_color", dark)
	material.set_shader_parameter("mist_color", mood.mist_color.lerp(mood.far_color, 0.55))
	material.set_shader_parameter("cold_color", KingdomLook.COLD)
	material.set_shader_parameter("sun_way", sun_way)
	_materials.append(material)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _make_stone() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	_lay_gate(blocks)
	# The hall behind the gate, its attic, and the drum below the dome.
	blocks.add_box(Vector3(0.0, 24.0, -17.0), Vector3(44.0, 26.0, 26.0))
	blocks.add_box(Vector3(0.0, 37.0, -17.0), Vector3(47.0, 1.6, 29.0))
	blocks.add_drum(Vector3(0.0, 33.0, -17.0), _DOME_REACH + 1.0, _DOME_REACH + 0.4, _DOME_FOOT - 33.0 + 2.5, 24)
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 14.8, 6.0, -13.0), Vector3(14.6, 24.0, 22.0))
		_lay_wing(blocks, side)
	for tower: Array in _TOWERS:
		_lay_tower(blocks, tower)
	for n in _RIBS:
		_lay_rib(blocks, n)
	blocks.add_drum(Vector3(0.0, _DOME_FOOT + 20.6, -17.0), 3.6, 3.2, 2.0, 12)
	return blocks.make()


## Two piers, a round arch with large stones, and a stepped gable over it.
func _lay_gate(blocks: MeshBlocks) -> void:
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * (_GATE_HALF + 1.9), _GATE_SPRING * 0.5 - 4.0, 0.0), Vector3(3.8, _GATE_SPRING + 8.0, 5.0))
		blocks.add_box(Vector3(side * (_GATE_HALF + 1.7), _GATE_SPRING, 0.1), Vector3(4.6, 1.2, 5.8))
	for n in 13:
		var angle: float = PI * (n + 0.5) / 13.0
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0) * (_GATE_HALF + 1.5)
		blocks.add_box(Vector3(0.0, _GATE_SPRING, 0.3) + out, Vector3(3.2, (_GATE_HALF + 2.0) * PI / 13.0 * 1.02, 5.2 + 0.5 * (n % 2)), Basis(Vector3.BACK, angle))
	for n in 4:
		blocks.add_box(Vector3(0.0, 24.6 + n * 2.2, -1.2), Vector3(25.0 - n * 5.4, 2.4, 4.0))
	blocks.add_box(Vector3(0.0, 24.0, -1.0), Vector3(27.0, 1.0, 5.0))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 10.8, 18.6, -1.6), Vector3(5.0, 11.0, 3.4))


## A long front with tall buttresses that ends in steps where it has fallen.
func _lay_wing(blocks: MeshBlocks, side: float) -> void:
	for n in 5:
		var height: float = 23.0 - 1.4 * (n % 2)
		if side > 0.0 and n == 3:
			height = 13.0
		blocks.add_box(Vector3(side * (30.0 + n * 6.0), height * 0.5 - 4.0, -9.0), Vector3(6.05, height + 8.0, 12.0))
		blocks.add_box(Vector3(side * (27.2 + n * 6.0), height * 0.42 - 4.0, -1.8), Vector3(1.5, height * 0.84 + 8.0, 3.6))
		blocks.add_box(Vector3(side * (30.0 + n * 6.0), height + 0.2, -9.0), Vector3(6.4, 0.9, 13.2))
	blocks.add_box(Vector3(side * 58.0, 5.0, -8.0), Vector3(14.0, 18.0, 10.0))


func _lay_tower(blocks: MeshBlocks, tower: Array) -> void:
	var foot: Vector3 = Vector3(tower[0], -4.0, tower[1])
	var reach: float = tower[2]
	var height: float = tower[3]
	blocks.add_drum(foot, reach * 1.12, reach, height * 0.6 + 4.0, 8)
	blocks.add_drum(foot + Vector3.UP * (height * 0.6 + 4.0), reach * 1.16, reach * 1.16, 1.0, 8)
	blocks.add_drum(foot + Vector3.UP * (height * 0.6 + 5.0), reach * 0.9, reach * 0.84, height * 0.16, 8)
	if tower[4]:
		blocks.add_drum(foot + Vector3.UP * (height * 0.76 + 5.0), reach * 1.05, reach * 1.05, 0.9, 8)
		return
	# Broken off, with one side higher than the other.
	for n in 5:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 8.0) * reach * 0.6
		blocks.add_box(foot + Vector3.UP * (height * 0.76 + 6.0 + 1.3 * n * 0.7) + out, Vector3(reach * 0.7, 3.0 + 1.6 * n, reach * 0.62), Basis(Vector3.UP, -TAU * n / 8.0))


func _get_dome_point(rib: float, share: float) -> Vector3:
	var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * rib / _RIBS)
	return Vector3(0.0, _DOME_FOOT + sin(share * PI * 0.5) * 21.0, -17.0) + out * lerpf(_DOME_REACH, 3.2, 1.0 - cos(share * PI * 0.5))


## The ribs of the dome stand even where its shell is gone. Two are broken.
func _lay_rib(blocks: MeshBlocks, n: int) -> void:
	var parts: int = 6
	if n == 2 or n == 9:
		parts = 3
	for part in parts:
		blocks.add_limb(_get_dome_point(n, part / 6.0), _get_dome_point(n, (part + 1) / 6.0), 0.9 - 0.06 * part, 0.84 - 0.06 * part, 5)


func _make_copper() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for n in _SHELLS:
		for part in 6:
			if (n == 1 and part > 2) or (n == 4 and part < 1):
				continue
			var a: Vector3 = _get_dome_point(n, part / 6.0)
			var b: Vector3 = _get_dome_point(n + 1, part / 6.0)
			var c: Vector3 = _get_dome_point(n + 1, (part + 1) / 6.0)
			var d: Vector3 = _get_dome_point(n, (part + 1) / 6.0)
			# Seen from both sides, because the sky shows through the gaps.
			for corner: Vector3 in [a, b, c, a, c, d, a, c, b, a, d, c]:
				tool.add_vertex(corner)
	tool.generate_normals()
	var mesh: ArrayMesh = tool.commit()
	var roofs: MeshBlocks = MeshBlocks.new()
	for tower: Array in _TOWERS:
		if tower[4]:
			var foot: Vector3 = Vector3(tower[0], 1.9 + tower[3] * 0.76, tower[1])
			roofs.add_drum(foot, tower[2] * 1.2, tower[2] * 0.5, tower[3] * 0.12, 8)
			roofs.add_drum(foot + Vector3.UP * tower[3] * 0.12, tower[2] * 0.5, 0.05, tower[3] * 0.16, 8)
	roofs.add_drum(Vector3(0.0, _DOME_FOOT + 22.6, -17.0), 3.4, 1.2, 2.4, 12)
	roofs.add_drum(Vector3(0.0, _DOME_FOOT + 25.0, -17.0), 0.7, 0.05, 8.0, 6)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, roofs.make().surface_get_arrays(0))
	return mesh


## Windows and arches: only darker shapes on the front, with cold light in
## them near the gate.
func _make_hollows() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		for n in 5:
			var x: float = side * (30.2 + n * 6.0)
			if side > 0.0 and n == 3:
				continue
			blocks.add_box(Vector3(x, 12.5, -2.95), Vector3(2.0, 9.0, 0.3))
			blocks.add_box(Vector3(x, 17.0, -2.95), Vector3(1.42, 1.42, 0.3), Basis(Vector3.BACK, PI * 0.25))
		for tower: Array in _TOWERS:
			if tower[2] > 4.0 and tower[0] * side > 0.0:
				for level in 3:
					blocks.add_box(Vector3(tower[0], tower[3] * (0.22 + 0.17 * level), tower[1] + tower[2] * 0.96), Vector3(1.1, 4.0, 0.6))
	for n in 16:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 16.0) * (_DOME_REACH + 0.6)
		blocks.add_box(Vector3(0.0, _DOME_FOOT - 1.4, -17.0) + out, Vector3(0.5, 2.6, 1.7), Basis(Vector3.UP, -atan2(out.z, out.x)))
	# The dark behind the gate.
	blocks.add_box(Vector3(0.0, 6.0, -9.0), Vector3(16.0, 32.0, 0.6))
	return blocks.make()
