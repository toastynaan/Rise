class_name Forge
extends WorldPlace
## An old forge that still burns. It makes one move better at using one
## stat: that grade goes up a step for the rest of the run. Its tall, crooked
## chimney still throws sparks.


func _on_near(_delta: float) -> void:
	if not player.rewards.has_grade_to_raise():
		map.show_hint("FORGE  ·  None of your moves can get any better here")
		return
	spend()
	player.rewards.offer_forge()


func _build() -> void:
	near_radius = 2.8
	add_part(PlaceShapes.make_chimney(), Vector3(-0.4, 0.0, -2.6), ForestLook.get_rock())
	var glow: StandardMaterial3D = ForestLook.make_glow(color, 3.0)
	var coals: BoxMesh = BoxMesh.new()
	coals.size = Vector3(1.9, 1.3, 0.3)
	add_part(coals, Vector3(-0.4, 1.1, -0.95), glow)
	var rim: BoxMesh = BoxMesh.new()
	rim.size = Vector3(1.0, 0.25, 1.0)
	add_part(rim, Vector3(-0.4, 0.0, -2.6) + PlaceShapes.CHIMNEY_TOP, glow)
	add_stone(Vector3(0.7, 0.8, 0.7), Vector3(1.6, 0.4, 0.8))
	add_stone(Vector3(1.5, 0.35, 0.6), Vector3(1.6, 0.95, 0.8))
	_add_sparks(Vector3(-0.4, 0.3, -2.6) + PlaceShapes.CHIMNEY_TOP, glow)
	add_light(2.2, 13.0, 3.4)


func _add_sparks(at: Vector3, glow: Material) -> void:
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 16.0
	move.initial_velocity_min = 2.0
	move.initial_velocity_max = 4.5
	move.gravity = Vector3(0.7, 0.3, 0.0)
	var spark: BoxMesh = BoxMesh.new()
	spark.size = Vector3.ONE * 0.13
	spark.material = glow
	var sparks: GPUParticles3D = GPUParticles3D.new()
	sparks.amount = 16
	sparks.lifetime = 2.2
	sparks.process_material = move
	sparks.draw_pass_1 = spark
	sparks.position = at
	add_child(sparks)
