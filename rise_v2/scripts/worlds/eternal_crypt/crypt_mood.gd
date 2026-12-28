class_name CryptMood
extends WorldMood
## A WorldMood for the Eternal Crypt, with the mist and the light that falls
## through the vault. Files are in resources/worlds/eternal_crypt/.

@export_group("Crypt")
@export var mist_low: Color = Color(0.22, 0.42, 0.28)
@export var mist_pale: Color = Color(0.46, 0.68, 0.46)
@export_range(0.0, 1.0) var mist_strength: float = 0.55
@export var shaft_color: Color = Color(0.72, 0.84, 0.86)
@export_range(0.0, 1.0) var shaft_strength: float = 0.16
@export var soul_water: Color = Color(0.10, 0.36, 0.20)
@export var soul_gleam: Color = Color(0.56, 1.0, 0.62)
