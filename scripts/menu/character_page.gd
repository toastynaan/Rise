class_name CharacterPage
extends MenuPage
## The character screen: who plays, what gift it has, and its moves, Fusions and
## numbers.
##
## Every character of the HeroRoster has a picture on the left. A click, or W and S,
## chooses one, and that is at once the one the next run is played with.

const _LIST_LEFT: float = 0.49

var _tiles: Array[HeroTile] = []
var _stage: HeroStage = HeroStage.new()


func _ready() -> void:
	super()
	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(MARGIN, 190.0)
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	for hero in Heroes.roster.heroes:
		var tile: HeroTile = HeroTile.new(hero)
		tile.chosen.connect(_choose.bind(hero))
		column.add_child(tile)
		_tiles.append(tile)
	_mark_chosen()
	_stage.show_hero(Heroes.current)


func _get_title() -> String:
	return "Character"


func _get_tabs() -> Dictionary[StringName, String]:
	return {&"character": "Character", &"abilities": "Abilities", &"synergies": "Synergies", &"stats": "Stats"}


func _build_back() -> void:
	add_child(_stage)


func _show(id: StringName) -> void:
	_stage.move_aside(id != &"character")
	if id == &"character":
		_show_gift()
		return
	var rows: MenuRows = MenuRows.new()
	match id:
		&"abilities":
			HeroFacts.list_moves(rows, Heroes.current)
		&"synergies":
			HeroFacts.list_fusions(rows, Heroes.current)
		&"stats":
			HeroFacts.list_stats(rows, Heroes.current)
	content.add_child(_make_shade())
	rows.anchor_left = _LIST_LEFT
	rows.anchor_right = 1.0
	rows.anchor_bottom = 1.0
	rows.offset_top = 196.0
	rows.offset_right = -MARGIN
	rows.offset_bottom = -110.0
	content.add_child(rows)


## Darkens the right side, so that a list reads in front of the stage.
func _make_shade() -> TextureRect:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(MenuLook.NIGHT, 0.0))
	fade.set_color(1, Color(MenuLook.NIGHT, 0.88))
	fade.add_point(0.16, Color(MenuLook.NIGHT, 0.82))
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = fade
	var shade: TextureRect = TextureRect.new()
	shade.texture = picture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_left = _LIST_LEFT - 0.08
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	shade.offset_top = 134.0
	return shade


func _show_gift() -> void:
	var gift: HeroGift = HeroGift.new(Heroes.current)
	gift.anchor_left = 0.77
	gift.anchor_right = 0.77
	gift.anchor_top = 0.5
	gift.anchor_bottom = 0.5
	gift.grow_horizontal = Control.GROW_DIRECTION_BOTH
	gift.grow_vertical = Control.GROW_DIRECTION_BOTH
	gift.offset_top = 20.0
	gift.offset_bottom = 20.0
	content.add_child(gift)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	# On the other tabs these keys move the list.
	if tab != 0:
		return
	if event.is_action_pressed("ui_up") or MenuLook.is_key(event, KEY_W):
		_step(-1)
	elif event.is_action_pressed("ui_down") or MenuLook.is_key(event, KEY_S):
		_step(1)


func _step(way: int) -> void:
	var heroes: Array[Hero] = Heroes.roster.heroes
	_choose(heroes[posmod(heroes.find(Heroes.current) + way, heroes.size())])


func _choose(hero: Hero) -> void:
	if hero == Heroes.current:
		return
	Heroes.choose(hero)
	Sfx.play(&"ui_pick", -6.0)
	_mark_chosen()
	_stage.show_hero(hero)
	refresh()


func _mark_chosen() -> void:
	for tile in _tiles:
		tile.is_selected = tile.hero == Heroes.current
