class_name CursedHoard
extends WorldPlace
## The gold a dead king took with him. Whoever takes it gets a trophy, and
## wakes the dead around it: three waves climb out of the graves in a ring.
## Put all of them back to rest, and the king pays once more.
##
## Set `graves` to where the dead come out. Without any they come out in a
## ring around the hoard.

const _TAKE_SECONDS: float = 0.9
const _WAVES: int = 3
const _WAVE_SIZE: int = 9
const _WAVE_PAUSE: float = 2.2
const _DIG_SECONDS: float = 1.1
const _RING: float = 11.0
## What it is worth to put them all to rest, as experience.
const _SECOND_PAY: int = 90

var graves: PackedVector3Array = PackedVector3Array()
## Enemies that were woken and are still up.
var awake: int = 0

var _held: float = 0.0
var _waves_left: int = 0
var _wait: float = 0.0
var _serials: PackedInt32Array = PackedInt32Array()
## Places where someone is digging, as x, y, z and the seconds left.
var _digging: Array[Vector4] = []
var _gold: MeshInstance3D
var _curse: Array[MeshInstance3D] = []
var _horde: HordeSim


func _physics_process(delta: float) -> void:
	super(delta)
	if _waves_left <= 0 and _digging.is_empty() and _serials.is_empty():
		return
	_wait -= delta
	if _waves_left > 0 and _wait <= 0.0:
		_waves_left -= 1
		_wait = _WAVE_PAUSE
		_start_wave()
	_dig(delta)
	if Engine.get_physics_frames() % 10 == 0:
		_count_awake()
	if awake > 0 and map != null:
		map.show_hint("THE KING'S DEAD  ·  %d left" % awake)


func _on_near(delta: float) -> void:
	_held += delta
	map.show_hint("%s  ·  Cursed. Whoever takes it wakes the dead" % title.to_upper(), _held / _TAKE_SECONDS)
	if _held < _TAKE_SECONDS:
		return
	spend()
	_gold.hide()
	for flame in _curse:
		flame.hide()
	_horde = HordeSim.find(self)
	_waves_left = _WAVES
	_wait = 0.6
	GameEvents.announced.emit("THE DEAD WAKE")
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"boss_roar", -6.0)
	player.level_up.offer_chest()


func _on_away(delta: float) -> void:
	_held = maxf(_held - delta * 2.0, 0.0)


func _start_wave() -> void:
	for n in _WAVE_SIZE:
		var place: Vector3 = _pick_grave()
		# A tomb that fell may lie on some of the graves.
		for again in 6:
			if _horde.nav.is_walkable_at(place):
				break
			place = _pick_grave()
		if not _horde.nav.is_walkable_at(place):
			continue
		place.y = _horde.nav.height_at(place)
		var wait: float = _DIG_SECONDS + randf() * 0.5
		_digging.append(Vector4(place.x, place.y, place.z, wait))
		Telegraph.circle(Level.of(self), place, 1.1, wait, CryptLook.SOUL)


func _pick_grave() -> Vector3:
	var around: Vector3 = global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * _RING * randf_range(0.7, 1.1)
	if not graves.is_empty():
		around = graves[randi() % graves.size()]
	return around + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))


func _dig(delta: float) -> void:
	for n in range(_digging.size() - 1, -1, -1):
		_digging[n].w -= delta
		if _digging[n].w > 0.0:
			continue
		var place: Vector3 = Vector3(_digging[n].x, _digging[n].y, _digging[n].z)
		_digging.remove_at(n)
		if _horde.spawn((_horde.get_node("Spawner") as HordeSpawner).pick_type(), place):
			_serials.append(_horde.agents.serials[_horde.get_count() - 1])
		# No flying rocks: they would kill whoever climbs out.
		ForestRemains.scatter(self, place, 1.2, 2)
		DustClouds.puff(self, place + Vector3.UP * 0.4, 1.0, CryptLook.SOUL.darkened(0.45))


func _count_awake() -> void:
	for n in range(_serials.size() - 1, -1, -1):
		if _horde.agents.find(_serials[n]) == -1:
			_serials.remove_at(n)
	awake = _serials.size()
	if awake == 0 and _waves_left <= 0 and _digging.is_empty():
		GameEvents.announced.emit("THE KING SLEEPS AGAIN  ·  HE PAYS YOU ONCE MORE")
		Sfx.play(&"chest")
		BlastRing.spawn(Level.of(self), global_position, 6.0, CryptLook.CANDLE)
		var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
		if orbs != null:
			orbs.add_burst(global_position, _SECOND_PAY, 18)


func _build() -> void:
	near_radius = 2.6
	add_part(CryptShapes.get_made("hoard foot", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.1, 0.0), Vector3(4.2, 0.4, 4.2), Basis(Vector3.UP, PI * 0.25))
		blocks.add_box(Vector3(0.0, 0.35, 0.0), Vector3(3.0, 0.4, 3.0))), Vector3.ZERO, CryptLook.get_dark())
	_gold = add_part(CryptShapes.get_made("hoard gold", _build_gold), Vector3.UP * 0.5, CryptLook.get_gold())
	for n in 4:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 4.0) * 2.7
		add_part(CryptShapes.get_urn(), out, CryptLook.get_bronze()).scale = Vector3.ONE * 1.2
		_curse.append(add_part(CryptShapes.get_flames(), out + Vector3.UP * 0.55, CryptLook.get_soul_flame()))
		_curse[-1].scale = Vector3.ONE * 1.5
	add_light(2.2, 11.0, 2.4)


func _build_gold(blocks: TombBlocks) -> void:
	blocks.add_drum(Vector3.ZERO, 1.35, 0.75, 0.55, 9)
	blocks.add_drum(Vector3.UP * 0.55, 0.75, 0.2, 0.4, 7)
	for n in 12:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.4) * (0.5 + 0.09 * n)
		blocks.add_box(out + Vector3.UP * maxf(0.75 - 0.055 * n, 0.12), Vector3(0.34, 0.14, 0.24), Basis.from_euler(Vector3(n * 0.7, n * 1.9, n * 0.4)))
	for n in 6:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6.0) * 0.36
		blocks.add_spike(out + Vector3.UP * 1.15, 0.09, 0.42)
	blocks.add_drum(Vector3.UP * 0.95, 0.40, 0.42, 0.26, 8)
