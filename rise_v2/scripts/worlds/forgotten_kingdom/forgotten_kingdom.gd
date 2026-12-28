class_name ForgottenKingdom
extends WorldFloor
## Floor 2, the Forgotten Kingdom: a city that nature has taken back, in late
## golden sun. Between the bright forest and the dark caves.
##
## The player comes through the broken gate in the south, high over the city,
## and sees the palace in the north. Below them are a grand stair, an aqueduct
## and a raised road to slide down.
##
##   KingdomLand     the big shape of the ground
##   KingdomDeal     which piece stands on which spot
##   *_piece.gd      the pieces
##   Aqueduct, CityWalls, KingdomPalace, PalaceStair   what is there every run
##   KingdomProps    everything small that breaks at a touch
##   StreetTrap      spikes and darts that hit the swarm as hard as the player
##
## What this floor adds to play: buildings hide things behind weak walls and
## floors, and the traps of the city are weapons for whoever runs fast enough.

const _MOODS: Array[String] = ["last_gold", "after_rain"]
const _FOLDER: String = "res://resources/worlds/forgotten_kingdom/%s.tres"

var props: KingdomProps = KingdomProps.new()


func _plan() -> void:
	mood = load(_FOLDER % _MOODS[dice.randi_range(0, _MOODS.size() - 1)])
	KingdomLook.set_mood(mood)
	hazard = WorldHazard.Kind.VOID
	arrival = Vector2(0.0, 93.5)
	guardian_at = Vector2(0.0, -70.0)
	way_down = Vector2(0.0, -108.5)
	entries = PackedVector2Array([Vector2(-108.0, 25.0), Vector2(108.0, 25.0), Vector2(-108.0, -28.5), Vector2(108.0, -28.5), Vector2(-55.0, -108.0), Vector2(55.0, -108.0)])
	KingdomLand.shape(shape, luck)
	Aqueduct.shape_ground(shape)
	KingdomLand.paint(shape)
	_claim_ways()
	KingdomDeal.deal(self)
	stand(SinkholePiece.new(4.4, true), Vector2(0.0, 14.0), PI)


func _claim_ways() -> void:
	var avenue: PackedVector2Array = KingdomLand.get_avenue()
	for n in avenue.size() - 1:
		claim_line(avenue[n], avenue[n + 1], 9.5)
	for n in KingdomLand.ROAD.size() - 1:
		claim_line(Vector2(KingdomLand.ROAD[n].x, KingdomLand.ROAD[n].z), Vector2(KingdomLand.ROAD[n + 1].x, KingdomLand.ROAD[n + 1].z), 6.0)
	claim_line(Vector2(Aqueduct.X, 90.0), Vector2(Aqueduct.X, -18.0), 8.0)
	claim(guardian_at, 23.0)
	claim_line(Vector2(0.0, -88.0), Vector2(0.0, -114.0), 13.0)
	claim(arrival, 13.0)
	for entry in entries:
		claim(entry, 4.0)


func set_ground(land: WorldGround) -> void:
	land.side_material = WorldLook.make_stone(Color(0.46, 0.40, 0.40))
	var material: ShaderMaterial = KingdomLook.make_ground(self)
	# The kit gives every piece of the land its own ground. This world paints it.
	land.ready.connect(func() -> void:
		for piece in land.get_children():
			if piece is MeshInstance3D and piece.material_override == WorldLook.get_ground():
				piece.material_override = material)


func _fill() -> void:
	Aqueduct.build(self)
	CityWalls.build(self)
	KingdomStreets.build(self)
	props.build(self)
	var growth: KingdomGrowth = KingdomGrowth.new()
	growth.world = self
	add(growth, "Growth")
	var air: ForestAir = ForestAir.new()
	air.ground = ground
	add(air, "Air")


func _add_goal() -> void:
	super()
	PalaceStair.build(self)


func get_views() -> Dictionary:
	return {
		"arrival": [arrival, 0.0, -9.0],
		"gate": [Vector2(0.0, 84.0), 180.0, 2.0],
		"first_run": [Vector2(0.0, 60.0), 8.0, -12.0],
		"avenue": [Vector2(3.0, 34.0), 0.0, -6.0],
		"aqueduct": [Vector2(37.0, 40.0), -35.0, 4.0],
		"channel": [Vector2(46.5, 74.0), 0.0, -16.0],
		"street": [Vector2(38.0, -26.0), 60.0, -8.0],
		"road": [Vector2(-50.0, 62.0), -8.0, -12.0],
		"goal": [Vector2(0.0, -44.0), 0.0, 6.0],
		"stair": [Vector2(0.0, -89.0), 0.0, -8.0]}
