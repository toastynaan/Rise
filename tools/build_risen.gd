extends SceneTree
## Writes the bodies the player can have, scenes/player/the_risen.tscn,
## the_kindled.tscn and the_snowbound.tscn: the model, the AnimationTree that
## blends its clips, and the scripts that move it. See RisenBody for the tree. All
## have the same skeleton and nearly the same clips, so only what they wear is
## different.
##
##   godot --headless -s tools/build_risen.gd
##
## Run it again after adding a clip in art_source/the_risen_crewneck/, or change
## the AnimationTree in the editor and leave this alone.

## Model, scene, the script of what hangs loose with its name, and the look.
const BODIES: Array[Array] = [
	["the_risen", "Springs", "res://scripts/risen/risen_springs.gd", "res://scripts/risen/risen_look.gd"],
	["the_kindled", "Cloak", "res://scripts/characters/kindled/kindled_cloak.gd", "res://scripts/characters/kindled/kindled_look.gd"],
	["the_snowbound", "Sheet", "res://scripts/characters/snowbound/snowbound_sheet.gd", "res://scripts/characters/snowbound/snowbound_look.gd"],
]
## Runs before what hangs loose, for a body that carries something.
const CARRIED: Dictionary[String, Array] = {
	"the_snowbound": ["Board", "res://scripts/characters/snowbound/snowbound_board.gd"],
}
const SKELETON: String = "TheRisen/Skeleton3D"
const SCRIPTS: String = "res://scripts/risen/"

## Seconds between two stances.
const STANCE_FADE: float = 0.12
const STANCES: Array[String] = ["ground", "air", "slide", "dash", "surf", "death"]
## Name, seconds to fade in, seconds to fade out, upper body only.
const GESTURES: Array[Array] = [
	["fidget_neck", 0.35, 0.40, false], ["fidget_hand", 0.35, 0.45, false],
	["cast_right", 0.05, 0.18, true], ["cast_left", 0.05, 0.18, true], ["cast_slash", 0.05, 0.18, true], ["cast_both", 0.06, 0.25, true],
	["hurt", 0.03, 0.16, true],
]
## The bones a gesture of the upper body moves. The spine stays with the legs,
## so he does not straighten up in the middle of a run.
const UPPER: Array[String] = ["chest", "neck", "head", "jaw"]
const UPPER_SIDES: Array[String] = [
	"shoulder", "upper_arm", "forearm", "hand", "thumb_1", "thumb_2", "index_1", "index_2", "middle_1", "middle_2", "ring_1", "ring_2", "little_1", "little_2",
]

var _root: Node3D


func _initialize() -> void:
	for body in BODIES:
		_build(body[0], body[1], body[2], body[3])
	quit()


func _build(id: String, loose_name: String, loose_script: String, look_script: String) -> void:
	_root = Node3D.new()
	_root.name = "Body"
	_root.set_script(load(SCRIPTS + "risen_body.gd"))
	# With this flag the scene keeps a link to the model and not a copy of it.
	var model: Node3D = (load("res://assets/characters/%s/%s.glb" % [id, id]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	model.name = "Model"
	model.rotation.y = PI
	_own(model, _root)
	_root.set_editable_instance(model, true)
	_add_skeleton_parts(model.get_node(SKELETON), CARRIED.get(id, []), [loose_name, loose_script])
	_add_tree()
	_own(_scripted(Node.new(), "Motion", "risen_motion.gd"), _root)
	_own(_scripted(Node.new(), "Gestures", "risen_gestures.gd"), _root)
	_own(_scripted(Node.new(), "Look", look_script), _root)
	_own(_scripted(Node3D.new(), "Dust", "risen_dust.gd"), _root)
	if id == "the_kindled":
		_own(_scripted(Node3D.new(), "Fire", "res://scripts/characters/kindled/kindled_fire.gd"), _root)

	var target: String = "res://scenes/player/%s.tscn" % id
	var packed: PackedScene = PackedScene.new()
	packed.pack(_root)
	print("Saved ", target, " result=", ResourceSaver.save(packed, target))
	_root.free()


func _add_skeleton_parts(skeleton: Node, carried: Array, loose: Array) -> void:
	# RisenBody switches these on once the player is ready.
	for part: Array in [["Lean", "risen_lean.gd"], ["Gaze", "risen_gaze.gd"], ["Feet", "risen_feet.gd"]]:
		_add_modifier(skeleton, part, false)
	if not carried.is_empty():
		_add_modifier(skeleton, carried, true)
	_add_modifier(skeleton, loose, true)


func _add_modifier(skeleton: Node, part: Array, is_active: bool) -> void:
	var modifier: SkeletonModifier3D = _scripted(SkeletonModifier3D.new(), part[0], part[1]) as SkeletonModifier3D
	modifier.active = is_active
	_own(modifier, skeleton)


func _scripted(node: Node, node_name: String, file: String) -> Node:
	node.name = node_name
	if not file.begins_with("res://"):
		file = SCRIPTS + file
	node.set_script(load(file))
	return node


func _own(node: Node, parent: Node) -> void:
	parent.add_child(node)
	node.owner = _root


# ------------------------------------------------------- The AnimationTree


func _add_tree() -> void:
	var tree: AnimationTree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = _make_blend_tree()
	_own(tree, _root)
	tree.anim_player = NodePath("../Model/AnimationPlayer")


func _make_blend_tree() -> AnimationNodeBlendTree:
	var blend: AnimationNodeBlendTree = AnimationNodeBlendTree.new()
	blend.add_node(&"idle", _clip("idle"), Vector2(-900, 0))
	blend.add_node(&"move", _line([["jog", 0.0], ["run", 1.0]], 0.0, 1.0), Vector2(-1100, 160))
	blend.add_node(&"pace", AnimationNodeTimeScale.new(), Vector2(-900, 160))
	blend.add_node(&"ground", AnimationNodeBlend2.new(), Vector2(-680, 60))
	blend.connect_node(&"pace", 0, &"move")
	blend.connect_node(&"ground", 0, &"idle")
	blend.connect_node(&"ground", 1, &"pace")
	blend.add_node(&"air", _line([["fall", -1.0], ["rise", 1.0]], -1.0, 1.0), Vector2(-680, 240))
	for n in range(2, STANCES.size()):
		blend.add_node(StringName(STANCES[n]), _clip(STANCES[n]), Vector2(-680, 240 + (n - 1) * 140))

	var stance: AnimationNodeTransition = AnimationNodeTransition.new()
	stance.xfade_time = STANCE_FADE
	for n in STANCES.size():
		stance.add_input(STANCES[n])
		# The steps go on where they were. Everything else starts over.
		stance.set_input_reset(n, STANCES[n] != "ground")
	blend.add_node(&"stance", stance, Vector2(-420, 160))
	for n in STANCES.size():
		blend.connect_node(&"stance", n, StringName(STANCES[n]))

	var last: StringName = &"stance"
	for n in GESTURES.size():
		last = _add_gesture(blend, GESTURES[n], last, n)
	blend.connect_node(&"output", 0, last)
	blend.set_node_position(&"output", Vector2(-160 + GESTURES.size() * 240, 160))
	return blend


func _add_gesture(blend: AnimationNodeBlendTree, gesture: Array, before: StringName, place: int) -> StringName:
	var id: StringName = StringName(gesture[0])
	var clip_id: StringName = StringName(String(id) + "_clip")
	var shot: AnimationNodeOneShot = AnimationNodeOneShot.new()
	shot.fadein_time = gesture[1]
	shot.fadeout_time = gesture[2]
	if gesture[3]:
		shot.filter_enabled = true
		for bone in _get_upper_bones():
			shot.set_filter_path(NodePath(SKELETON + ":" + bone), true)
	blend.add_node(clip_id, _clip(String(id)), Vector2(-160 + place * 240, 380))
	blend.add_node(id, shot, Vector2(-160 + place * 240, 160))
	blend.connect_node(id, 0, before)
	blend.connect_node(id, 1, clip_id)
	return id


func _get_upper_bones() -> Array[String]:
	var bones: Array[String] = UPPER.duplicate()
	for bone in UPPER_SIDES:
		bones.append(bone + ".L")
		bones.append(bone + ".R")
	return bones


func _clip(clip: String) -> AnimationNodeAnimation:
	var node: AnimationNodeAnimation = AnimationNodeAnimation.new()
	node.animation = StringName(clip)
	return node


## Clips on a line, blended by one number. They keep the same time, so the
## feet of a jog and a run land together.
func _line(clips: Array, least: float, most: float) -> AnimationNodeBlendSpace1D:
	var line: AnimationNodeBlendSpace1D = AnimationNodeBlendSpace1D.new()
	line.min_space = least
	line.max_space = most
	line.sync = true
	for entry: Array in clips:
		line.add_blend_point(_clip(entry[0]), entry[1], -1, StringName(entry[0]))
	return line
