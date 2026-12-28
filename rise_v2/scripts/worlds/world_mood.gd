class_name WorldMood
extends Resource
## The colours, the light and the air of one of the worlds below the forest.
##
## Files are in resources/worlds/<world>/. WorldWeather puts one on, and
## WorldLook paints every shared material with it. The forest has its own:
## see ForestMood.
##
## The art style (GAME.md): big flat shapes, dark in front and bright behind,
## cold light for the world and warm light for where to go.

@export var display_name: String = ""

@export_group("Sky and haze")
## A world may bring its own sky. It gets the same parameters as world_sky.
@export var sky: Shader
@export var high_color: Color = Color(0.05, 0.08, 0.16)
## The haze on the side of the way down, and on the other side.
@export var mist_color: Color = Color(0.20, 0.42, 0.50)
@export var far_color: Color = Color(0.18, 0.20, 0.34)
## The light over the way down.
@export var warm_color: Color = Color(1.0, 0.62, 0.32)
@export var mist_begins: float = 14.0
@export var mist_ends: float = 150.0
## Two rows of far shapes along the horizon. 0 draws none.
@export var ridge_color: Color = Color(0.08, 0.10, 0.16)
@export_range(0.0, 1.0) var ridge_height: float = 0.3
## 0 is rolling hills, 1 is towers and spires.
@export_range(0.0, 1.0) var ridge_sharpness: float = 0.4
@export_range(0.0, 1.0) var stars: float = 0.0
@export_range(0.0, 1.0) var clouds: float = 0.0
@export var cloud_color: Color = Color(0.4, 0.4, 0.55)

@export_group("Light")
@export var sun_color: Color = Color(0.75, 0.86, 1.0)
@export var sun_energy: float = 1.2
## How high it stands, and from where it shines, in degrees.
@export var sun_height: float = 46.0
@export var sun_turn: float = 152.0
@export var ambient_color: Color = Color(0.50, 0.58, 0.74)
@export var ambient_energy: float = 0.9
## How bright bodies are painted. 0 is for the dark, 1 for full daylight.
@export_range(0.0, 1.0) var body_day: float = 0.0
@export var exposure: float = 1.0
@export var glow: float = 0.6
@export var saturation: float = 1.1

@export_group("Ground")
@export var ground_color: Color = Color(0.20, 0.22, 0.26)
@export var patch_color: Color = Color(0.25, 0.28, 0.31)
## Pools of light with hard edges.
@export var pool_color: Color = Color(0.36, 0.42, 0.44)
@export_range(0.0, 1.0) var pool_share: float = 0.25
@export var path_color: Color = Color(0.38, 0.35, 0.32)
@export var worn_color: Color = Color(0.32, 0.27, 0.24)
@export var steep_color: Color = Color(0.13, 0.13, 0.17)
## The third map channel shines in this colour, in cracks.
@export var vein_color: Color = Color(0.4, 0.9, 1.0)
@export var vein_shine: float = 1.5
## How clearly paths are laid with flat stones, 0 to 1.
@export_range(0.0, 1.0) var paving: float = 0.6

@export_group("Stone")
@export var rock_color: Color = Color(0.42, 0.42, 0.48)
@export var rock_dark: Color = Color(0.16, 0.16, 0.22)
@export var moss_color: Color = Color(0.22, 0.34, 0.32)
@export_range(0.0, 1.0) var moss: float = 0.4
@export var crack_color: Color = Color(0.07, 0.06, 0.08)

@export_group("What grows")
@export var leaf_deep: Color = Color(0.10, 0.20, 0.16)
@export var leaf_mid: Color = Color(0.18, 0.34, 0.24)
@export var leaf_tip: Color = Color(0.34, 0.52, 0.30)
@export var bark_color: Color = Color(0.28, 0.20, 0.17)

@export_group("When the floor collapses")
@export var doom_haze: Color = Color(0.30, 0.05, 0.06)
@export var doom_sun: Color = Color(1.0, 0.50, 0.32)
@export var doom_ambient: Color = Color(0.52, 0.32, 0.38)
