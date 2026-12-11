extends Node

## Minimal test runner for GAIS (no external framework).
## Run headless from the project folder:
##   godot --headless --path . res://tests/test_runner.tscn
## Or open tests/test_runner.tscn in the editor and press F6.
## Exit code: 0 = all passed, 1 = at least one test failed.
## A GDScript runtime error (SCRIPT ERROR) during a test also fails it (see GaisTestLogger).
## Only some suites: set `suites` in the inspector (see multiplayer_test_runner.tscn)
## or pass them on the command line:
##   godot --headless --path . res://tests/test_runner.tscn -- --suites=test_local_players,test_split_screen

const SUITES_DIR: String = "res://tests/suites/"

## Suite file names without .gd (e.g. "test_local_players"). Empty = all suites.
@export var suites: PackedStringArray = []


func _ready() -> void:
	# Wait one frame so all autoloads have run _ready()
	await get_tree().process_frame
	var failed: int = await run_all()
	# In the editor the output panel can lose the last lines if the game quits right away
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(1.0).timeout
	get_tree().quit(1 if failed > 0 else 0)


func run_all() -> int:
	var logger := GaisTestLogger.new()
	OS.add_logger(logger)
	var passed: int = 0
	var failed: int = 0
	var skipped: int = 0
	var files: PackedStringArray = DirAccess.get_files_at(SUITES_DIR)
	files.sort()
	var selected: PackedStringArray = _selected_suites()
	for file: String in files:
		file = file.trim_suffix(".remap")
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not selected.is_empty() and not selected.has(file.get_basename()):
			continue
		var script: GDScript = load(SUITES_DIR + file)
		if script == null:
			print("FAIL  %s: could not load script" % file)
			failed += 1
			continue
		print("\n== %s" % file.get_basename())
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			var test: GaisTestCase = script.new()
			test.tree = get_tree()
			logger.take_errors()  # errors of earlier frames belong to no test
			await test.before_each()
			await test.call(method_name)
			await test.after_each()
			for error: String in logger.take_errors():
				test.fail(error)
			if test._skip_reason != "":
				skipped += 1
				print("  SKIP  %s (%s)" % [method_name, test._skip_reason])
			elif test._failures.is_empty():
				passed += 1
				print("  ok    %s" % method_name)
			else:
				failed += 1
				print("  FAIL  %s" % method_name)
				for message: String in test._failures:
					print("        - %s" % message)
	print("\n%d passed, %d failed, %d skipped" % [passed, failed, skipped])
	OS.remove_logger(logger)
	return failed


## Command line --suites=a,b wins over the exported list
func _selected_suites() -> PackedStringArray:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--suites="):
			var result: PackedStringArray = []
			for entry: String in arg.trim_prefix("--suites=").split(",", false):
				result.append(entry.strip_edges().trim_suffix(".gd"))
			return result
	return suites
