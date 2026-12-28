class_name ForestMood
extends Resource
## One mood of the forest: the colours of its sky, its light and all that
## grows. The first world is warm and inviting: a sunny day in each of them.
## The frame is in the art style in GAME.md, and the pictures behind it are
## in designs/style/.
##
## The moods are in resources/forest/moods/. ForestWeather puts one on.

@export var display_name: String = ""

@export_group("Sky")
@export var high_color: Color = Color("3aa6ea")
@export var low_color: Color = Color("b4e8f2")
@export var cloud_color: Color = Color("fffaf0")
@export var cloud_shade: Color = Color("b8dcee")
## How much of the sky the clouds take, 0 to 1.
@export_range(0.0, 1.0) var cloud_share: float = 0.6
## The glow over the way down.
@export var warm_color: Color = Color("ffe09a")

@export_group("Haze")
## The haze on the side of the way down, and on the other side.
@export var mist_color: Color = Color("bfe6c0")
@export var far_color: Color = Color("a4dcd4")
## Where the haze begins and where it has swallowed everything, in meters.
@export var mist_begins: float = 26.0
@export var mist_ends: float = 250.0

@export_group("Light")
@export var sun_color: Color = Color("ffe9bc")
@export var sun_energy: float = 1.25
## How high the sun stands and where it comes from, in degrees. At 0 it
## shines from behind a player who walks to the way down.
@export_range(10.0, 90.0) var sun_height: float = 50.0
@export_range(-180.0, 180.0) var sun_turn: float = 40.0
@export var ambient_color: Color = Color("c6d8d6")
@export var ambient_energy: float = 0.80
## The light on the ground where leaves far above keep the sun away.
@export_range(0.0, 1.0) var shade_share: float = 0.6

@export_group("Ground")
@export var meadow_deep: Color = Color("3f8f2e")
@export var meadow_color: Color = Color("68ab33")
@export var meadow_light: Color = Color("9cc642")
@export var path_color: Color = Color("d2ad79")
@export var stone_color: Color = Color("c6b28c")
@export var worn_color: Color = Color("c69a68")

@export_group("Rock and wood")
@export var rock_color: Color = Color("b9a077")
@export var rock_dark: Color = Color("94866f")
@export var moss_color: Color = Color("7bab3a")
@export var bark_color: Color = Color("94603a")

@export_group("Leaves")
@export var leaf_deep: Color = Color("1e6e2c")
@export var leaf_mid: Color = Color("4f9f2a")
@export var leaf_tip: Color = Color("a8d43c")

@export_group("Water")
@export var water_color: Color = Color("2a8fa6")
@export var shallow_color: Color = Color("63c1c0")
@export var gleam_color: Color = Color("effcf4")
