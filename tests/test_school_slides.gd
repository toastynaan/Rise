extends "res://tests/school_slides_harness.gd"
## Tests for what the schools do to a slide: where it comes from, what Frost
## does, and that speed still always fades. The other schools are in
## test_school_blows.gd.
## Run with: tests/run_all.sh school_slides

const NOVA: StringName = &"water_pulse"

var _news: Array[String] = []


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
	var plain: float = await _get_seconds([], 1.0)
	var frost: float = await _get_seconds([FROST], 1.0)
	check("a slide on flat ground is as long as any other", absf(frost - plain) < 0.1, "%.1f and %.1f s" % [frost, plain])
	var grown: float = await _get_seconds([FROST], _feel.least_slide_loss)
	check("and ends within ten seconds with full growth", grown < 10.0, "%.1f s" % grown)
	await _start([FROST], 1.0)
	await frames(100)
	var sheets: int = _count(FrostSlide.SOURCE)
	check("its sheets leave most of the room to the abilities", sheets > 5 and sheets < IceSheets.CAPACITY / 3.0, "%d" % sheets)


func _test_ice() -> void:
	section("On other ice")
	_lay_field(60)
	var plain: float = await _get_speed_after([])
	var frost: float = await _get_speed_after([FROST])
	check("the speed stays", frost > 17.0 and frost > plain + 5.0, "%.1f and %.1f m/s after 1.5 s" % [frost, plain])
	var endless: float = await _get_seconds([FROST], _feel.least_slide_loss)
	check("but not for ever, even where the ice never ends", endless < 11.0, "%.1f s" % endless)
	IceSheets.find(self).melt_near(Vector3.ZERO, 500.0)
	await frames(40)


func _test_full_floor() -> void:
	section("When the level is full of ice")
	# To the side, where the player does not slide.
	for n in IceSheets.CAPACITY - 5:
		IceSheets.lay(self, Vector3(20.0, FLOOR_Y, n - 40.0), 1.0, 60.0, NOVA)
	var most: int = 0
	await _start([FROST], 1.0)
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


func _count(source: StringName) -> int:
	return IceSheets.find(self).find_from(source).size()


## Ice along the whole way of a slide.
func _lay_field(count: int) -> void:
	for n in count:
		IceSheets.lay(self, Vector3(0.0, FLOOR_Y, HALF.y - 8.0 - n * 4.5), 3.5, 60.0, NOVA)


func _get_speed_after(schools: Array) -> float:
	await _start(schools, 1.0)
	return await _get_speed_after_seconds(1.5)
