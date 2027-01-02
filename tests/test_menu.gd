extends "res://tests/test_harness.gd"
## The main menu: a run on disk comes back as it was, the keys and pages work, and
## the chosen character brings its body and its gift.

const _MENU: String = "res://scenes/menu/main_menu.tscn"

var _menu: MainMenu


func _run_tests() -> void:
	SavedRun.forget()
	await _test_saved_run()
	_test_lost_move()
	await _test_list()
	await _test_pages()
	await _test_heroes()
	SavedRun.forget()
	Ascent.reset()


func _test_saved_run() -> void:
	section("A run on disk")
	check("there is none at first", SavedRun.peek().is_empty())
	TrainingBuild.set_ability(player, &"fireball", 3, 1)
	TrainingBuild.set_ability(player, &"water_orb", 2)
	TrainingBuild.set_class(player, &"ashwalker", 1)
	player.stats.grant_free_points(3)
	await frames(2)
	var carried: Dictionary = PlayerSnapshot.save(player)
	SavedRun.write(carried, 3, 412.5, 871)
	var read: Dictionary = SavedRun.read()
	check("it can be read", not read.is_empty())
	if read.is_empty():
		return
	check("with its floor, time and kills", read["depth"] == 3 and read["seconds"] == 412.5 and read["kills"] == 871)
	var changed: PackedStringArray = PackedStringArray()
	for key: String in carried:
		if not _is_same(carried[key], read["carried"][key]):
			changed.append(key)
	check("every part of the build is the same", changed.is_empty(), ", ".join(changed))
	remove_abilities()
	PlayerSnapshot.restore(player, read["carried"])
	await frames(2)
	var ability: Ability = player.loadout.find(load("res://schools/fire/fireball/fireball.tres"))
	check("the player gets it back", ability != null and ability.tier == 3 and player.stats.free_points >= 3)
	Ascent.end_run()
	check("the end of a run takes it away", SavedRun.peek().is_empty())


func _test_lost_move() -> void:
	section("A run from an older game")
	SavedRun.write({"level": 4, "abilities": [load("res://resources/summons/summon_roster.tres")]}, 2, 1.0, 1)
	var data: Dictionary = SavedRun.peek()
	data["carried"]["values"][1]["items"][0]["path"] = "res://gone.tres"
	var file: FileAccess = FileAccess.open(SavedRun._get_path(), FileAccess.WRITE)
	file.store_var(data)
	file.close()
	check("with a move that is gone is forgotten", SavedRun.read().is_empty() and SavedRun.peek().is_empty())


func _test_list() -> void:
	section("The list")
	_open_menu()
	await frames(2)
	check("without a saved run it starts on Begin Ascent", _get_selected() == &"begin" and not _menu._entries[&"continue"].is_open)
	_press(KEY_S)
	check("S goes down", _get_selected() == &"character")
	_press(KEY_W)
	_press(KEY_W)
	check("W goes around past the dim line", _get_selected() == &"exit")
	check("the practice yard is in it", _menu._entries.has(&"practice"))
	_menu.free()
	SavedRun.write({"level": 9}, 2, 1.0, 1)
	_open_menu()
	await frames(2)
	check("with a saved run it starts on Continue Run", _get_selected() == &"continue")
	_menu._begin()
	check("a new run asks before it ends the saved one", not SavedRun.peek().is_empty() and _menu._has_asked)


func _test_pages() -> void:
	section("The pages")
	for page: StringName in [&"character", &"codex", &"settings"]:
		_menu.open(page)
		var opened: MenuPage = _menu._page
		for n in opened._get_tabs().size():
			await frames(2)
			_press(KEY_D)
		check("%s has something on every tab" % page, opened.tab == 0 and opened.content.get_child_count() > 0)
		var escape: InputEventAction = InputEventAction.new()
		escape.action = &"pause"
		escape.pressed = true
		opened._unhandled_input(escape)
		await frames(1)
		check("Esc leads back", _menu._page == null and _menu._front.visible)
	_menu.free()


func _test_heroes() -> void:
	section("The characters")
	var before: Hero = Heroes.current
	for hero in Heroes.roster.heroes:
		Heroes.choose(hero)
		var fresh: PlayerController = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as PlayerController
		arena.add_child(fresh)
		await frames(3)
		var body: Node = fresh.get_node("VisualRoot/Body")
		check("%s has its own body" % hero.display_name, body.scene_file_path == hero.body.resource_path and body is RisenBody)
		if hero.has_school():
			check("and its gift", is_equal_approx(fresh.offense.school_scales[hero.school], 1.0 + hero.school_damage), "%s" % ", ".join(hero.describe_gift()))
		fresh.free()
	Heroes.choose(before)


func _open_menu() -> void:
	_menu = (load(_MENU) as PackedScene).instantiate() as MainMenu
	get_tree().root.add_child(_menu)


func _get_selected() -> StringName:
	return _menu._entries.find_key(get_viewport().gui_get_focus_owner())


func _press(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	if _menu._page != null:
		_menu._page._unhandled_input(event)
	else:
		_menu._unhandled_input(event)


## Like ==, and that typed arrays kept their types.
func _is_same(one: Variant, other: Variant) -> bool:
	if one is Array:
		return one == other and (one as Array).is_same_typed(other)
	if one is Dictionary:
		return one == other and (one as Dictionary).is_same_typed(other)
	return one == other
