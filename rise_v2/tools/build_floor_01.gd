extends "res://tools/scene_builder.gd"
## Builds scenes/floors/floor_01.tscn, the graybox dungeon floor.
##
## Run from the project folder:
##   godot --headless -s tools/build_floor_01.gd
##
## Running it again replaces the scene, so edits made to the scene in the
## editor are lost. Change the layout here, or stop using this script once
## the level is edited by hand.
##
## The floor is 90 m square. It is laid out on the swarm's grid of 1.5 m
## cells (see NavGrid): 60 cells each way, numbered from the north-west
## corner. Every wall fills whole cells, so enemies stop flush against it.
## Walls must be taller than 3 m. Anything up to 2.5 m can be climbed.
##
##        cells 0 ................ 59        north is up (-Z)
##      ┌────────┬──────────────┬────────┐
##      │  NW    ▒   GUARDIAN   ▒   NE   │   ▒ = breakable wall section
##      │ chamber│   CHAMBER    │ chamber│
##      ├──  ────┴─▒──  ──▒─────┴──  ────┤   row 21
##      │  WEST    │  CENTRAL  │  EAST   │
##      │ chamber      HALL       chamber│
##      ├──  ──▒───┴──  ──┬────▒───  ────┤   row 40
##      │   SW      ▒ CORE ▒     SE      │
##      │ chamber   │ ROOM │   chamber   │
##      └───────────┴──────┴─────────────┘

## Builds the Run node: the raid clock, pacing and who arrives when.
const RunBuilder: GDScript = preload("res://tools/floor_01_run.gd")

const OUTPUT_PATH: String = "res://scenes/floors/floor_01.tscn"
const CELL: float = 1.5
const EDGE: float = -45.0
## A doorway or breakable section is this many cells wide (6 m).
const GAP_CELLS: int = 4

## About how far apart torches hang on a wall, in meters.
const _TORCH_GAP: float = 15.0

var _wall_count: int = 0
var _breakable_count: int = 0


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_root = Node3D.new()
	_root.name = "Floor01"
	_make_materials(Color(0.29, 0.28, 0.32), Color(0.21, 0.20, 0.23), Color(0.34, 0.31, 0.31))

	_add_lighting()
	_add_box("Floor", Vector3(0.0, -0.5, 0.0), Vector3(96.0, 1.0, 96.0), _floor_material)
	_add_walls()
	_add_platforms()
	_add_guardian_chamber()
	_add_chest_alcoves()
	_add_crates()

	_add_scene("Horde", "res://scenes/horde/horde.tscn", Vector3.ZERO)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scene("Army", "res://scenes/army/army.tscn", Vector3.ZERO)
	_add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	RunBuilder.build(_root)
	var core: Node3D = _add_scripted(Node3D.new(), "Core", "res://scripts/run/core_altar.gd") as Node3D
	core.position = Vector3(0.0, 0.0, 30.0)
	_add_scene("Player", "res://scenes/player/player.tscn", Vector3(0.0, 0.0, 39.0))
	_add_scene("Hud", "res://scenes/ui/hud.tscn", Vector3.ZERO)
	_add_scene("DebugHud", "res://scenes/ui/debug_hud.tscn", Vector3.ZERO)

	_save(OUTPUT_PATH)


## Every wall. A wall run is given in cells: the row or column it fills,
## where it starts and ends, and its gaps. A gap is [first cell, breakable].
func _add_walls() -> void:
	# The outer walls.
	_add_wall_row(0, 0, 59, [])
	_add_wall_row(59, 0, 59, [])
	_add_wall_column(0, 1, 58, [])
	_add_wall_column(59, 1, 58, [])
	# Between the north rooms and the middle rooms.
	_add_wall_row(21, 1, 58, [[6, false], [22, true], [28, false], [34, true], [50, false]])
	# Between the middle rooms and the south rooms.
	_add_wall_row(40, 1, 58, [[6, false], [13, true], [28, false], [43, true], [50, false]])
	# The sides of the guardian chamber.
	_add_wall_column(17, 1, 20, [[9, true]])
	_add_wall_column(42, 1, 20, [[9, true]])
	# The sides of the central hall.
	_add_wall_column(19, 22, 39, [[28, false]])
	_add_wall_column(40, 22, 39, [[28, false]])
	# The sides of the core room.
	_add_wall_column(23, 41, 58, [[46, true]])
	_add_wall_column(36, 41, 58, [[46, true]])


## Raised ground. The player can jump onto anything 1.5 m high, and the
## swarm climbs it.
func _add_platforms() -> void:
	# West chamber: a platform with a ramp down toward the hall.
	_add_box("WestPlatform", Vector3(-30.0, 0.75, 1.5), Vector3(9.0, 1.5, 6.0), _block_material)
	_add_ramp("WestRamp", Vector3(-25.5, 1.5, 1.5), 1.0)
	# East chamber: the mirror image.
	_add_box("EastPlatform", Vector3(30.0, 0.75, 1.5), Vector3(9.0, 1.5, 6.0), _block_material)
	_add_ramp("EastRamp", Vector3(25.5, 1.5, 1.5), -1.0)
	# Blocks in the corner chambers.
	_add_box("BlockNW1", Vector3(-31.5, 0.75, -28.5), Vector3(6.0, 1.5, 6.0), _block_material)
	_add_box("BlockNW2", Vector3(-27.0, 1.125, -36.0), Vector3(3.0, 2.25, 3.0), _block_material)
	_add_box("BlockNE1", Vector3(31.5, 0.75, -28.5), Vector3(6.0, 1.5, 6.0), _block_material)
	_add_box("BlockNE2", Vector3(27.0, 1.125, -36.0), Vector3(3.0, 2.25, 3.0), _block_material)
	_add_box("BlockSW1", Vector3(-28.5, 0.75, 30.0), Vector3(12.0, 1.5, 3.0), _block_material)
	_add_box("BlockSW2", Vector3(-19.5, 0.75, 37.5), Vector3(3.0, 1.5, 3.0), _block_material)
	_add_box("BlockSE1", Vector3(28.5, 0.75, 30.0), Vector3(12.0, 1.5, 3.0), _block_material)
	_add_box("BlockSE2", Vector3(19.5, 0.75, 37.5), Vector3(3.0, 1.5, 3.0), _block_material)
	# Solid pillars in the central hall, for cover.
	var index: int = 0
	for corner: Vector2 in [Vector2(-7.5, -4.5), Vector2(7.5, -4.5), Vector2(-7.5, 7.5), Vector2(7.5, 7.5)]:
		index += 1
		_add_wall("HallPillar%d" % index, Vector3(corner.x, 0.0, corner.y), Vector3(3.0, WALL_HEIGHT, 3.0))


## The guardian, its four breakable pillars and the way up.
func _add_guardian_chamber() -> void:
	var index: int = 0
	for corner: Vector2 in [Vector2(-9.0, -22.5), Vector2(9.0, -22.5), Vector2(-9.0, -36.0), Vector2(9.0, -36.0)]:
		index += 1
		var pillar: Node3D = _add_scene("GuardianPillar%d" % index, "res://scenes/props/breakable_wall.tscn", Vector3(corner.x, 0.0, corner.y))
		pillar.set("size", Vector3(3.0, WALL_HEIGHT, 3.0))
		pillar.set("chunks", Vector3i(3, 6, 3))
		# Only the Warden's charge is strong enough.
		pillar.set("break_force", 24.0)
	_add_scene("SealWarden", "res://scenes/enemies/seal_warden.tscn", Vector3(0.0, 0.0, -30.0))
	var seal: Node3D = _add_scripted(Node3D.new(), "ExitSeal", "res://scripts/run/exit_seal.gd") as Node3D
	seal.position = Vector3(0.0, 0.0, -40.5)


## Two sealed corners of the map, each with a chest inside. The only way
## in is through the breakable section.
func _add_chest_alcoves() -> void:
	# North-west corner.
	_add_wall("AlcoveWallNW", Vector3(-39.75, 0.0, -42.0), Vector3(CELL, WALL_HEIGHT, 3.0))
	_add_alcove_door("AlcoveDoorNW", Vector3(-41.25, 0.0, -39.75))
	_add_chest("ChestNW", Vector3(-42.0, 0.0, -42.0))
	# South-east corner.
	_add_wall("AlcoveWallSE", Vector3(39.75, 0.0, 42.0), Vector3(CELL, WALL_HEIGHT, 3.0))
	_add_alcove_door("AlcoveDoorSE", Vector3(41.25, 0.0, 39.75))
	_add_chest("ChestSE", Vector3(42.0, 0.0, 42.0))


func _add_alcove_door(node_name: String, base: Vector3) -> void:
	var door: Node3D = _add_scene(node_name, "res://scenes/props/breakable_wall.tscn", base)
	door.set("size", Vector3(4.5, WALL_HEIGHT, CELL))
	door.set("chunks", Vector3i(5, 6, 1))


func _add_chest(node_name: String, position: Vector3) -> void:
	var chest: Node3D = _add_scripted(Node3D.new(), node_name, "res://scripts/run/chest.gd") as Node3D
	chest.position = position


func _add_lighting() -> void:
	_add_mood("res://scripts/run/breach_mood.gd")

	# One coloured light per room, so the rooms can be told apart.
	_add_room_light("LightGuardian", Vector3(0.0, 7.0, -28.5), Color(1.0, 0.55, 0.3))
	_add_room_light("LightHall", Vector3(0.0, 7.0, 1.5), Color(0.75, 0.75, 1.0))
	_add_room_light("LightWest", Vector3(-30.0, 7.0, 1.5), Color(0.4, 0.9, 0.6))
	_add_room_light("LightEast", Vector3(30.0, 7.0, 1.5), Color(0.9, 0.5, 0.9))


func _add_room_light(node_name: String, position: Vector3, color: Color) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = node_name
	light.position = position
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 26.0
	_own(light)


## A wall along X that fills row `cz` from cell `from` to cell `to`.
func _add_wall_row(cz: int, from: int, to: int, gaps: Array) -> void:
	_add_wall_run(cz, from, to, gaps, true)


## A wall along Z that fills column `cx` from cell `from` to cell `to`.
func _add_wall_column(cx: int, from: int, to: int, gaps: Array) -> void:
	_add_wall_run(cx, from, to, gaps, false)


func _add_wall_run(line: int, from: int, to: int, gaps: Array, is_row: bool) -> void:
	var cursor: int = from
	for gap: Array in gaps:
		var gap_start: int = gap[0]
		if gap_start > cursor:
			_add_wall_cells(line, cursor, gap_start - 1, is_row)
		if gap[1]:
			_add_breakable_cells(line, gap_start, is_row)
		cursor = gap_start + GAP_CELLS
	if cursor <= to:
		_add_wall_cells(line, cursor, to, is_row)


func _add_wall_cells(line: int, from: int, to: int, is_row: bool) -> void:
	_wall_count += 1
	var along: float = EDGE + CELL * (from + to + 1) * 0.5
	var across: float = EDGE + CELL * (line + 0.5)
	var length: float = CELL * (to - from + 1)
	if is_row:
		_add_wall("Wall%02d" % _wall_count, Vector3(along, 0.0, across), Vector3(length, WALL_HEIGHT, CELL))
	else:
		_add_wall("Wall%02d" % _wall_count, Vector3(across, 0.0, along), Vector3(CELL, WALL_HEIGHT, length))
	_add_wall_torches(across, EDGE + CELL * from, length, is_row)


## Torches along both sides of a wall, on every side that faces a room.
func _add_wall_torches(across: float, start: float, length: float, is_row: bool) -> void:
	if length < 6.0:
		return
	var count: int = maxi(roundi(length / _TORCH_GAP), 1)
	for n in count:
		var along: float = start + length * (n + 0.5) / count
		for side: float in [-1.0, 1.0]:
			var face: float = across + side * CELL * 0.5
			if absf(face) >= absf(EDGE) - 0.1:
				continue
			if is_row:
				_add_torch(Vector3(along, 0.0, face), Vector3(0.0, 0.0, side))
			else:
				_add_torch(Vector3(face, 0.0, along), Vector3(side, 0.0, 0.0))


## Stacks of crates along the walls of each room.
func _add_crates() -> void:
	for spot: Vector2 in [
			Vector2(-41.25, -9.75), Vector2(-41.25, -8.25), Vector2(-39.75, -9.75), Vector2(41.25, -9.75), Vector2(41.25, -8.25),
			Vector2(-14.25, 11.25), Vector2(-14.25, 12.75), Vector2(-12.75, 12.75), Vector2(14.25, -11.25), Vector2(12.75, -11.25),
			Vector2(-41.25, 20.25), Vector2(-39.75, 20.25), Vector2(41.25, 20.25), Vector2(39.75, 20.25), Vector2(-14.25, 41.25),
			Vector2(14.25, 24.75), Vector2(-20.25, -39.75), Vector2(-21.75, -39.75), Vector2(20.25, -39.75), Vector2(21.75, -39.75),
			Vector2(-24.75, -15.75), Vector2(24.75, -15.75), Vector2(-24.75, 11.25), Vector2(24.75, 11.25)]:
		_add_crate(Vector3(spot.x, 0.0, spot.y), _crate_count % 3 == 0)


func _add_breakable_cells(line: int, from: int, is_row: bool) -> void:
	_breakable_count += 1
	var along: float = EDGE + CELL * (from + GAP_CELLS * 0.5)
	var across: float = EDGE + CELL * (line + 0.5)
	var base: Vector3 = Vector3(across, 0.0, along)
	if is_row:
		base = Vector3(along, 0.0, across)
	var wall: Node3D = _add_scene("Breakable%d" % _breakable_count, "res://scenes/props/breakable_wall.tscn", base)
	wall.set("size", Vector3(CELL * GAP_CELLS, WALL_HEIGHT, CELL))
	wall.set("chunks", Vector3i(6, 6, 1))
	if not is_row:
		wall.rotation_degrees = Vector3(0.0, 90.0, 0.0)


## A ramp 6 m long and 3 m wide. `top_edge` is the middle of its high end.
## `direction` is 1 to slope down toward +X, -1 toward -X.
func _add_ramp(node_name: String, top_edge: Vector3, direction: float) -> void:
	var run: float = 6.0
	var angle: float = atan(top_edge.y / run)
	var length: float = sqrt(run * run + top_edge.y * top_edge.y)
	# The box is 0.5 m thick. Its top face runs from the high edge to the floor.
	var center: Vector3 = top_edge + Vector3(direction * run * 0.5, -top_edge.y * 0.5, 0.0)
	center += Vector3(-direction * sin(angle), -cos(angle), 0.0) * 0.25
	var ramp: Node3D = _add_box(node_name, center, Vector3(length, 0.5, 3.0), _block_material)
	ramp.rotation.z = -direction * angle
