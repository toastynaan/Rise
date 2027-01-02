extends Node
## Gives the whole game its pixels. Registered as the autoload "GameScreen".
## See PixelScreen.


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	PixelScreen.put_on.call_deferred(get_tree().root)
