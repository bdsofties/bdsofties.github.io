extends SceneTree
## Screenshots of the RPG (repo ebon-threads-rpg) for the BDSofties website (landscape 1920x1080).
## Run through tools/shots/make_shots.sh rpg (it copies this file into the game checkout).
## Chapter 1 with a clean save: the map by day and night, the village and a duel.

const Main = preload("res://scenes/main.tscn")
const Kit = preload("res://scripts/art/ui_kit.gd")
const HOUR := 300.0  # seconds of play in one hour of the game (scripts/core/daytime.gd)

var out_dir := "user://website"
var m


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Kit._touch = 1  # as on a phone: no keyboard letters on the buttons
	m = Main.instantiate()
	m.state.path = "user://web_shots.json"
	m.state.view_mode = "phone"
	root.add_child(m)
	await _wait(10)
	_close()
	m.state.hero = "Runa"
	m.state.flags.intro = true
	m.chapter.steps = []  # no task text and no golden arrow: the shots tell nothing of the story
	# Over the border, late morning of the first day.
	m.state.flags.over_border = true
	m.state.flags.in_village = true
	m.town_view.chase = null
	m._town = null
	m.state.played = 2.5 * HOUR
	m.world_view.place(m.world.step_out(m.world.town("highmoor"), Vector2.LEFT))
	m._show_place()
	await _quiet(90)
	await _shot("map")
	m.state.played = 14.5 * HOUR
	m.world_view.place(m.world.kingdoms[0].people.filter(func(p): return p.id == "fisher")[0].cell + Vector2i(-1, 0))
	await _quiet(90)
	await _shot("night")
	m.state.played = 2.5 * HOUR
	m.enter_town(m.world.town("highmoor"), Vector2.UP)
	await _quiet(90)
	await _shot("village")
	m._town = null
	m._show_place()
	var wolf: Dictionary = m.world.kingdoms[0].people.filter(func(p): return p.id == "wolf_moor")[0]
	m.world_view.place(wolf.cell + Vector2i(-1, 0))
	await _quiet(60)
	m._duel(wolf.foe, wolf)
	m.window.duel.move = "bite"
	m.state.signs["wolf.bite"] = true
	m.window._next_sign()
	await _wait(40)
	await _shot("duel")
	quit()


func _close() -> void:
	if m.window != null:
		var w = m.window
		m.window = null
		w.queue_free()


## Waits, then takes away pop-ups and news lines that would cover the picture.
func _quiet(n: int) -> void:
	await _wait(n)
	_close()
	m.hud._news_left = 0.0
	await _wait(20)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
