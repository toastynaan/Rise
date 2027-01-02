class_name ForestMood
extends Resource
## One mood of the forest: the colours of its sky, its light and all that
## grows. The first world is warm and inviting: a sunny day in each of them, in
## the colours of an old photo and never in those of a cartoon.
## The frame is in the art style in GAME.md, and the pictures behind it are
## in designs/style/.
##
## The moods are in resources/forest/moods/. ForestWeather puts one on.

@export var display_name: String = ""

@export_group("Sky")
@export var high_color: Color = Color("5f88a4")
@export var low_color: Color = Color("bcc8c0")
@export var cloud_color: Color = Color("dedacd")
@export var cloud_shade: Color = Color("8d9aa1")
## How much of the sky the clouds take, 0 to 1.
@export_range(0.0, 1.0) var cloud_share: float = 0.6
## The glow over the way down.
@export var warm_color: Color = Color("dfc592")

@export_group("Haze")
## The haze on the side of the way down, and on the other side.
@export var mist_color: Color = Color("a8b39a")
@export var far_color: Color = Color("8fa39a")
## Where the haze begins and where it has swallowed everything, in meters.
@export var mist_begins: float = 14.0
@export var mist_ends: float = 185.0

@export_group("Light")
@export var sun_color: Color = Color("ffe3b4")
@export var sun_energy: float = 1.9
## How high the sun stands and where it comes from, in degrees. At 0 it
## shines from behind a player who walks to the way down.
@export_range(10.0, 90.0) var sun_height: float = 50.0
@export_range(-180.0, 180.0) var sun_turn: float = 40.0
@export var ambient_color: Color = Color("8f9ca3")
@export var ambient_energy: float = 0.62
## The light on the ground where leaves far above keep the sun away.
@export_range(0.0, 1.0) var shade_share: float = 0.6

@export_group("Ground")
@export var meadow_deep: Color = Color("3a4a2a")
@export var meadow_color: Color = Color("566234")
@export var meadow_light: Color = Color("7a7a43")
@export var path_color: Color = Color("94795a")
@export var stone_color: Color = Color("8f897c")
@export var worn_color: Color = Color("80613f")

@export_group("Rock and wood")
@export var rock_color: Color = Color("8c8678")
@export var rock_dark: Color = Color("504d48")
@export var moss_color: Color = Color("566430")
@export var bark_color: Color = Color("5f4834")

@export_group("Leaves")
@export var leaf_deep: Color = Color("1f3320")
@export var leaf_mid: Color = Color("40592b")
@export var leaf_tip: Color = Color("71793a")

@export_group("Water")
@export var water_color: Color = Color("2b4a4a")
@export var shallow_color: Color = Color("577568")
@export var gleam_color: Color = Color("c3cfbf")
