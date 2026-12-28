class_name PowderKegs
extends SmashField
## Powder kegs. One that breaks blows up after a moment and sets off the next,
## so that a row of them goes up like a fuse. The blast crushes enemies, breaks
## walls, crust and siege engines, and throws the player without hurting them.
##
##   var kegs: PowderKegs = PowderKegs.new()
##   kegs.places = [Transform3D(...), ...]
##   world.add(kegs, "Kegs")

const _FUSE: float = 0.14
const _REACH: float = 4.2
const _SHARE: float = 0.65
## Enough for old walls, not for the strongest.
const _FORCE: float = 16.0
const _THROW_REACH: float = 3.4
const _THROW_UP: float = 11.0
const _THROW_OUT: float = 5.0

var _lit: Array[Vector3] = []
var _wait: float = 0.0


func _init() -> void:
	mesh = EmberShapes.get_keg()
	material = EmberLook.get_wood()
	glow_mesh = EmberShapes.get_keg_hoops()
	glow_material = EmberLook.get_coals()
	touch = 0.95
	dust_color = EmberLook.SOOT


func _ready() -> void:
	super()
	broke.connect(_light)


func _physics_process(delta: float) -> void:
	super(delta)
	if _lit.is_empty():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _FUSE
		_blow_up(_lit.pop_front())


func _light(place: Vector3) -> void:
	if _lit.is_empty():
		_wait = _FUSE
	_lit.append(place)


func _blow_up(place: Vector3) -> void:
	var middle: Vector3 = place + Vector3.UP * 0.7
	FireFx.burst(self, middle, _REACH)
	Sfx.play(&"blast", -4.0)
	GameEvents.camera_shake_requested.emit(0.22)
	Crush.line(self, place, place + Vector3.RIGHT * 0.1, _REACH, _SHARE, &"powder_keg", {}, 14.0)
	_throw_player(place)
	Destruction.blast(get_tree(), middle, _REACH * 0.85, _FORCE)


func _throw_player(place: Vector3) -> void:
	var gap: Vector3 = _player.global_position - place
	if gap.length() < _THROW_REACH:
		_player.launch(Vector3.UP * _THROW_UP + gap.slide(Vector3.UP).normalized() * _THROW_OUT)
