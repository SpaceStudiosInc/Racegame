extends Node2D

# ── Strip Config ──
# Not a race — a solo top-speed run over several timed rounds.
@export var total_rounds := 3
@export var countdown_seconds := 3.0
@export var hud: Control
@export var finish_line: Area2D
@export var startpoints: Node2D
@export var leaderboard_scene: PackedScene

const MPH_CONVERSION := 0.4  # matches hud.gd's mph_conversion_factor

enum State { COUNTDOWN, RUNNING, ROUND_END, FINISHED }

var state: State = State.COUNTDOWN
var countdown_time := 0.0
var round_time := 0.0
var round_number := 0
var top_speed := 0.0
var best_time := 0.0  # 0 = no time set yet; the time to beat once a round has finished
var round_results: Array = []  # [{round, mph, time}]
var car: CharacterBody2D

func _ready() -> void:
	await get_tree().process_frame
	car = get_tree().get_first_node_in_group("car")
	finish_line.body_entered.connect(_on_finish_entered)
	_start_round()

# ── Round flow ──
func _start_round() -> void:
	round_number += 1
	top_speed = 0.0
	round_time = 0.0
	countdown_time = countdown_seconds
	state = State.COUNTDOWN
	_place_car_on_grid()
	_lock_car(true)
	if hud:
		hud.update_round(round_number, total_rounds)
		hud.update_speed_result(best_time, _best_round_speed())

func _begin_run() -> void:
	state = State.RUNNING
	_lock_car(false)
	if hud:
		hud.race_started()

func _end_round() -> void:
	state = State.ROUND_END
	_lock_car(true)
	round_results.append({"round": round_number, "mph": top_speed, "time": round_time})
	if best_time <= 0.0 or round_time < best_time:
		best_time = round_time
	if round_number >= total_rounds:
		state = State.FINISHED
		_show_results()
	else:
		var t := get_tree().create_timer(1.5)
		t.timeout.connect(_start_round)

func _process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			countdown_time -= delta
			if hud:
				hud.update_countdown(countdown_time)
			if countdown_time <= 0.0:
				_begin_run()
		State.RUNNING:
			round_time += delta
			if car:
				top_speed = maxf(top_speed, car.velocity.length() * MPH_CONVERSION)
			if hud:
				hud.update_timer(round_time)

func _on_finish_entered(body: Node) -> void:
	if state != State.RUNNING or body != car:
		return
	_end_round()

# ── Car placement between rounds (car is placed manually in the scene) ──
func _place_car_on_grid() -> void:
	if car == null or startpoints == null or startpoints.get_child_count() == 0:
		return
	var marker: Marker2D = startpoints.get_child(0)
	car.global_position = marker.global_position
	car.rotation = marker.rotation
	car.velocity = Vector2.ZERO
	if car.has_method("reset_drivetrain"):
		car.reset_drivetrain()

func _lock_car(locked: bool) -> void:
	if car and "controls_locked" in car:
		car.controls_locked = locked

func _last_round_speed() -> float:
	return round_results.back().mph if not round_results.is_empty() else 0.0

func _best_round_speed() -> float:
	var best := 0.0
	for r in round_results:
		best = maxf(best, r.mph)
	return best

# ── Results ──
func _show_results() -> void:
	if leaderboard_scene == null:
		push_warning("StripManager: leaderboard_scene is not assigned.")
		return

	var sorted: Array = round_results.duplicate()
	sorted.sort_custom(func(a, b): return a.mph > b.mph)

	var results: Array = []
	for i in sorted.size():
		results.append({
			"name": "Round %d" % sorted[i].round,
			"place": i + 1,
			"time": 0.0,
			"display_time": "%d mph — %.2fs" % [round(sorted[i].mph), sorted[i].time],
			"is_player": i == 0,  # highlight the fastest round
		})

	var board := leaderboard_scene.instantiate()
	board.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(board)
	board.populate(results)
	get_tree().paused = true
