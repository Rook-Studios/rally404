extends Node

var last_checkpoint_id: int = -1
var last_checkpoint_transform: Transform3D

var current_level: int = 0

var checkpoint_count := 0         # Total checkpoints on the current track
var current_checkpoint_id := 0    # The next expected checkpoint
var lap_count := 1                # Optional, to track number of laps
var win_con := 4

enum Medal { NONE, BRONZE, SILVER, GOLD }

var last_lap := false
var is_controller := false
var quick_restart := false

# --- Minor checkpoint wrong-way system ---

var last_minor_id: int = -1

# Aggregated wrong-way state (driven by reasons below)
var wrong_way: bool = false
signal wrong_way_changed(value: bool)

# NEW: skip judgement on next minor after respawn/teleport
var minor_baseline_pending: bool = false


# --- Wrong-way "reasons" API ---
# Multiple systems can request WRONG WAY (minor checkpoints, OOB, etc.)
# WRONG WAY is shown if ANY reason is active.
var _wrong_way_reasons: Dictionary = {}  # acts like a set of keys -> true


func is_wrong_way() -> bool:
	return _wrong_way_reasons.size() > 0


func set_wrong_way_reason(key: StringName, enabled: bool) -> void:
	var before := is_wrong_way()

	if enabled:
		_wrong_way_reasons[key] = true
	else:
		_wrong_way_reasons.erase(key)

	var after := is_wrong_way()
	if before != after:
		# Keep the old bool in sync for any code still reading it
		wrong_way = after
		wrong_way_changed.emit(wrong_way)


# Backwards-compatible setter.
# Prefer set_wrong_way_reason() from gameplay code.
func set_wrong_way(v: bool) -> void:
	set_wrong_way_reason(&"legacy", v)


func clear_wrong_way_reasons() -> void:
	_wrong_way_reasons.clear()
	# Sync + emit if needed
	if wrong_way != false:
		wrong_way = false
		wrong_way_changed.emit(false)


func reset_wrong_way_for_respawn() -> void:
	# Clear UI + make next minor set the baseline without triggering wrong-way.
	minor_baseline_pending = true
	last_minor_id = -1

	# Remove only the minor reason; keep OOB (or other) reasons if desired.
	set_wrong_way_reason(&"minor", false)

	# Also clear the legacy reason just in case something still uses set_wrong_way()
	set_wrong_way_reason(&"legacy", false)
