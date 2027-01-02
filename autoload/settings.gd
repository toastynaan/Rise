extends Node
## What the player has set: loudness, mouse and screen in the main menu, and the look of
## the picture in the pause menu.
## Registered as the autoload "Settings".
##
##   Settings.set_value(&"volume", 0.5)
##   Settings.get_value(&"mouse_speed")
##
## Everything is kept in a small file in the user's data folder. Tests use the
## values in _DEFAULTS and never write.

## Sent after every change, for what has to follow at once.
signal changed(key: StringName)

const _PATH: String = "user://settings.cfg"
const _SECTION: String = "settings"
const _DEFAULTS: Dictionary[StringName, Variant] = {
	&"volume": 1.0,
	&"mouse_speed": 1.0,
	&"invert_camera": false,
	&"fullscreen": true,
	# How many rows of pixels the picture has, and how rough it is. 1 is the normal
	# grain. See PixelScreen.
	&"picture_lines": 540.0,
	&"grain": 1.0,
}

var _values: Dictionary[StringName, Variant] = _DEFAULTS.duplicate()


func _ready() -> void:
	if Heroes.is_test():
		return
	var file: ConfigFile = ConfigFile.new()
	if file.load(_PATH) != OK:
		return
	for key in _DEFAULTS:
		var value: Variant = file.get_value(_SECTION, key, _DEFAULTS[key])
		if typeof(value) == typeof(_DEFAULTS[key]) and value != _DEFAULTS[key]:
			_values[key] = value
			_apply(key)


func get_value(key: StringName) -> Variant:
	return _values[key]


func get_default(key: StringName) -> Variant:
	return _DEFAULTS[key]


func set_value(key: StringName, value: Variant) -> void:
	_values[key] = value
	changed.emit(key)
	if Heroes.is_test():
		return
	_apply(key)
	var file: ConfigFile = ConfigFile.new()
	for each in _values:
		file.set_value(_SECTION, each, _values[each])
	file.save(_PATH)


## The camera reads its two values itself. See CameraRig.
func _apply(key: StringName) -> void:
	match key:
		&"volume":
			AudioServer.set_bus_volume_linear(0, _values[key])
		&"fullscreen":
			if _values[key]:
				get_window().mode = Window.MODE_FULLSCREEN
			else:
				get_window().mode = Window.MODE_WINDOWED
