class_name Ossian
extends NamedDead
## Ossian, the mage with the open book. Death Bolt's Epic form. He floats beside the
## player and throws the player's own Death Bolts, so his kills give Souls too. Every few
## seconds he reads aloud: six bolts rise out of the book, each for another enemy.

const _BOLT_SHARE: float = 0.8
const _SEE: float = 13.0
const _MOVEMENT: float = 1.1
const _PAGES: int = 6
const _PAGE_GAP: float = 0.07
const _PAGE_SHARE: float = 0.7

var _bolts: DeathBolt
var _pages_left: int = 0
var _page_wait: float = 0.0


func _init() -> void:
	kind = ArmySim.Kind.OSSIAN
	title = "OSSIAN, THE PREACHER"
	skill_every = 6.5


func _ready() -> void:
	_bolts = ability as DeathBolt


func _begin_skill() -> bool:
	if LightningTargets.nearest(army, summon.position, _SEE) == null:
		return false
	_raise_arms(_MOVEMENT)
	NecroFx.rise(army, summon.position, 1.5)
	Sfx.play(&"raise", -5.0)
	return true


func _on_skill_blow() -> void:
	_pages_left = _PAGES
	_page_wait = 0.0


## His hand throws one bolt at whoever he looks at.
func _on_blow() -> void:
	var foe: Foe = LightningTargets.nearest(army, summon.position, _SEE)
	if foe == null:
		return
	var way: Vector3 = get_way_to(foe.get_position())
	_bolts.shoot_from(_get_place(way, 0.35), way, foe, _BOLT_SHARE)
	Sfx.play(&"soul_bolt", -11.0)


func _step(delta: float) -> void:
	if _pages_left <= 0:
		return
	_page_wait -= delta
	if _page_wait <= 0.0:
		_page_wait = _PAGE_GAP
		_pages_left -= 1
		_read_page(_pages_left)


## The bolts leave in a ring and up, and bend down from there.
func _read_page(n: int) -> void:
	var foes: Array[Foe] = LightningTargets.around(army, summon.position, _SEE)
	if foes.is_empty():
		return
	foes.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(summon.position) < b.get_position().distance_squared_to(summon.position))
	var way: Vector3 = NecroFx.around(TAU * n / _PAGES) * 0.75 + Vector3.UP * 0.65
	var book: Vector3 = _get_place(summon.get_forward(), -0.4)
	_bolts.shoot_from(book, way.normalized(), foes[n % foes.size()], _PAGE_SHARE)
	NecroFx.wisps(army, book, Vector3.UP * 3.0, 2, 1.0)
	Sfx.play(&"soul_bolt", -12.0)


## A hand of his, `aside` meters to the right of his chest.
func _get_place(way: Vector3, aside: float) -> Vector3:
	return summon.position + (Vector3.UP * 1.3 + way * 0.6 + way.cross(Vector3.UP) * aside) * summon.size
