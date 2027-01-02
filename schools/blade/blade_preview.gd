extends Node3D
## A small stage for working on the looks of the Blade school. Open
## blade_preview.tscn and press F6. It shows one move over and over, with no
## enemies and no run around it.
##
## Keys:  1 to 7  the move: Severing Slash, Crescent Slash, Piercing Thrust, Blade
##                Orbit, Flying Sword, Blade Barrage, Sword Rain
##        T       colours: plain steel, then those a Fusion would give it
##        N       how many: one, three, eight
##        C       camera: as in the game, from the side, close
##        B       background: sunny grass, dark cave
##        S       slow motion

enum Move { SEVERING_SLASH, CRESCENT_SLASH, PIERCING_THRUST, BLADE_ORBIT, FLYING_SWORD, BLADE_BARRAGE, SWORD_RAIN }
enum View { GAME, SIDE, CLOSE }

const _COUNTS: Array[int] = [1, 3, 8]
const _COLORS: Array[int] = [
	Schools.School.BLADE, Schools.School.FIRE, Schools.School.FROST, Schools.School.BLOOD,
	Schools.School.VOID, Schools.School.LIGHTNING, Schools.School.SOUL]
const _SLOW: float = 0.08
## Where the swords of a barrage hang on this stage.
const _SHOULDER: Vector3 = Vector3(0.75, 1.75, 0.0)
const _ORBIT_RADIUS: float = 2.6

## Seconds between two strokes.
@export var pause: float = 1.3
@export var sunny: Color = Color("a9c825")
@export var dark: Color = Color("1b2436")

var move: Move = Move.SEVERING_SLASH
var view: View = View.GAME
var school: int = Schools.School.BLADE
var count: int = 1
## Which way the next Severing Slash leans.
var _strokes: int = 0

var _wait: float = 0.3
var _turn: float = 1.0
var _is_dark: bool = false
var _guards: Array[GuardSword] = []
var _barrage: Array[BarrageSword] = []

@onready var _camera: Camera3D = $Camera
@onready var _ground: MeshInstance3D = $Floor/Look
@onready var _sky: WorldEnvironment = $Sky
@onready var _hero: Node3D = $Hero


func _ready() -> void:
	set_background(false)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			show_move((key.keycode - KEY_1) as Move)
		KEY_T:
			school = _COLORS[(_COLORS.find(school) + 1) % _COLORS.size()]
			show_move(move)
		KEY_N:
			count = _COUNTS[(_COUNTS.find(count) + 1) % _COUNTS.size()]
			show_move(move)
		KEY_C:
			view = ((view + 1) % View.size()) as View
		KEY_B:
			set_background(not _is_dark)
		KEY_S:
			if Engine.time_scale == 1.0:
				Engine.time_scale = _SLOW
			else:
				Engine.time_scale = 1.0


func show_move(its_move: Move) -> void:
	move = its_move
	_wait = 0.3
	for sword: Node in _guards + _barrage:
		if is_instance_valid(sword):
			sword.queue_free()
	_guards.clear()
	_barrage.clear()


func set_background(is_dark: bool) -> void:
	_is_dark = is_dark
	var color: Color = sunny
	_sky.environment.ambient_light_energy = 0.55
	($Sun as DirectionalLight3D).light_energy = 0.5
	if is_dark:
		color = dark
		_sky.environment.ambient_light_energy = 0.35
		($Sun as DirectionalLight3D).light_energy = 0.15
	(_ground.material_override as StandardMaterial3D).albedo_color = color
	_sky.environment.background_color = color.lerp(Color("5fb7e6"), 0.4)


func _process(_delta: float) -> void:
	match view:
		View.GAME:
			# The same place as CameraRig: 6.5 m behind, tilted down 22 degrees.
			_camera.look_at_from_position(Vector3(0.0, 1.7, 0.0) + Vector3(0.0, 2.43, 6.03), Vector3(0.0, 1.7, 0.0))
		View.SIDE:
			_camera.look_at_from_position(Vector3(8.5, 2.6, -1.5), Vector3(0.0, 1.2, -2.0))
		View.CLOSE:
			_camera.look_at_from_position(Vector3(2.2, 2.6, 3.0), Vector3(0.0, 1.1, -0.6))


func _physics_process(delta: float) -> void:
	_wait -= delta
	var is_due: bool = _wait <= 0.0
	if is_due:
		_wait = pause
	match move:
		Move.FLYING_SWORD:
			_show_guards(delta, is_due)
		Move.BLADE_BARRAGE:
			_show_barrage(delta, is_due)
		_:
			if is_due:
				_show_stroke()


func _show_stroke() -> void:
	_turn = -_turn
	match move:
		Move.SEVERING_SLASH:
			_strokes += 1
			for n in count:
				var wave: SlashWave = SlashWave.new()
				wave.speed = 32.0
				wave.half_width = 1.8
				wave.max_distance = 13.0
				wave.school = school
				wave.lean = [0.0, 1.0, 0.0, -1.0][_strokes % 4]
				add_child(wave)
				wave.launch(Vector3.UP, Vector3.FORWARD.rotated(Vector3.UP, 0.32 * (n - (count - 1) * 0.5)), _make_hit())
		Move.BLADE_ORBIT:
			for n in count:
				get_tree().create_timer(n * 0.14, false).timeout.connect(_sweep.bind(n))
		Move.CRESCENT_SLASH:
			for n in count:
				var strike: CrescentStrike = CrescentStrike.new()
				strike.school = school
				strike.cut = _make_hit()
				strike.splinters = _make_hit()
				add_child(strike)
				strike.start(_get_mark(n), Vector3.FORWARD.rotated(Vector3.UP, _turn), Vector3.FORWARD, n * 0.09)
		Move.PIERCING_THRUST:
			for n in count:
				var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, 0.12 * (n % 3 - 1) * signf(n))
				get_tree().create_timer(n * 0.085, false).timeout.connect(ThrustLook.play.bind(self, Vector3.ZERO, way, 5.5, 0.55, _turn * (1.0 - 2.0 * (n % 2)), school))
		Move.SWORD_RAIN:
			for n in count:
				var sword: RainSword = RainSword.new()
				sword.school = school
				sword.hit = _make_hit()
				add_child(sword)
				sword.fall(_get_mark(n), n * 0.07)


## Where enemy `n` would stand.
func _get_mark(n: int) -> Vector3:
	return Vector3(0.0, 0.0, -3.0) + Vector3.FORWARD.rotated(Vector3.UP, n * 2.4) * 1.3 * sqrt(n)


func _sweep(n: int) -> void:
	var sweep: BladeSweep = BladeSweep.new()
	sweep.radius = _ORBIT_RADIUS
	sweep.half_angle = PI
	sweep.school = school
	sweep.lean = 0.1 * (1.0 - 2.0 * (n % 2))
	_hero.add_child(sweep)
	sweep.position = Vector3.UP
	sweep.start(Vector3.FORWARD.rotated(Vector3.UP, TAU * n / count), _make_hit())


func _show_guards(delta: float, is_due: bool) -> void:
	while _guards.size() < count:
		var sword: GuardSword = GuardSword.new()
		sword.school = school
		sword.make_hit = _make_hit
		add_child(sword)
		sword.appear()
		_guards.append(sword)
	for n in _guards.size():
		var side: float = 1.0 - 2.0 * (n % 2)
		_guards[n].hang(Vector3((0.95 + 0.5 * (n / 2)) * side, 1.35 + 0.3 * (n / 2), 0.25), Vector3.FORWARD, delta)
		if is_due and _guards[n].is_hanging():
			var foe: Foe = _make_foe(_get_mark(n))
			_guards[n].fly([foe] as Array[Foe])


func _show_barrage(delta: float, is_due: bool) -> void:
	if is_due:
		for n in _barrage.size():
			var place: Vector3 = _barrage[n].global_position
			_barrage[n].hit = _make_hit()
			_barrage[n].launch(place, _get_mark(n) * Vector3(1.0, 1.0, 2.5) + Vector3.UP - place)
		_barrage.clear()
		return
	while _barrage.size() < count and _wait < pause * 0.6:
		var sword: BarrageSword = BarrageSword.new()
		sword.school = school
		add_child(sword)
		sword.global_position = _get_shoulder(_barrage.size())
		_barrage.append(sword)
	for n in _barrage.size():
		_barrage[n].hang(_get_shoulder(n), _get_shoulder(n) + Vector3(0.0, 0.62, -1.0), 0.0, delta)


func _get_shoulder(n: int) -> Vector3:
	var place: Vector3 = _SHOULDER + Vector3(0.1, 0.16, 0.36) * (n / 2)
	place.x *= 1.0 - 2.0 * (n % 2)
	return place


## Somebody who is not there, to aim at.
func _make_foe(place: Vector3) -> Foe:
	var foe: Foe = Foe.new()
	foe.set("_last_place", place)
	return foe


func _make_hit() -> HitInfo:
	return HitInfo.new()
