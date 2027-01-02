class_name SpiritSword
extends MeshInstance3D
## The sword of the Blade school, as the eye sees it: black steel with light in it.
## The light is white, until a Fusion gives it a colour. It cuts nothing by itself.
##
##   var sword: SpiritSword = SpiritSword.make(1.3, school)
##   add_child(sword)
##   sword.appear(0.2)         it grows from its pommel to its point
##   sword.flash(0.15)         white-hot for a moment
##   sword.fade(0.3)           it comes apart where it is, then frees itself
##   sword.shatter(way)        it breaks into splinters that fly along `way`
##
## It points along -Z, and its guard is where the node is. The model is made by
## art_source/blade_sword/build_sword.py. Its blade is 1 m long, so the scale of the
## node is the length of the blade.

const _MODEL: PackedScene = preload("res://schools/blade/shared/spirit_sword.glb")
const _STEEL: Shader = preload("res://schools/blade/shared/spirit_steel.gdshader")
const _EDGE: Shader = preload("res://schools/blade/shared/spirit_steel_edge.gdshader")
const _SPLINTERS: int = 9

static var _shape: Mesh

## The length of its blade in meters.
var length: float = 1.0
var school: int = Schools.School.BLADE

## How much of it is there, how far it has come apart, how white-hot it is, and
## a number of its own. See spirit_steel.gdshaderinc.
var _life: Vector4 = Vector4(1.0, 0.0, 0.0, randf())


static func make(blade_length: float, its_school: int) -> SpiritSword:
	var sword: SpiritSword = SpiritSword.new()
	sword.mesh = _get_shape()
	sword.length = blade_length
	sword.scale = Vector3.ONE * blade_length
	sword.repaint(its_school)
	sword._show_life()
	return sword


## Gives it the colours of a school. See BladePaint.
func repaint(its_school: int) -> void:
	school = its_school
	var steel: ShaderMaterial = BladePaint.make(_STEEL, its_school)
	steel.next_pass = BladePaint.make(_EDGE, its_school)
	material_override = steel


## Shows `share` of it, from the pommel on. 1 is the whole sword.
func set_form(share: float) -> void:
	_life.x = share
	_show_life()


func appear(seconds: float) -> void:
	set_form(0.0)
	_life.z = 1.0
	create_tween().tween_method(set_form, 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	create_tween().tween_method(_set_heat, 1.0, 0.0, seconds * 1.6)


func flash(seconds: float) -> void:
	create_tween().tween_method(_set_heat, 1.0, 0.0, seconds)


## It comes apart where it is, and is then gone.
func fade(seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_set_gone, 0.0, 1.0, seconds)
	tween.tween_callback(queue_free)


## It breaks into splinters. What is left of it is gone at once.
func shatter(way: Vector3, speed: float = 7.0) -> void:
	var along: Vector3 = -global_basis.z.normalized() * length
	for n in _SPLINTERS:
		var place: Vector3 = global_position + along * randf()
		var out: Vector3 = Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5).normalized()
		SteelShards.fly(self, place, (way + out * 0.9) * speed * randf_range(0.4, 1.1), length * randf_range(0.16, 0.34), school)
	queue_free()


func _set_gone(share: float) -> void:
	_life.y = share
	_show_life()


func _set_heat(share: float) -> void:
	_life.z = share
	_show_life()


func _show_life() -> void:
	set_instance_shader_parameter("life", _life)


static func _get_shape() -> Mesh:
	if _shape == null:
		var model: Node = _MODEL.instantiate()
		_shape = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		model.free()
	return _shape
