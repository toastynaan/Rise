extends SceneTree
## Starts one test file. Used by tests/run_all.sh.
##
##   godot --headless --fixed-fps 60 -s tests/run_test.gd -- horde
##
## Why this starter exists: a script passed with -s is compiled before Godot
## registers autoloads such as GameEvents. A test that uses game scripts
## would fail to compile. This starter uses no game scripts. It waits for
## startup to finish, then loads the real test file.


func _initialize() -> void:
	_start_test()


func _start_test() -> void:
	await process_frame

	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("No test name given. Example: -s tests/run_test.gd -- horde")
		quit(1)
		return

	var test_script: GDScript = load("res://tests/test_%s.gd" % arguments[0].get_slice(":", 0)) as GDScript
	if test_script == null or not test_script.can_instantiate():
		push_error("No test file named tests/test_%s.gd, or it has a mistake in it" % arguments[0])
		quit(1)
		return

	var test: Node = test_script.new() as Node
	root.add_child(test)
