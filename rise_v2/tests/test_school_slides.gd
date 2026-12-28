extends "res://tests/test_harness.gd"
## Tests for what the schools do to a slide: where it comes from, and that
## speed still always fades.
## Run with: tests/run_all.sh school_slides
##
## It runs on a flat floor of its own, high above the arena. The swarm's grid
## lies on that floor too, because ice only lies where the swarm can stand.

const FLOOR_Y: float = 60.0
## Half the size of the floor.
const HALF: Vector2 = Vector2(30.0, 150.0)
const FROST: int = Schools.School.FROST
const NOVA: StringName = &"frost_nova"

var _feel: MovementFeel = MovementFeel.get_feel()
var _news: Array[String] = []
## The most sheets of the line that lay at once in the last slide.
var _most_sheets: int = 0


func _get_scene_path() -> String:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(HALF.x * 2.0, 1.0, HALF.y * 2.0)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(collider)
	body.position = Vector3(0.0, FLOOR_Y - 0.5, 0.0)
	add_child(body)
	get_tree().node_added.connect(_on_node_added)
	return ARENA_SCENE


func _on_node_added(node: Node) -> void:
	var nav: NavGrid = node as NavGrid
	if nav == null:
		return
	nav.origin = Vector3(-HALF.x, FLOOR_Y, -HALF.y)
	nav.width = roundi(HALF.x * 2.0 / nav.cell_size)
	nav.depth = roundi(HALF.y * 2.0 / nav.cell_size)


func _run_tests() -> void:
	silence_abilities()
	remove_abilities()
	await clear_horde()
	GameEvents.announced.connect(func(text: String) -> void: _news.append(text))
	_test_cards()
	await _test_line()
	await _test_ice()
	await _test_full_floor()


func _test_cards() -> void:
	section("It follows from the cards")
	for n in _feel.school_slide_cards - 1:
		player.loadout.count_card(FROST)
	check("not with one card too few", _find_frost() == null)
	player.loadout.count_card(FROST)
	player.loadout.count_card(FROST)
	check("the third card brings it, and one line", _find_frost() != null and _news.size() == 1, "%s" % [_news])

	Ascent._carried = PlayerSnapshot.save(player)
	remove_abilities()
	check("it goes with the cards", _find_frost() == null and is_equal_approx(_get_school_loss(), 1.0))
	Ascent.restore(player)
	check("it comes along to the next floor, without a word", _find_frost() != null and _news.size() == 1)


func _test_line() -> void:
	section("On its own line")
	var plain: float = await _get_seconds(0, 1.0)
	var frost: float = await _get_seconds(3, 1.0)
	check("a slide on flat ground is as long as any other", absf(frost - plain) < 0.1, "%.1f and %.1f s" % [frost, plain])
	var grown: float = await _get_seconds(3, _feel.least_slide_loss)
	check("and ends within ten seconds with full growth", grown < 10.0, "%.1f s" % grown)
	check("its sheets leave most of the room to the abilities", _most_sheets > 5 and _most_sheets < IceSheets.CAPACITY / 3.0, "%d" % _most_sheets)


func _test_ice() -> void:
	section("On other ice")
	_lay_field(60)
	var plain: float = await _get_speed_after(0)
	var frost: float = await _get_speed_after(3)
	check("the speed stays", frost > 17.0 and frost > plain + 5.0, "%.1f and %.1f m/s after 1.5 s" % [frost, plain])
	var endless: float = await _get_seconds(3, _feel.least_slide_loss)
	check("but not for ever, even where the ice never ends", endless < 11.0, "%.1f s" % endless)
	IceSheets.find(self).melt_near(Vector3.ZERO, 500.0)
	await frames(40)


func _test_full_floor() -> void:
	section("When the level is full of ice")
	# To the side, where the player does not slide.
	for n in IceSheets.CAPACITY - 5:
		IceSheets.lay(self, Vector3(20.0, FLOOR_Y, n - 40.0), 1.0, 60.0, NOVA)
	var most: int = 0
	await _start(3, 1.0)
	for tick in 60:
		await physics_frame
		most = maxi(most, _count(FrostSlide.SOURCE))
	check("the line makes do with the room that is left", most > 0 and most <= 6, "%d sheets" % most)
	for n in 5:
		IceSheets.lay(self, Vector3(-20.0, FLOOR_Y, n), 1.0, 60.0, NOVA)
	check("and is the first to go", _count(NOVA) == IceSheets.CAPACITY and _count(FrostSlide.SOURCE) == 0)


func _find_frost() -> SchoolSlide:
	return _get_schools().find(FROST)


func _get_school_loss() -> float:
	return _get_schools().get_loss_share()


func _get_schools() -> SchoolSlides:
	return player.tech.get_node("SchoolSlides")


func _count(source: StringName) -> int:
	return IceSheets.find(self).find_from(source).size()


## Ice along the whole way of a slide.
func _lay_field(count: int) -> void:
	for n in count:
		IceSheets.lay(self, Vector3(0.0, FLOOR_Y, HALF.y - 8.0 - n * 4.5), 3.5, 60.0, NOVA)


## Slides at 20 m/s with this many Frost cards. `loss` is what the run has
## left of the loss of speed.
func _start(cards: int, loss: float) -> void:
	player.slide.release()
	player.slide.cancel()
	# Nothing of the last slide may be left.
	for sheet in IceSheets.find(self).find_from(FrostSlide.SOURCE):
		sheet.melt()
	player.loadout.set_all_school_cards({})
	player.loadout.set_all_school_cards({FROST: cards})
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.4)
	await place(Vector3(0.0, FLOOR_Y + 0.1, HALF.y - 10.0))
	await frames(15)
	Input.action_press("move_forward")
	player.slide.loss_share = loss
	player.slide.press()
	player.slide.carry(Vector3.FORWARD * 20.0)
	await physics_frame


func _get_seconds(cards: int, loss: float) -> float:
	await _start(cards, loss)
	var run_speed: float = (player.get_node("Walk") as PlayerWalk).run_speed
	_most_sheets = 0
	for tick in 60 * 30:
		if player.slide.get_speed() <= run_speed:
			return tick / 60.0
		_most_sheets = maxi(_most_sheets, _count(FrostSlide.SOURCE))
		await physics_frame
	return 30.0


func _get_speed_after(cards: int) -> float:
	await _start(cards, 1.0)
	await frames(90)
	return player.slide.get_speed()
