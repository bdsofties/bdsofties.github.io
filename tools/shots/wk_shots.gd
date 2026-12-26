extends SceneTree
## Warring Kingdoms screenshots for the BDSofties website (landscape 1920x1080).
## Run through tools/shots/make_shots.sh wk (it copies this file into the game checkout).
## Based on the game's tests/website_shots.gd. Saves menu, map, town, event_map and a series of
## battle frames (battle_NN_kind.png); finish.py picks one.

const Battle = preload("res://scripts/battle/battle.gd")
const Hex = preload("res://scripts/battle/hex.gd")
const Settings = preload("res://scripts/data/settings.gd")
const Events = preload("res://scripts/event/events.gd")
const NetClock = preload("res://scripts/event/net_clock.gd")
## The monthly event shown on the map shot.
const EVENT_MONTH := 6  # Silvermere

var out_dir := "user://website"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_go()


func _sec(s: float) -> void:
	await create_timer(s).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)


func _go() -> void:
	Settings.reset_memory()
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _sec(1.5)
	await _shot("menu")
	var adv = load("res://scripts/map/adventure.gd").new()
	adv.new_game("teal", 4242, "ai", "small")
	app.adv = adv
	app._continue()
	var ms = app.map_screen
	ms.start(adv)
	ms._set_zoom(ms.max_zoom(), ms.VIEW_RECT.size / 2.0)
	ms.center_on(adv.hero_cell, false)
	await _sec(0.5)
	# Walk the hero around to lift the fog, then zoom out a little.
	for i in 4:
		adv.moves = 99
		var t := _pick(adv, adv.map.pickups.keys(), 3 + i, 9)
		if t == Vector2i(-99, -99):
			t = _pick(adv, adv.map.sites.keys(), 3, 10)
		if t == Vector2i(-99, -99):
			break
		await _walk(ms, t)
	adv.moves = 6
	ms._set_zoom(ms.default_zoom() * 1.15, ms.VIEW_RECT.size / 2.0)
	ms.center_on(adv.hero_cell, false)
	ms.hover_cell = ms.NO_CELL
	ms.planned = []
	ms.planned_target = ms.NO_CELL
	ms._refresh()
	await _sec(1.0)
	await _shot("map")
	app._on_town_requested(adv.capital_cell())
	await _sec(1.2)
	await _shot("town")
	app.town_screen.closed.emit()
	await _sec(0.3)
	await _event_map(app)
	var bs = app.battle_screen
	ms.visible = false
	bs.visible = true
	var b = Battle.new()
	b.setup("teal", "ember", "mixed", "mixed", 7)
	bs.start_external(b, ["ai", "ai"], func(_x): pass)
	var n := 0
	var last := -10.0
	var t0 := Time.get_ticks_msec()
	while bs.battle != null and bs.battle.winner < 0 and n < 16 and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		var now := (Time.get_ticks_msec() - t0) / 1000.0
		for e in bs.effects:
			if e.kind in ["flames", "bolt", "projectile", "ring"] and e.t > e.dur * 0.35 and now - last > 0.8:
				last = now
				root.get_texture().get_image().save_png("%s/battle_%02d_%s.png" % [out_dir, n, e.kind])
				print("saved battle ", n, " ", e.kind)
				n += 1
				break
	quit()


## A monthly event under way: the first two sections explored, the hero at the start.
func _event_map(app) -> void:
	var now := int(Time.get_unix_time_from_datetime_dict({"year": 2027, "month": EVENT_MONTH, "day": 9, "hour": 17, "minute": 40, "second": 0}))
	NetClock.set_time(now)
	var ev = Events.new_adventure(Events.def_for(now), now)
	app.adv = ev
	var ms = app.map_screen
	for c in ev.map.sections:
		if ev.map.sections[c] <= 2:
			ev.reveal_for(ev.cur, c, 1)
	ms.visible = true
	ms.start(ev, true)
	ms.hover_cell = ms.NO_CELL
	ms._set_zoom(ms.default_zoom(), ms.VIEW_RECT.size / 2.0)
	await _sec(3.0)  # the map tiles are redrawn over several frames
	ms.center_on(ev.map.start + Vector2i(4, 5), false)  # after the wait: opening the map centers on the hero
	await _sec(2.0)
	await _shot("event_map")


func _walk(ms, target: Vector2i) -> void:
	ms.hover_cell = target
	ms._on_click(target)
	ms._refresh()
	await _sec(0.3)
	ms._walk()
	await _sec(0.2)
	while ms.busy:
		await process_frame
	await _sec(0.3)
	if ms.chest_layer.visible:
		ms._take_chest("gold")
		await _sec(0.3)
	# Battle dialog (Fight / Auto-resolve / Leave): leave, so it does not cover the map.
	if ms.guard_layer.visible:
		ms._on_leave_battle()
		await _sec(0.3)


func _pick(adv, pool: Array, lo: int, hi: int) -> Vector2i:
	for c in pool:
		var d := Hex.distance(c, adv.hero_cell)
		if d >= lo and d <= hi and not adv.plan_path(c).is_empty():
			return c
	return Vector2i(-99, -99)
