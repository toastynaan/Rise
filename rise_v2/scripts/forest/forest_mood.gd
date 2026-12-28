class_name ForestMood
extends Resource
## One mood of the forest: the colours of its mist, its light and its ground.
## Doc 14 sets the frame: the cold light is the world, the warm light is
## where to go, and close things are nearly black.
##
## The moods are in resources/forest/moods/. ForestWeather puts one on.

@export var display_name: String = ""

@export_group("Sky and mist")
@export var high_color: Color = Color(0.05, 0.10, 0.20)
## The mist on the side of the way down.
@export var mist_color: Color = Color(0.22, 0.56, 0.62)
## The mist on the other side.
@export var far_color: Color = Color(0.32, 0.26, 0.52)
## The light over the way down.
@export var warm_color: Color = Color(0.98, 0.62, 0.36)
## Where the mist begins and where it has swallowed everything, in meters.
@export var mist_begins: float = 14.0
@export var mist_ends: float = 160.0

@export_group("Light")
@export var moon_color: Color = Color(0.70, 0.88, 1.0)
@export var moon_energy: float = 1.25
@export var ambient_color: Color = Color(0.50, 0.66, 0.78)
@export var ambient_energy: float = 0.85

@export_group("Ground")
@export var earth_color: Color = Color(0.14, 0.17, 0.20)
@export var moss_color: Color = Color(0.10, 0.23, 0.24)
@export var path_color: Color = Color(0.24, 0.27, 0.29)
@export var worn_color: Color = Color(0.36, 0.25, 0.20)

@export_group("What grows")
@export var grass_root: Color = Color(0.07, 0.14, 0.17)
@export var grass_tip: Color = Color(0.14, 0.38, 0.38)
@export var flower_color: Color = Color(0.80, 0.90, 0.86)
@export var leaf_deep: Color = Color(0.045, 0.075, 0.11)
@export var leaf_tip: Color = Color(0.07, 0.17, 0.20)

@export_group("Water")
@export var water_color: Color = Color(0.05, 0.15, 0.22)
@export var shallow_color: Color = Color(0.10, 0.30, 0.36)
@export var gleam_color: Color = Color(0.45, 0.80, 0.82)
