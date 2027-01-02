class_name ResourceCodec
extends RefCounted
## Turns a value that holds the game's own resources into plain data that can be
## written to a file, and back.
##
##   file.store_var(ResourceCodec.pack(value))
##   value = ResourceCodec.unpack(file.get_var())
##
## A resource becomes its path. One inside another file, such as a milestone in
## the .tres of its ability, has a path like "res://a.tres::id". Typed arrays and
## dictionaries get their types back.
##
## unpack() sets `failed` when something it needs is no longer in the game.

const _KIND: String = "#"

static var failed: bool = false

## Files that own a resource inside them. They must stay loaded until it is read.
static var _owners: Dictionary[String, Resource] = {}


static func pack(value: Variant) -> Variant:
	if value is Resource:
		var path: String = (value as Resource).resource_path
		if path.is_empty():
			push_error("A resource without a file cannot be saved: %s" % value)
		return {_KIND: "resource", "path": path}
	if value is Object:
		push_error("Only resources can be saved, not %s" % value)
		return null
	if value is Array:
		var array: Array = value
		return {_KIND: "array", "type": array.get_typed_builtin(), "class": array.get_typed_class_name(), "script": _path_of(array.get_typed_script()), "items": _pack_all(array)}
	if value is Dictionary:
		var entries: Dictionary = value
		return {
			_KIND: "dictionary", "keys": _pack_all(entries.keys()), "values": _pack_all(entries.values()),
			"key_type": entries.get_typed_key_builtin(), "key_class": entries.get_typed_key_class_name(), "key_script": _path_of(entries.get_typed_key_script()),
			"value_type": entries.get_typed_value_builtin(), "value_class": entries.get_typed_value_class_name(), "value_script": _path_of(entries.get_typed_value_script())}
	return value


static func unpack(packed: Variant) -> Variant:
	failed = false
	var value: Variant = _unpack(packed)
	_owners.clear()
	return value


static func _unpack(packed: Variant) -> Variant:
	if not packed is Dictionary:
		return packed
	var data: Dictionary = packed
	match data.get(_KIND, ""):
		"resource":
			return _find(data["path"])
		"array":
			return Array(_unpack_all(data["items"]), data["type"], data["class"], _load_script(data["script"]))
		"dictionary":
			var keys: Array = _unpack_all(data["keys"])
			var values: Array = _unpack_all(data["values"])
			var plain: Dictionary = {}
			for n in keys.size():
				plain[keys[n]] = values[n]
			return Dictionary(plain, data["key_type"], data["key_class"], _load_script(data["key_script"]), data["value_type"], data["value_class"], _load_script(data["value_script"]))
	failed = true
	return null


static func _pack_all(values: Array) -> Array:
	var packed: Array = []
	for value: Variant in values:
		packed.append(pack(value))
	return packed


static func _unpack_all(values: Array) -> Array:
	var plain: Array = []
	for value: Variant in values:
		plain.append(_unpack(value))
	return plain


static func _find(path: String) -> Resource:
	var file: String = path.get_slice("::", 0)
	if not ResourceLoader.exists(file):
		failed = true
		return null
	_owners[file] = load(file)
	if path == file:
		return _owners[file]
	var found: Resource = null
	if ResourceLoader.has_cached(path):
		found = load(path)
	failed = failed or found == null
	return found


static func _path_of(script: Variant) -> String:
	if script == null:
		return ""
	return (script as Script).resource_path


static func _load_script(path: String) -> Variant:
	if path.is_empty():
		return null
	return load(path)
