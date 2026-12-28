class_name CryptCandles
extends SmashField
## Candles that go out when the dead come near, and light again when they are
## gone. So a row of candles going dark ahead tells the player that something
## is coming, before they see it. They also break at a touch.
##
## Made by CryptProps as the node "Candles".

## How many clusters are looked at in one tick.
const _LOOKS: int = 6
## Enemies it takes to put one out.
const _CROWD: int = 3
const _FLAMES: int = 1

## The dead this close put a candle out, in meters.
var reach: float = 7.0
## How many are dark right now.
var dark_count: int = 0

var _is_dark: PackedByteArray = PackedByteArray()
var _next: int = 0


func _ready() -> void:
	touch = 0.9
	chunks = 2
	chunk_size = 0.22
	find = 0
	dust_color = CryptLook.CANDLE.darkened(0.2)
	super()
	_is_dark.resize(places.size())


func _physics_process(delta: float) -> void:
	super(delta)
	if _horde == null or not _horde.is_running():
		return
	for n in mini(_LOOKS, places.size()):
		_look(_next)
		_next = (_next + 1) % places.size()


func _look(index: int) -> void:
	if _stands[index] == 0:
		return
	var is_near: bool = _horde.query_circle(places[index].origin, reach).size() >= _CROWD
	if is_near == (_is_dark[index] == 1):
		return
	_is_dark[index] = int(is_near)
	if is_near:
		dark_count += 1
		_batches[_FLAMES].set_instance_transform(index, _GONE)
		DustClouds.puff(self, places[index].origin + Vector3.UP * 0.9, 0.35, Color(0.4, 0.42, 0.4))
	else:
		dark_count -= 1
		_batches[_FLAMES].set_instance_transform(index, places[index])
