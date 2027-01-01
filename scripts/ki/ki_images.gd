class_name KiImages
extends Node3D
## Every afterimage of the player: a faded copy that stands and punches what
## comes near. Used by Afterimage, Never There and Vanishing Fist.
##
##   var images: KiImages = KiImages.of(self)
##   var image: KiImages.Copy = images.leave(place, facing, 2.0)
##   image.damage = 6.0                 then set what it can do
##   images.get_images()                all that stand, oldest first
##   images.punched                     an image has struck somebody
##
## Enemies do not see them. An image summons nothing and copies neither
## another image nor a hand-fired skill.

signal punched(image: Copy, foe: Foe, way: Vector3)

const _GROUP: String = "ki_images"
const _DASH_SPEED: float = 32.0
const _DASH_WIDTH: float = 1.0
const _DASH_WORTH: float = 1.5
const _END_REACH: float = 2.8
const _END_WORTH: float = 3.0
const _FADE: float = 0.25
const _SOLID: float = 0.16
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)


class Copy:
	var place: Vector3
	var way: Vector3
	var left: float
	var damage: float = 6.0
	var rate: float = 0.5
	var reach: float = 2.4
	## Ends with a heavy blow all around it.
	var ends_heavy: bool = false
	## Repeats the next ability at this strength, once. 0 is never.
	var repeat_share: float = 0.0
	## How many Shocked enemies near copy its punches (Second Teacher).
	var teaches: int = 0
	var teach_tick: int = 0
	## How many enemies still fall through it (Open Corner). See OpenCorners.
	var corner: int = 0
	## The borrowed strength it strikes with once, or -1 (Ancestors). See
	## BorrowedBlow.
	var ancestor: int = -1
	var size: float = 1.0
	## The card its hits count for.
	var source: AbilityDefinition
	var wait: float = 0.15
	var goal: Vector3 = Vector3.INF
	var echo: KiEcho
	## Does something else than punch: func(image, delta) -> bool. Called
	## every tick. false ends the image.
	var act: Callable = Callable()
	var body: MeshInstance3D
	var struck: Dictionary = {}


var _player: PlayerController
var _images: Array[Copy] = []


static func of(source: Node) -> KiImages:
	var images: KiImages = source.get_tree().get_first_node_in_group(_GROUP) as KiImages
	if images == null:
		images = KiImages.new()
		Level.of(source).add_child(images)
	return images


func leave(place: Vector3, facing: Vector3, seconds: float) -> Copy:
	var image: Copy = Copy.new()
	image.place = place
	image.way = facing
	image.left = seconds
	image.body = KiLook.body(_SOLID)
	add_child(image.body)
	image.body.global_transform = SoulLook.aim(place, facing, Vector3.ONE)
	_images.append(image)
	return image


func get_images() -> Array[Copy]:
	return _images


## The image before `newest` runs to it, strikes all in between and is gone.
func dash_last_to(newest: Copy) -> void:
	for n in range(_images.size() - 1, -1, -1):
		var image: Copy = _images[n]
		if image != newest and image.source == newest.source and not image.goal.is_finite():
			image.goal = newest.place
			return


## Ends the oldest images of a card until only `most` stand.
func trim(source: AbilityDefinition, most: int) -> void:
	var standing: Array[Copy] = []
	for image in _images:
		if image.source == source and not image.goal.is_finite():
			standing.append(image)
	for n in standing.size() - most:
		standing[n].left = 0.0


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)
	_player.offense.after_fire.append(_on_fired)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.offense.after_fire.erase(_on_fired)


func _on_fired(ability: Ability) -> void:
	if ability.definition.school == Schools.School.NECROMANCY:
		return
	for image in _images:
		if image.repeat_share > 0.0 and image.echo == null and not image.goal.is_finite():
			image.echo = KiEcho.new(self, _player, image.place, image.repeat_share, ability)


func _physics_process(delta: float) -> void:
	for n in range(_images.size() - 1, -1, -1):
		var image: Copy = _images[n]
		image.left -= delta
		if image.echo != null:
			image.echo.step(delta)
		if image.goal.is_finite():
			_dash(image, delta)
		elif image.left <= 0.0:
			_finish(image)
			_images.remove_at(n)
			continue
		elif image.act.is_valid():
			if not image.act.call(image, delta):
				image.left = 0.0
		else:
			_stand(image, delta)
		if image.goal.is_finite() and image.place.distance_to(image.goal) < 0.05:
			_fade(image)
			_images.remove_at(n)


func _stand(image: Copy, delta: float) -> void:
	image.wait -= delta * _player.stats.get_school_rate(Schools.School.KI)
	if image.wait > 0.0:
		return
	var foe: Foe = LightningTargets.nearest(self, image.place, image.reach)
	if foe == null:
		image.wait = 0.1
		return
	image.wait = image.rate
	var way: Vector3 = RiftSpots.flat(foe.get_position() - image.place)
	image.way = way.normalized() if way.length_squared() > 0.001 else image.way
	image.body.global_transform = SoulLook.aim(image.place, image.way, Vector3.ONE * image.size)
	KiFx.punch(self, image.place + _CHEST, foe.get_position() + _CHEST, 0.9, false)
	foe.strike(_make_hit(image, image.damage, 4.0), image.way)
	punched.emit(image, foe, image.way)


func _dash(image: Copy, delta: float) -> void:
	var before: Vector3 = image.place
	image.place = before.move_toward(image.goal, _DASH_SPEED * delta)
	image.way = RiftSpots.flat(image.goal - before).normalized() if before.distance_to(image.goal) > 0.1 else image.way
	image.body.global_transform = SoulLook.aim(image.place, image.way, Vector3.ONE * image.size)
	for foe in LightningTargets.along(self, before, image.place, _DASH_WIDTH, image.struck):
		KiFx.punch(self, image.place + _CHEST, foe.get_position() + _CHEST, 1.0, false)
		foe.strike(_make_hit(image, image.damage * _DASH_WORTH, 7.0), image.way)
		punched.emit(image, foe, image.way)


func _finish(image: Copy) -> void:
	if image.ends_heavy:
		var hit: HitInfo = _make_hit(image, image.damage * _END_WORTH, 11.0)
		KiRules.find(self).open_blow(hit, image.place, image.way)
		var area: float = _player.stats.get_area_multiplier()
		Hits.circle(self, image.place, _END_REACH * area, hit)
		KiFx.ring(self, image.place, _END_REACH * area)
	_fade(image)


func _fade(image: Copy) -> void:
	if image.echo != null:
		image.echo.end()
	var look: ShaderMaterial = image.body.material_override
	var tween: Tween = create_tween()
	tween.tween_property(look, "shader_parameter/single_strength", 0.0, _FADE).from(1.0)
	tween.tween_callback(image.body.queue_free)


func _make_hit(image: Copy, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = _player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.KI)
	hit.source = image.source.id if image.source != null else &"ki_image"
	return hit


## An image close to the line from the camera to the player gets thinner.
func _process(_delta: float) -> void:
	for image in _images:
		var room: float = ClearView.get_room(self, image.place + Vector3.UP, 0.5, 1.8)
		(image.body.material_override as ShaderMaterial).set_shader_parameter("single_strength", lerpf(0.3, 1.0, room))
