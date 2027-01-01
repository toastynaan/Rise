class_name SharedSentence
extends Node
## Shared Sentence, what Ice Prison becomes with Hollow Ice. The ice of the
## prisoner also stores every answer the barrier gives, wherever the player is.
## The limit on what Brittle ice may deal still holds. A child of an IcePrison.

const _SHARED: float = AegisRules.SHARE

var prison: IcePrison

var _aegis: AegisRules


func _ready() -> void:
	_aegis = AegisRules.find(self)
	if _aegis != null:
		_aegis.answered.connect(_on_answered)


func _on_answered(_blow: AegisBlow, foes: Dictionary) -> void:
	var ice: BrittleIce = prison.get_ice()
	if ice == null or foes.is_empty() or not prison.foe.is_alive():
		return
	var worth: float = 1.0 + _SHARED * (foes.size() - 1)
	ice.stored = minf(ice.stored + _aegis.make_hit(&"aegis_answer", _aegis.get_answer_damage() * worth).damage, ice.limit)
	var player: PlayerController = PlayerController.find(self)
	AegisFx.streak(self, player.global_position, prison.global_position)
	FrostFx.chips(self, prison.global_position + Vector3.UP * 1.2)
