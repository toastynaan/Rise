class_name KindledLook
extends RisenLook
## How the Kindled looks from moment to moment: the fire on the head, and the
## eyes and the emblem that burn with it. All three have the colour of the
## player's fire. When a Fusion changes that colour, they change with it. See
## FlameTone.
##
## The fire shows how strong he has become: it grows with every class, leaps up
## for a new level, and goes out when he dies.
##
## In the place of RisenLook: a child of RisenBody, named "Look". It expects a
## sibling named "Fire".

const _SHADER: Shader = preload("res://shaders/kindled/kindled_body.gdshader")
const _EYES: Shader = preload("res://shaders/kindled/kindled_eyes.gdshader")
const _EMBLEM: Texture2D = preload("res://assets/characters/the_kindled/kindled_emblem.png")
const _CLOTH: Texture2D = preload("res://assets/characters/the_kindled/kindled_cloth.png")
## Seconds until a new colour has taken over.
const _TURN_TIME: float = 0.8

var tone: FlameTone

var _old_tone: FlameTone
var _wanted: FlameTone
var _turned: float = 1.0
var _eye_material: ShaderMaterial = ShaderMaterial.new()
## The small copies of the fire in the portrait.
var _copies: Array[KindledFire] = []

@onready var _fire: KindledFire = $"../Fire"


func _dress() -> void:
	_body_material = FlameMeshes.make_paint(_SHADER)
	_body_material.set_shader_parameter("emblem", _EMBLEM)
	_body_material.set_shader_parameter("cloth", _CLOTH)
	_eye_material.shader = _EYES
	(_body.skeleton.get_node("Body") as MeshInstance3D).material_override = _body_material
	(_body.skeleton.get_node("Eyes") as MeshInstance3D).material_override = _eye_material
	_wanted = FlameTone.of(null)
	_paint(_wanted)


func _connect() -> void:
	super()
	_player.fusions.unlocked.connect(func(_fusion: FusionDefinition) -> void: _find_tone())
	# A build that was carried over from the floor above brings its fire along.
	_player.classes.changed.connect(_find_tone)
	_find_tone()


func dress_portrait(skeleton: Skeleton3D) -> void:
	super(skeleton)
	var copy: KindledFire = KindledFire.new()
	copy.skeleton = skeleton
	copy.clears_at = 0.1
	skeleton.add_child(copy)
	copy.paint(tone)
	_copies.append(copy)
	copy.tree_exiting.connect(func() -> void: _copies.erase(copy))


func _process(delta: float) -> void:
	super(delta)
	var alive: float = _get_alive()
	_feed(_fire, alive)
	for copy in _copies:
		_feed(copy, alive)
	_body_material.set_shader_parameter("emblem_strength", (0.62 + power * 0.75 + _flare * 0.9) * alive)
	_eye_material.set_shader_parameter("strength", (1.0 + _flare * 0.4) * alive)
	if _turned < 1.0:
		_turned = minf(_turned + delta / _TURN_TIME, 1.0)
		_paint(_old_tone.toward(_wanted, smoothstep(0.0, 1.0, _turned)))


func _feed(fire: KindledFire, alive: float) -> void:
	fire.power = power
	fire.strength = alive * (1.0 + _flare * 0.8)


func _find_tone() -> void:
	var found: FlameTone = FlameTone.of(_player)
	if found.warm.is_equal_approx(_wanted.warm):
		return
	_old_tone = tone
	_wanted = found
	_turned = 0.0
	flare(1.6)


func _paint(new_tone: FlameTone) -> void:
	tone = new_tone
	tone.give(_body_material)
	tone.give(_eye_material)
	_fire.paint(tone)
	for copy in _copies:
		copy.paint(tone)
