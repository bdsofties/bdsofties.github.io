extends Node
## Idle Kingdoms screenshots for the BDSofties website (portrait, render at 1080x1920).
## Run through tools/shots/make_shots.sh idle: it copies this file into a scratch copy of the
## game and registers it as the last autoload, so Game, Lang and the main scene already exist.
## Output dir comes from the user arg after "--" (default user://website).

var out_dir := "user://website"
var main: Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_go.call_deferred()


func _sec(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await _sec(0.6)
	main._toast.hide()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)


## A mid-game kingdom: a few Ascensions in, the event building up, a December event running.
func _setup(faction: String, night: bool) -> void:
	var g = Game
	g.gold = 4.83e9
	g.run_gold = 9.6e9
	g.stone = 3.1e7
	g.subjects = 48
	g.farmers = 20
	g.workers = 10
	g.builders = 12
	g.undead = 420 if faction == "graven" else 0
	g.levels = {"houses": 23, "farm": 12, "shrine": 14, "keep": 18, "pit": 14}
	g.faction = faction
	g.essence = 640
	g.essence_earned = 640
	g.prestiges = 24
	g.taps = 5000
	g.manual_taps = 5000
	g.event_level = 10
	g.eventers = 6
	g.event_target = 6
	g._check_event_month()
	g.event_points = 18400.0
	g.event_earned = 21500.0
	g.event_fuel = 9.0
	g.event_streak = 4
	g.event_last_cast = Time.get_unix_time_from_system() - 3600.0
	g.event_upgrades = {"squire": 3, "storehouse": 2, "headstart": 4}
	# Freeze the clock on a winter day (or night) so the sky and season stay the same.
	var t := _winter_time(night)
	g._at = t
	g._was_day = g.is_day()
	g._was_season = g.season_index()
	g.energy = 0.7 * g.energy_cap()
	g._recalc_mods()
	g.structure_changed.emit()
	g.changed.emit()
	_skip_unlock_popups()
	await _sec(2.0)  # changing the kingdom plays a 1.6 s light sweep over the scene


## Mark every "New: ..." unlock popup that this setup would trigger as already seen,
## and close one if it is open, so no popup covers the shot.
func _skip_unlock_popups() -> void:
	for u: Dictionary in Tutorial.UNLOCKS:
		var key: String = main._unlock_key(u)
		if key != "" and not Game.tips_seen.has(key):
			Game.tips_seen.append(key)
	if main._sheet.visible:
		main._close_sheet()


func _winter_time(night: bool) -> float:
	# Day length changes with the season, so find a whole winter day (or night) phase
	# and return a point 12 % into it: the sun or moon is up but not hidden behind the top bar.
	var base := Time.get_unix_time_from_system()
	var step := 30.0
	var start := -1.0
	var was_ok := true  # so a phase already running at base is skipped
	for i in 400000:
		var t := base + i * step
		var ok := Game.season_index_at(t) == _winter_index() and Game.is_day_at(t) != night
		if start < 0.0:
			if ok and not was_ok:
				start = t
		elif not ok:
			return start + (t - start) * 0.12
		was_ok = ok
	return base


func _winter_index() -> int:
	return 3


## Scroll the Spells tab so the event spell card sits at the top of the list.
func _scroll_to_event_spell() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var n: Node = main._content
	while n and not (n is ScrollContainer):
		n = n.get_parent()
	var label := _find_label(main._content, tr(String(Game.event_info().spell)))
	if n and label:
		var card: Control = label
		while card.get_parent() != main._content:
			card = card.get_parent()
		n.scroll_vertical = int(card.position.y - 60.0)


func _find_label(node: Node, text: String) -> Label:
	if node is Label and node.text == text:
		return node
	for c in node.get_children():
		var hit := _find_label(c, text)
		if hit:
			return hit
	return null


func _go() -> void:
	Lang._apply("en")
	await _sec(1.0)
	main = get_tree().current_scene
	await _setup("gold", false)
	main._show_tab("people")
	await _shot("home")
	await _setup("ashen", true)
	main._show_tab("spells")
	await _scroll_to_event_spell()
	await _shot("spells")
	main._open_event_shop()
	await _shot("event_shop")
	main._close_sheet()
	await _sec(0.5)
	await _setup("graven", true)
	main._show_tab("people")
	await _shot("night")
	get_tree().quit()
