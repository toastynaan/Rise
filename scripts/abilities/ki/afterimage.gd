extends Ability
## Afterimage (Ki). A sharp turn while running leaves an image of the player
## at the corner. It punches whatever comes near. See KiImages.
##
## Values read from the data file: damage, cooldown (seconds between images),
## time (seconds one stands), rate (seconds between its punches), reach, most.
##
## Switches set by tiers:
##   guard        seconds without harm on each sharp turn
##   is_perfect   an image ends with a heavy blow
##   dashes       the last image dashes to the new one and strikes on its way
##   many_bodies  an image repeats the next ability at this strength, once
##   swordsman    Waiting Swordsman, with Empty Sword. See WaitingSwordsman
##   partner      Doubles Partner, with Rebound. Read by ReboundRule
##   bones        Bones at the Corner, with Hollow Fist. See CornerBones
##   never_there  see NeverThere. The number is the seconds between two
##   teaches      Shocked enemies that copy an image (Galvanic Fist)
##   corner       enemies that fall through an image (Vanishing Blow)
##   ancestors    an image has a borrowed strength (Borrowed Strength)

## A turn is the angle between where the player runs now and where they ran
## this many ticks ago. 38 degrees, so one more key pressed is enough.
const _LOOK_BACK: int = 12
const _TURN: float = 0.66
const _RUNNING_SPEED: float = 2.5

var _ways: Array[Vector3] = []
var _never_there: NeverThere
## The next turn counts only after the player has run straight again.
var _turn_wait: int = 0


func _on_upgraded() -> void:
	if is_on("never_there") and _never_there == null and get_parent() == player.loadout:
		_never_there = NeverThere.new()
		_never_there.ability = self
		add_child(_never_there)


## It never fires by itself, so the base clock is not used.
func _physics_process(delta: float) -> void:
	if get_parent() != player.loadout:
		return
	_cooldown_left = maxf(_cooldown_left - delta * player.stats.get_school_rate(definition.school), 0.0)
	if not _has_turned():
		return
	KiRules.find(self).try_safe(value("guard"))
	if _cooldown_left <= 0.0:
		_cooldown_left = value("cooldown", 1.5)
		leave(player.global_position)


## Leaves an image. Never There does it too when none stands.
func leave(place: Vector3) -> void:
	var images: KiImages = KiImages.of(self)
	var image: KiImages.Copy = images.leave(place, player.get_facing_direction(), value("time", 2.0) * player.stats.get_duration_multiplier())
	image.damage = value("damage")
	image.rate = value("rate", 0.5)
	image.reach = scaled_area(value("reach", 2.4))
	image.ends_heavy = is_on("is_perfect")
	image.repeat_share = value("many_bodies")
	image.source = definition
	image.teaches = int(value("teaches"))
	image.corner = int(value("corner"))
	if is_on("ancestors"):
		BorrowedStrengthRule.shape_image(self, image)
	if is_on("swordsman"):
		WaitingSwordsman.paint(image.body.material_override)
		image.act = WaitingSwordsman.stand.bind(self)
	elif is_on("bones"):
		CornerBones.leave(self, image)
	if is_on("dashes"):
		images.dash_last_to(image)
	images.trim(definition, maxi(int(value("most", 3.0)), 1))
	Sfx.play(&"dash", -14.0)


func _has_turned() -> bool:
	_turn_wait -= 1
	var way: Vector3 = player.get_move_direction()
	if way.length() < 0.3 or player.get_horizontal_speed() < _RUNNING_SPEED:
		_ways.clear()
		return false
	_ways.append(way.normalized())
	if _ways.size() > _LOOK_BACK:
		_ways.remove_at(0)
	if _turn_wait > 0 or _ways[0].angle_to(_ways[-1]) < _TURN:
		return false
	_ways.clear()
	_turn_wait = _LOOK_BACK
	return true
