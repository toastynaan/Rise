class_name SchoolSlide
extends Node
## What one school does to the player's slide. The base of every script in
## this folder.
##
## SchoolSlides makes one for each school the player has enough cards of, and
## frees it when the cards are gone. A school overrides what it needs and
## leaves the rest alone.
##
## Several can be there at once. What a slide loses and what an enemy costs
## are multiplied, and every one of them may change the same blow.

var player: PlayerController


## The line the player reads when they gain it.
func get_news() -> String:
	return ""


## Every tick in which the player slides over the ground, after they moved.
func slide(_delta: float) -> void:
	pass


## The player has jumped out of a slide.
func jump_out() -> void:
	pass


## True if the slide goes past the enemy at `index` without a blow.
func is_spared(_index: int) -> bool:
	return false


## The slide is about to strike the enemy at `index`, up to 30 times a second
## while it is in reach. `hit` is for this enemy alone: change it here.
func before_blow(_hit: HitInfo, _index: int) -> void:
	pass


## Times the speed that striking an enemy costs. 0 is free.
func get_enemy_cost() -> float:
	return 1.0


## Times the speed the slide loses to the ground and the air.
func get_loss_share() -> float:
	return 1.0
