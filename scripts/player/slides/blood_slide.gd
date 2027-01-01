class_name BloodSlide
extends SchoolSlide
## Blood: every enemy the slide strikes gives speed, where it would cost some.
##
## Made by SchoolSlides. The numbers are in MovementFeel, group "School
## slides".
##
## Each enemy gives once in a while, heavy ones less. Above a top speed none
## gives any. And it wears off: the longer the player slides from one enemy to
## the next, the less they give and the more they cost again. Without that, a
## crowd would carry a slide for ever.

## A drop of blood flies to the player once in this many ticks, at most.
const _DROP_EVERY_TICKS: int = 3
const _DROP_SIZE: float = 0.22

## Who has given speed lately.
var _given: CutOnce = CutOnce.new()
## Until no enemy has been struck for a while, in seconds.
var _hunt_left: float = 0.0
var _next_drop_tick: int = 0
var _feel: MovementFeel = MovementFeel.get_feel()
var _wear: SlideWear = SlideWear.new(_feel.blood_wears_off)


func _ready() -> void:
	_given.again_after = _feel.blood_pause


func get_news() -> String:
	return "BLOOD  ·  WHOEVER YOU SLIDE INTO MAKES YOU FASTER"


func get_enemy_cost() -> float:
	return 1.0 - _wear.get_share()


func before_blow(_hit: HitInfo, index: int) -> void:
	_hunt_left = _feel.blood_pause
	var horde: HordeSim = HordeSim.find(self)
	var serial: int = horde.agents.serials[index]
	if _given.was_cut(serial):
		return
	_given.spare(serial)
	var gift: float = _feel.blood_gift
	if horde.is_agent_heavy(index):
		gift = _feel.blood_gift_heavy
	var room: float = maxf(_feel.blood_top_speed - player.slide.get_speed(), 0.0)
	player.slide.push(minf(gift * _wear.get_share(), room))
	_show_drop(horde.get_agent_position(index) + Vector3.UP)


func _physics_process(delta: float) -> void:
	_hunt_left -= delta
	_wear.step(_hunt_left > 0.0, delta)
	if _hunt_left <= 0.0:
		_given.forget()


func _show_drop(place: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick >= _next_drop_tick:
		_next_drop_tick = tick + _DROP_EVERY_TICKS
		BloodFx.draw_in(self, place, player, _DROP_SIZE)
