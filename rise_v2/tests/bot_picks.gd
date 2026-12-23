extends RefCounted
## How the balance bot chooses a level-up card and spends attribute
## points. A person reads the card. This is the bot's stand-in.
##
## Used by tests/test_bot.gd. A card is worth its upgrade steps, each
## counted by how much the ability wants that number (the upgrade's
## weight). A new ability is worth most while the build has few.
##
## Free points go to Vitality and one other attribute in turn: Might for
## Blade, Force and Ki, Wisdom for Necromancy, Fortitude for Aegis and
## Intelligence for every other school.
##
## The "careless" build is a bad start: any card, and the weakest class.

## The schools each build wants cards from.
const BUILDS: Dictionary = {
	"blade": [Schools.School.BLADE],
	"force": [Schools.School.FORCE],
	"necro": [Schools.School.NECROMANCY],
	"mixed": [Schools.School.BLADE, Schools.School.FORCE],
	"warlord": [Schools.School.NECROMANCY, Schools.School.FORCE],
	"deathblade": [Schools.School.NECROMANCY, Schools.School.BLADE],
	"fire": [Schools.School.FIRE],
	"frost": [Schools.School.FROST],
	"lightning": [Schools.School.LIGHTNING],
	"void": [Schools.School.VOID],
	"voidheart": [Schools.School.VOID],
	"soul": [Schools.School.SOUL],
	"twinsoul": [Schools.School.SOUL],
	"firefrost": [Schools.School.FIRE, Schools.School.FROST],
	"stormblade": [Schools.School.LIGHTNING, Schools.School.BLADE],
	"voidforce": [Schools.School.VOID, Schools.School.FORCE],
	"soulnecro": [Schools.School.SOUL, Schools.School.NECROMANCY],
	"ki": [Schools.School.KI],
	"shadowboxer": [Schools.School.KI],
	"blood": [Schools.School.BLOOD],
	"bloodbound": [Schools.School.BLOOD, Schools.School.NECROMANCY],
	"crimson": [Schools.School.BLOOD, Schools.School.BLADE],
	"bloodgrip": [Schools.School.BLOOD, Schools.School.FORCE],
	"inferno": [Schools.School.FIRE, Schools.School.FORCE],
	"legion": [Schools.School.FIRE, Schools.School.NECROMANCY],
	"hellfire": [Schools.School.FIRE, Schools.School.BLOOD],
	"coldsteel": [Schools.School.FROST, Schools.School.BLADE],
	"searing": [Schools.School.FIRE, Schools.School.BLADE],
	"cataclysm": [Schools.School.FORCE, Schools.School.FROST],
	"frozenlegion": [Schools.School.NECROMANCY, Schools.School.FROST],
	"redice": [Schools.School.BLOOD, Schools.School.FROST],
	"stormedge": [Schools.School.LIGHTNING, Schools.School.BLADE],
	"skyhold": [Schools.School.LIGHTNING, Schools.School.FORCE],
	"plasma": [Schools.School.FIRE, Schools.School.LIGHTNING],
	"absolutestorm": [Schools.School.LIGHTNING, Schools.School.FROST],
	"liveblood": [Schools.School.BLOOD, Schools.School.LIGHTNING],
	"martyr": [Schools.School.BLOOD, Schools.School.AEGIS],
	"stormlegion": [Schools.School.LIGHTNING, Schools.School.NECROMANCY],
	"deathdominion": [Schools.School.SOUL, Schools.School.NECROMANCY],
	"outofbody": [Schools.School.SOUL, Schools.School.FORCE],
	"deathwarrant": [Schools.School.SOUL, Schools.School.BLADE],
	"openvein": [Schools.School.BLOOD, Schools.School.VOID],
	"dimstorm": [Schools.School.LIGHTNING, Schools.School.VOID],
	"countercurrent": [Schools.School.LIGHTNING, Schools.School.AEGIS],
	"worldcut": [Schools.School.VOID, Schools.School.BLADE],
	"terminal": [Schools.School.VOID, Schools.School.FORCE],
	"riftlegion": [Schools.School.VOID, Schools.School.NECROMANCY],
	"riftfire": [Schools.School.FIRE, Schools.School.VOID],
	"divineflame": [Schools.School.FIRE, Schools.School.AEGIS],
	"frozendimension": [Schools.School.FROST, Schools.School.VOID],
	"hollowice": [Schools.School.FROST, Schools.School.AEGIS],
	"soulreaver": [Schools.School.BLOOD, Schools.School.SOUL],
	"soulflame": [Schools.School.FIRE, Schools.School.SOUL],
	"winterspirit": [Schools.School.FROST, Schools.School.SOUL],
	"abyss": [Schools.School.VOID, Schools.School.SOUL],
	"spiritstorm": [Schools.School.LIGHTNING, Schools.School.SOUL],
	"aegis": [Schools.School.AEGIS],
	"vanguard": [Schools.School.AEGIS],
	"shatterguard": [Schools.School.AEGIS, Schools.School.BLADE],
	"recoil": [Schools.School.AEGIS, Schools.School.FORCE],
	"deathwatch": [Schools.School.AEGIS, Schools.School.NECROMANCY],
	"galvanicfist": [Schools.School.KI, Schools.School.LIGHTNING],
	"vanishingblow": [Schools.School.VOID, Schools.School.KI],
	"borrowedstrength": [Schools.School.SOUL, Schools.School.KI],
	"emptysword": [Schools.School.KI, Schools.School.BLADE],
	"rebound": [Schools.School.KI, Schools.School.FORCE],
	"hollowfist": [Schools.School.KI, Schools.School.NECROMANCY],
	"heartbeat": [Schools.School.BLOOD, Schools.School.KI],
	"dragonfist": [Schools.School.FIRE, Schools.School.KI],
	"whitecrane": [Schools.School.KI, Schools.School.FROST],
	"misdirection": [Schools.School.AEGIS, Schools.School.VOID],
	"afterlife": [Schools.School.SOUL, Schools.School.AEGIS],
	"brokenguard": [Schools.School.KI, Schools.School.AEGIS],
	"careless": [Schools.School.FIRE, Schools.School.BLOOD, Schools.School.FROST],
}

## The class a build asks for, where its school has two.
const CLASSES: Dictionary = {"void": &"riftwalker", "voidheart": &"voidheart", "soul": &"soulreaper", "twinsoul": &"twinsoul", "ki": &"monk", "shadowboxer": &"shadowboxer", "aegis": &"bulwark", "vanguard": &"vanguard"}

## How many abilities of one school the bot takes while the other has none.
const _MOST_BEFORE_SECOND: int = 3
const _MIGHT_SCHOOLS: Array = [Schools.School.BLADE, Schools.School.FORCE, Schools.School.KI]

var _player: PlayerController
var _class: StringName = &""
## The schools the build wants cards from.
var _schools: Array = []
var _points_spent: int = 0
var _is_careless: bool = false


func _init(player: PlayerController, build: String) -> void:
	_player = player
	_schools = BUILDS.get(build, BUILDS["mixed"])
	_class = CLASSES.get(build, &"")
	_is_careless = build == "careless"


## The ability the bot starts with: a random one of its first school
## that can start a run. The core offers three random schools, and the
## bot's own may not be among them.
func pick_first_ability() -> AbilityDefinition:
	var choices: Array[AbilityDefinition] = []
	for definition in _player.ability_pool.abilities:
		if definition.kind == AbilityDefinition.Kind.AUTO and definition.can_start_run and definition.school == _schools[0]:
			choices.append(definition)
	return choices.pick_random()


## Spends every free point. Connect to LevelUpFlow.level_finished.
func spend_points(_level: int) -> void:
	var first: PlayerStats.Attribute = PlayerStats.Attribute.INTELLIGENCE
	if _schools.any(func(school: int) -> bool: return school in _MIGHT_SCHOOLS):
		first = PlayerStats.Attribute.MIGHT
	if Schools.School.NECROMANCY in _schools:
		first = PlayerStats.Attribute.WISDOM
	elif Schools.School.AEGIS in _schools:
		first = PlayerStats.Attribute.FORTITUDE
	while _player.stats.free_points > 0:
		_points_spent += 1
		if _points_spent % 2 == 0:
			_player.stats.spend_free_point(first)
		else:
			_player.stats.spend_free_point(PlayerStats.Attribute.VITALITY)


## The index of the card to take. With two schools the bot leans to
## whichever has fewer cards so far.
func pick(options: Array[ChoiceOption]) -> int:
	# A choice of forms. The bot has no opinion, so every form gets played.
	if options[0].payload is AbilityMilestone:
		return randi() % options.size()
	if options[0].payload is ClassOffer:
		return _pick_class(options)
	# A passive, an upgrade or the basic to give up: every one gets played.
	if options[0].payload is Passive or options[0].payload is PassiveUpgrade or options[0].payload is Ability:
		return randi() % options.size()
	# The first of the two merge cards makes them one.
	if options[0].tag.begins_with("MERGE"):
		return 0
	if _is_careless:
		return randi() % options.size()
	var wanted: int = _schools[0]
	for school: int in _schools:
		if _player.loadout.get_school_cards(school) < _player.loadout.get_school_cards(wanted):
			wanted = school
	var best: int = 0
	var best_score: float = -INF
	for index in options.size():
		var score: float = _score(options[index], wanted)
		if score > best_score:
			best_score = score
			best = index
	return best


## The build's own class if it is offered, or else one that fits all its
## schools, or else the rarest.
func _pick_class(options: Array[ChoiceOption]) -> int:
	var best: int = 0
	var best_score: float = -INF
	for index in options.size():
		var offer: ClassOffer = options[index].payload
		var score: float = offer.tier + randf() * 0.5
		if _is_careless:
			score = -score
		elif offer.definition.id == _class:
			score += 20.0
		if not _is_careless and offer.definition.schools.size() == _schools.size() and _schools.all(func(school: int) -> bool: return school in offer.definition.schools):
			score += 10.0
		if score > best_score:
			best_score = score
			best = index
	return best


func _score(option: ChoiceOption, wanted: int) -> float:
	var definition: AbilityDefinition = option.payload as AbilityDefinition
	if definition == null:
		return 0.0
	# A third school closes the door on the build's second one.
	if definition.school not in _schools:
		return -10.0
	var is_new: bool = definition.kind == AbilityDefinition.Kind.AUTO and _player.loadout.find(definition) == null
	if is_new and _count_abilities(definition.school) >= _MOST_BEFORE_SECOND and _lacks_a_school():
		return -5.0
	var score: float = 1.0
	if definition.school == wanted:
		score += 0.5
	if is_new:
		score += 3.0 - _player.loadout.get_abilities().size()
	if option.is_special:
		score += 4.0
	for stat: String in option.rolls:
		score += option.rolls[stat] * definition.find_upgrade(stat).weight
	return score


## True while a school of the build has no card yet. Its slots are kept.
func _lacks_a_school() -> bool:
	return _schools.any(func(school: int) -> bool: return _player.loadout.get_school_cards(school) == 0)


func _count_abilities(school: int) -> int:
	return _player.loadout.get_abilities().filter(func(ability: Ability) -> bool: return ability.definition.school == school).size()
