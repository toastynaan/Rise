class_name AdventurerParties
extends Node
## Sends parties of adventurers onto a floor and moves them along.
##
## Add as a child of the RunDirector, named "Parties". Each PartyPlan enters
## at its time, somewhere the player is not. See AdventurerParty.
##
## When the floor starts to collapse, everyone still alive leaves.

const _NAMES: Array[String] = [
	"Maren", "Oswin", "Tolk", "Ysolde", "Brannoch", "Petra", "Corvin", "Hale",
	"Isaura", "Dunstan", "Wren", "Garrick", "Sable", "Emeric", "Nadia", "Rook"]
const _ENTRY_GAP: float = 66.0

@export var plans: Array[PartyPlan] = []
## Where parties can enter.
@export var entries: PackedVector3Array = PackedVector3Array()
@export var way_down: Vector3 = Vector3.ZERO
## The share of the raid that must have passed before a party may leave.
@export_range(0.0, 1.0) var leaves_after: float = 0.7

var parties: Array[AdventurerParty] = []
## Parties that got down before the player.
var gone_down: int = 0

var _next: int = 0
var _names_left: Array[String] = []
var _player: PlayerController

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_run.phase_changed.connect(_on_phase_changed)
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _run.phase != RunDirector.Phase.RAID or _player == null:
		return
	while _next < plans.size() and _run.elapsed >= plans[_next].enters_at:
		send(plans[_next])
		_next += 1
	for party in parties.duplicate():
		party.step(_player.global_position, delta)


## Sends one party in now.
func send(plan: PartyPlan) -> AdventurerParty:
	var party: AdventurerParty = AdventurerParty.new(self, plan, _pick_entry(), _pick_names(plan.members.size()))
	party.ended.connect(func(ended: AdventurerParty) -> void: parties.erase(ended))
	parties.append(party)
	var text: String = "AN ADVENTURER HAS ENTERED THE FLOOR"
	if plan.members.size() > 1:
		text = "A PARTY OF %d HAS ENTERED THE FLOOR" % plan.members.size()
	GameEvents.announced.emit(text)
	Sfx.play(&"boss_roar", -8.0)
	return party


func get_way_down() -> Vector3:
	return way_down


## The way down is guarded for most of the raid.
func may_go_down() -> bool:
	return _run.is_exit_open() or _run.elapsed >= _run.floor_time * leaves_after


func note_gone_down(_party: AdventurerParty) -> void:
	gone_down += 1
	GameEvents.announced.emit("RIVALS HAVE GONE DEEPER")


func _connect() -> void:
	_player = PlayerController.find(self)


func _pick_entry() -> Vector3:
	var far: Array[Vector3] = []
	var best: Vector3 = entries[0]
	for entry in entries:
		if entry.distance_to(_player.global_position) > _ENTRY_GAP:
			far.append(entry)
		if entry.distance_to(_player.global_position) > best.distance_to(_player.global_position):
			best = entry
	if far.is_empty():
		return best
	return far.pick_random()


func _pick_names(count: int) -> Array[String]:
	var picked: Array[String] = []
	for n in count:
		if _names_left.is_empty():
			_names_left = _NAMES.duplicate()
			_names_left.shuffle()
		picked.append(_names_left.pop_back())
	return picked


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase == RunDirector.Phase.BREACH:
		for party in parties.duplicate():
			party.leave()
