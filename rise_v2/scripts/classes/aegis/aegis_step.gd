class_name AegisStep
extends TraitRule
## Base of the Aegis passives and class steps. Override what you need:
##
##   _on_struck(blow)     a blow landed anywhere
##   _on_answered(blow, foes)
##   _on_broke(broken)
##   _on_filled()

var aegis: AegisRules
var barrier: AegisBarrier


func _on_horde_ready() -> void:
	aegis = AegisRules.find(self)
	barrier = player.barrier
	barrier.struck.connect(_on_struck)
	barrier.broke.connect(_on_broke)
	barrier.filled.connect(_on_filled)
	aegis.answered.connect(_on_answered)


func _on_struck(_blow: AegisBlow) -> void:
	pass


func _on_answered(_blow: AegisBlow, _foes: Dictionary) -> void:
	pass


func _on_broke(_broken: BarrierBreak) -> void:
	pass


func _on_filled() -> void:
	pass
