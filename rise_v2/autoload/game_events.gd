extends Node
## Game-wide signals. Registered as the autoload "GameEvents".
##
## Use this only for events that many unrelated scripts care about. Two
## nodes in the same scene should connect to each other directly.

signal player_died
## Ask the camera to shake. Strength is roughly 0 (none) to 1 (very strong).
signal camera_shake_requested(strength: float)
## A boss noticed the player. The HUD shows its health bar.
signal boss_awakened(enemy: BigEnemy)
## A short line for the middle of the screen, for example a warning.
signal announced(text: String)
