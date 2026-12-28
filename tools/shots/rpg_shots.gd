extends SceneTree
## Screenshots of the RPG (repo ebon-threads-rpg) for the BDSofties website (landscape 1920x1080).
## Run through tools/shots/make_shots.sh rpg (it copies this file into the game checkout).
## Chapter 1 with a clean save: the map by day, by night and in winter, the village and a fight.

const Main = preload("res://scenes/main.tscn")
const Kit = preload("res://scripts/art/ui_kit.gd")
const Weather = preload("res://scripts/core/weather.gd")
const Stick = preload("res://scripts/ui/stick.gd")
const HOUR := 300.0  # seconds of play in one hour of the game (scripts/core/daytime.gd)

var out_dir := "user://website"
var m


func _init() -> void:
	seed(7)
	# When the game's code has changed, a script error stops _run() for good: end instead of hanging.
	create_timer(240.0).timeout.connect(func():
		printerr("SCRIPT ERROR: rpg_shots.gd did not finish")
		quit(1))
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
	m.state.played = _snowy_morning()
	m.state.woods_hour = int(m.state.played / HOUR + 8.0)  # the forests need not catch up on three seasons
	m.world_view.place(m.world.step_out(m.world.town("highmoor"), Vector2.LEFT))
	await _quiet(120)
	await _shot("winter")
	m.state.played = 2.5 * HOUR
	await _quiet(60)
	await _fight()
	quit()


## Two wolves: one is about to bite (red ground), the hero strikes at it.
func _fight() -> void:
	for id in ["sword", "shield", "boots", "leather_gloves", "cloak"]:
		m.state.add_item(id)
	m.state.signs["red_ground"] = true  # no tutorial line
	m._duel("wolf", {"with": ["wolf"]})
	var w = m.window
	var b = w.battle
	await _wait(5)
	w._start = 0.0
	b.at = Vector2(318, 222)
	w._cam = b.at
	var near = b.foes[0]
	var far = b.foes[1]
	near.at = b.at + Vector2(66, -5)
	far.at = b.at + Vector2(120, -62)
	for f in [[near, "bite"], [far, "leap"]]:
		var foe = f[0]
		foe.move = foe.data.moves.filter(func(x): return x.pose == f[1])[0]
		foe.angle = (b.at - foe.at).angle()
		foe.face = -1.0
		foe.hexes = b.area(foe.at, foe.r, foe.move, foe.angle)
		foe.does = "wind"
		foe.t = 0.0
	while near.t < 0.3:
		await process_frame
	_hide_hint()
	b.strike()
	await _wait(2)
	await _shot("fight")


## The first winter morning on which it snows.
func _snowy_morning() -> float:
	for day in range(22, 28):
		var t := (day * 24.0 + 2.6) * HOUR
		if Weather.at(t) == "snow":
			return t
	return (22 * 24.0 + 2.0) * HOUR


## The joystick's "Push to walk" goes away once it has been used for a while.
func _hide_hint() -> void:
	for c in m.find_children("*", "Control", true, false):
		if c.get_script() == Stick:
			c._used = 10.0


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
	_hide_hint()
	await _wait(20)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
