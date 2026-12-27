extends Control
## The line near the bottom of the screen that says what the place or gate
## in front of the player wants, with a bar while it is being done.
##
## Attach to a full-screen Control in the HUD, named "Hint". It reads the
## WorldMap.

var _map: WorldMap
var _label: Label
var _bar: ProgressBar


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.offset_top = -270.0
	column.offset_bottom = -200.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_label = UiKit.label("", 24)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_label)
	_bar = UiKit.bar(UiKit.GOLD, Vector2(320.0, 10.0))
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_bar)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _map == null:
		return
	var text: String = _map.get_hint()
	_label.text = text
	_bar.value = _map.get_hint_share()
	_bar.visible = not text.is_empty() and _bar.value > 0.0


func _connect() -> void:
	_map = WorldMap.find(self)
	visible = _map != null
