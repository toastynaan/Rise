extends Node
## What speed sounds like: the scrape of a slide over the ground, and the
## wind in his ears. On ice the scrape is higher.
##
## A child of Tech in the player, named "Hum". It only reads the player.

## The scrape starts and is loudest at these speeds, in m/s.
const _SCRAPE_FROM: float = 2.0
const _SCRAPE_FULL: float = 18.0
## The same for the wind. Plain running makes none.
const _WIND_FROM: float = 9.0
const _WIND_FULL: float = 24.0
const _SCRAPE_DB: float = -9.0
const _WIND_DB: float = -7.0
## Times the pitch of the scrape on ice that slows him not at all, and how
## quickly it gets there.
const _ICE_PITCH: float = 1.7
const _ICE_CHANGE: float = 12.0

var _scrape: MoveLoop = MoveLoop.make(&"slide_loop", _SCRAPE_DB, 0.75, 1.25)
var _wind: MoveLoop = MoveLoop.make(&"wind_loop", _WIND_DB, 0.8, 1.45)

## Times the pitch of the scrape right now.
var _pitch: float = 1.0

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _schools: SchoolSlides = $"../SchoolSlides"


func _ready() -> void:
	add_child(_scrape)
	add_child(_wind)


func _process(delta: float) -> void:
	_scrape.follow(_get_scrape(), delta)
	_change_pitch(delta)
	_wind.follow(_get_wind(), delta)


func _get_scrape() -> float:
	if _player.health.is_dead() or not _player.slide.is_sliding or not _player.is_on_floor():
		return 0.0
	return _get_share(_player.slide.get_speed(), _SCRAPE_FROM, _SCRAPE_FULL)


## MoveLoop sets the pitch anew for as long as it plays.
func _change_pitch(delta: float) -> void:
	var wanted: float = lerpf(_ICE_PITCH, 1.0, _schools.get_loss_share())
	_pitch = lerpf(_pitch, wanted, 1.0 - exp(-_ICE_CHANGE * delta))
	if _scrape.playing:
		_scrape.pitch_scale *= _pitch


## A long fall makes wind too.
func _get_wind() -> float:
	if _player.health.is_dead():
		return 0.0
	var share: float = _get_share(maxf(_player.get_horizontal_speed(), -_player.velocity.y), _WIND_FROM, _WIND_FULL)
	return share * share


func _get_share(speed: float, from: float, full: float) -> float:
	return clampf(inverse_lerp(from, full, speed), 0.0, 1.0)
