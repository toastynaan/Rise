class_name CryptDeck
extends RefCounted
## Deals the pieces and what they hold over the plots of the Eternal Crypt. A
## big piece only gets a plot that is big enough, the same kind of piece never
## stands side by side if it can be helped, and the gifts are spread out. The
## chapel with the first shrine and a tomb with a chest are always at the foot
## of the stair, one on each side.
##
##   CryptDeck.new(crypt).deal(plots, near)

## How many places are tried for each piece. More spreads them out better.
const _TRIES: int = 7
## A tomb looks to the avenue, but one in this many looks along it.
const _ODD_ONE: int = 5

var _crypt: EternalCrypt
var _free: Array[Vector3] = []
## What stands already: the place, the kind of piece and what it holds.
var _dealt: Array[Array] = []


func _init(crypt: EternalCrypt) -> void:
	_crypt = crypt


## `near` are the two plots at the foot of the stair.
func deal(plots: Array[Vector3], near: Array[Vector3]) -> void:
	_free = plots.duplicate()
	var first: Array = _crypt.shuffled([ChapelPiece.new().hold(CryptPiece.Gift.SHRINE), MausoleumPiece.new().hold(CryptPiece.Gift.CHEST)])
	for n in near.size():
		_free.erase(near[n])
		_place(first[n], near[n])
	var pieces: Array = _crypt.shuffled(_make_deck())
	# The widest first, or no plot is left for them.
	pieces.sort_custom(func(a: CryptPiece, b: CryptPiece) -> bool: return a.radius > b.radius)
	for piece: CryptPiece in pieces:
		if not _free.is_empty():
			_place(piece, _take_plot(piece))


func _make_deck() -> Array:
	var gifts: Array = [CryptPiece.Gift.SHRINE, CryptPiece.Gift.HOARD]
	var deck: Array = [
		ThroneHallPiece.new().hold(CryptPiece.Gift.HOARD), ChapelPiece.new().hold(CryptPiece.Gift.SHRINE),
		OssuaryPiece.new().hold(gifts[0]), OssuaryPiece.new().hold(gifts[1]), OssuaryPiece.new(),
		CatacombPiece.new().hold(CryptPiece.Gift.CHEST), CatacombPiece.new().hold(CryptPiece.Gift.CHEST),
		SealedTombPiece.new().hold(CryptPiece.Gift.CHEST),
		SoulCourtPiece.new(), SoulCourtPiece.new(), SoulCourtPiece.new(), SoulCourtPiece.new().hold(CryptPiece.Gift.ALTAR),
		GraveFieldPiece.new().hold(CryptPiece.Gift.GRAVE), GraveFieldPiece.new(), GraveFieldPiece.new(), GraveFieldPiece.new(true), GraveFieldPiece.new(true),
		TombRowPiece.new().hold(CryptPiece.Gift.FORGE), TombRowPiece.new(), TombRowPiece.new(),
		MausoleumPiece.new().hold(CryptPiece.Gift.CHEST), MausoleumPiece.new(), MausoleumPiece.new(), MausoleumPiece.new(),
		SpirePiece.new(), SpirePiece.new(), SpirePiece.new(), SpirePiece.new()]
	return deck


func _place(piece: CryptPiece, plot: Vector3) -> void:
	var at: Vector2 = Vector2(plot.x, plot.y)
	var yaw: float = signf(at.x) * PI * 0.5
	if _crypt.dice.randi_range(1, _ODD_ONE) == 1:
		yaw = PI
	_crypt.stand(piece, at, yaw)
	_dealt.append([at, piece.get_script(), piece.gift])


## Of a few plots that are wide enough, the one furthest from its like.
func _take_plot(piece: CryptPiece) -> Vector3:
	var best: Vector3 = _free[0]
	var best_gap: float = -INF
	for plot: Vector3 in _crypt.shuffled(_free).slice(0, maxi(_TRIES, 1)):
		var gap: float = _get_gap(piece, Vector2(plot.x, plot.y))
		if plot.z < piece.radius:
			gap -= 200.0 * (piece.radius - plot.z)
		if gap > best_gap:
			best_gap = gap
			best = plot
	_free.erase(best)
	return best


func _get_gap(piece: CryptPiece, at: Vector2) -> float:
	var nearest: float = 120.0
	for other in _dealt:
		if other[1] == piece.get_script():
			nearest = minf(nearest, at.distance_to(other[0]))
		elif piece.gift != CryptPiece.Gift.NONE and other[2] != CryptPiece.Gift.NONE:
			nearest = minf(nearest, at.distance_to(other[0]) * 1.4)
	return nearest
