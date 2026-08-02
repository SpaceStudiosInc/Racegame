extends Node2D

# ── Race Config ──
@export var total_laps := 3
@export var countdown_seconds := 3.0
@export var hud: Control
@export var finish_line: Area2D
@export var checkpoint: Area2D
@export var pit: Area2D
@export var pit_wait_time := 1.0
@export var leaderboard_scene: PackedScene

# ── Dialogue ──
@export var pre_race_dialogue: Array[DialogueLine] = []
@export var win_dialogue: Array[DialogueLine] = []
@export var crash_dialogue: Array[DialogueLine] = []

enum RaceState { DIALOGUE_PRE, COUNTDOWN, RACING, FINISHED }

var state: RaceState = RaceState.COUNTDOWN
var countdown_time := 0.0
var race_time := 0.0
var racer_data := {}
var finish_order: Array = []

signal lap_completed(racer, lap_number, lap_time)
signal race_finished(racer, place, total_time)

func _ready() -> void:
	await get_tree().process_frame

	_register_racers()
	_lock_all_racers(true)
	finish_line.body_entered.connect(_on_finish_entered)
	checkpoint.body_entered.connect(_on_checkpoint_entered)
	if pit:
		pit.body_entered.connect(_on_pit_entered)
	if hud:
		hud.update_lap(0, total_laps, 0.0, 0.0)

	if not pre_race_dialogue.is_empty() and not PlayerProgress.is_quick_play:
		state = RaceState.DIALOGUE_PRE
		Dialogue.play(pre_race_dialogue, _begin_countdown)
	else:
		_begin_countdown()

func _begin_countdown() -> void:
	state = RaceState.COUNTDOWN
	countdown_time = countdown_seconds

func _register_racers() -> void:
	for racer in get_tree().get_nodes_in_group("car") + get_tree().get_nodes_in_group("npc_car"):
		racer_data[racer] = {
			"lap": 0,
			"checkpoint_passed": false,
			"lap_start": 0.0,
			"lap_times": [],
			"finished": false,
			"finish_time": 0.0,
			"place": 0,
			"in_pit": false,
			"pit_timer": 0.0,
			"estimated": false,
		}

# ── State machine ──
func _process(delta: float) -> void:
	match state:
		RaceState.COUNTDOWN:
			countdown_time -= delta
			if hud:
				hud.update_countdown(countdown_time)
			if countdown_time <= 0.0:
				_start_race()
		RaceState.RACING:
			race_time += delta
			if hud:
				hud.update_timer(race_time)
			_process_pit_stops(delta)

func _start_race() -> void:
	state = RaceState.RACING
	race_time = 0.0
	for racer in racer_data:
		racer_data[racer].lap_start = 0.0
	_lock_all_racers(false)
	if hud:
		hud.race_started()

func _lock_all_racers(locked: bool) -> void:
	for racer in get_tree().get_nodes_in_group("car") + get_tree().get_nodes_in_group("npc_car"):
		if "controls_locked" in racer:
			racer.controls_locked = locked

# ── Checkpoint / finish detection ──
func _on_checkpoint_entered(body: Node) -> void:
	if state != RaceState.RACING or not racer_data.has(body):
		return
	racer_data[body].checkpoint_passed = true
	if body.has_method("set_checkpoint_passed"):
		body.set_checkpoint_passed(true)

func _on_finish_entered(body: Node) -> void:
	if state != RaceState.RACING or not racer_data.has(body):
		return
	var data: Dictionary = racer_data[body]
	if data.finished or not data.checkpoint_passed:
		return

	data.checkpoint_passed = false
	if body.has_method("set_checkpoint_passed"):
		body.set_checkpoint_passed(false)
	data.lap += 1
	var lap_time: float = race_time - data.lap_start
	data.lap_start = race_time
	data.lap_times.append(lap_time)
	lap_completed.emit(body, data.lap, lap_time)

	if data.lap >= total_laps:
		data.finished = true
		data.finish_time = race_time
		finish_order.append(body)
		data.place = finish_order.size()
		race_finished.emit(body, data.place, race_time)

	if body.is_in_group("car") and hud:
		hud.update_lap(data.lap, total_laps, lap_time, _best_lap(data.lap_times))

	if data.finished and body.is_in_group("car"):
		_finalize_race()
	elif _all_finished():
		_finalize_race()

func _best_lap(times: Array) -> float:
	var best: float = times[0]
	for t in times:
		best = minf(best, t)
	return best

func _all_finished() -> bool:
	for racer in racer_data:
		if not racer_data[racer].finished:
			return false
	return true

# ── Race end / freeze ──
func _finalize_race() -> void:
	if state == RaceState.FINISHED:
		return
	state = RaceState.FINISHED
	_lock_all_racers(true)

	var still_racing: Array = []
	for racer in racer_data:
		if not racer_data[racer].finished:
			still_racing.append(racer)
	still_racing.sort_custom(func(a, b):
		return _estimate_finish_time(a, racer_data[a]) < _estimate_finish_time(b, racer_data[b])
	)
	for racer in still_racing:
		var data: Dictionary = racer_data[racer]
		data.finish_time = _estimate_finish_time(racer, data)
		data.estimated = true
		finish_order.append(racer)
		data.place = finish_order.size()

	var payout := 0
	var player_place := 0
	for racer in finish_order:
		if racer.is_in_group("car"):
			var data: Dictionary = racer_data[racer]
			payout = PlayerProgress.register_race_result(data.place)
			player_place = data.place
			if not data.get("estimated", false):
				PlayerProgress.record_best_time(data.finish_time)
			break

	if player_place == 1 and not win_dialogue.is_empty():
		Dialogue.play(win_dialogue, func(): _show_leaderboard(payout))
	else:
		_show_leaderboard(payout)

func _estimate_finish_time(racer: Node, data: Dictionary) -> float:
	var avg_lap := _average_lap_time(data.lap_times)
	var elapsed_in_lap: float = race_time - data.lap_start

	var progress := 0.0
	if racer.has_method("get_progress_fraction"):
		progress = clampf(racer.get_progress_fraction(), 0.01, 0.99)

	var remaining_current_lap: float
	if progress > 0.0:
		remaining_current_lap = elapsed_in_lap / progress * (1.0 - progress)
	else:
		remaining_current_lap = maxf(avg_lap - elapsed_in_lap, avg_lap * 0.25)

	var laps_after_this_one: int = total_laps - data.lap - 1
	return race_time + remaining_current_lap + avg_lap * maxf(laps_after_this_one, 0)

func _average_lap_time(times: Array) -> float:
	if times.is_empty():
		return maxf(race_time, 30.0)
	var total := 0.0
	for t in times:
		total += t
	return total / times.size()

# ── Crashes (hook for future crash detection) ──
## Call this once crash detection exists (e.g. from car.gd on a hard collision).
## Locks the crashing racer's controls, plays crash_dialogue if any, then unlocks them.
func trigger_crash(body: Node) -> void:
	if state != RaceState.RACING or crash_dialogue.is_empty():
		return
	if "controls_locked" in body:
		body.controls_locked = true
	Dialogue.play(crash_dialogue, func():
		if "controls_locked" in body:
			body.controls_locked = false
	)

# ── Pit stops ──
func _on_pit_entered(body: Node) -> void:
	if state != RaceState.RACING or not racer_data.has(body):
		return
	var data: Dictionary = racer_data[body]
	if data.in_pit:
		return
	data.in_pit = true
	data.pit_timer = 0.0
	if body.has_method("enter_pit_stop"):
		body.enter_pit_stop()
	elif "controls_locked" in body:
		body.controls_locked = true

func _process_pit_stops(delta: float) -> void:
	for racer in racer_data:
		var data: Dictionary = racer_data[racer]
		if not data.in_pit:
			continue
		data.pit_timer += delta
		if data.pit_timer >= pit_wait_time:
			data.in_pit = false
			if racer.has_method("exit_pit_stop"):
				racer.exit_pit_stop()
			elif "controls_locked" in racer:
				racer.controls_locked = false

func _results() -> Array:
	var out := []
	for racer in finish_order:
		out.append({
			"name": racer.racer_name if "racer_name" in racer else "Racer",
			"place": racer_data[racer].place,
			"time": racer_data[racer].finish_time,
			"is_player": racer.is_in_group("car"),
			"estimated": racer_data[racer].get("estimated", false),
		})
	return out

func _show_leaderboard(payout: int = 0) -> void:
	if leaderboard_scene == null:
		push_warning("RaceManager: leaderboard_scene is not assigned.")
		return
	var board := leaderboard_scene.instantiate()
	board.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(board)
	board.populate(_results(), payout)
	get_tree().paused = true
