class_name GaisTestLogger
extends Logger

## Collects GDScript runtime errors (SCRIPT ERROR) while the tests run, so a test whose code
## crashes halfway counts as failed even if all asserts before the crash passed.
## Engine errors (e.g. a missing icon file) and push_error()/push_warning() are not counted:
## some tests trigger those on purpose.

var _mutex := Mutex.new()
var _errors: PackedStringArray = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type != ERROR_TYPE_SCRIPT:
		return
	var text: String = rationale if rationale != "" else code
	_mutex.lock()
	_errors.append("SCRIPT ERROR: %s (%s:%d in %s)" % [text, file, line, function])
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


## Returns the errors collected since the last call and clears them
func take_errors() -> PackedStringArray:
	_mutex.lock()
	var result: PackedStringArray = _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return result
