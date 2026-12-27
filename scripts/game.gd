extends Node3D
## Composition root: builds the level, owns mission state, coordinates the GUI.

const PlayerScript := preload("res://scripts/player.gd")
const GuardScript := preload("res://scripts/guard.gd")
const WorldScript := preload("res://scripts/world.gd")
const HudScript := preload("res://scripts/hud.gd")
const Locale := preload("res://scripts/localization.gd")
const BackgroundMusic := preload("res://scripts/background_music.gd")
const Nowruz := preload("res://scripts/nowruz.gd")
const StoryText := preload("res://scripts/nowruz_text.gd")
const Profiles := preload("res://scripts/player_profiles.gd")
const RunState := preload("res://scripts/run_state.gd")
var guest_only: bool = ProjectSettings.get_setting("application/config/guest_only", false)
var profiles := Profiles.new()
var profile_id := ""
var profile_name := ""
var other_side: Dictionary = {}
var patrol_start := 0
var keepsakes: Array[int] = []
var save_left := 5.0
var save_failed := false
var story_mode := true
var late_night := false

var player: CharacterBody3D
var world: Node3D
var hud: CanvasLayer
var broadcast: Node3D
var broadcast_screen: MeshInstance3D
var relays: Array[Dictionary] = []
var relays_online := 0
var guards_defeated := 0
var run_time := 0.0
var active := false
var ended := false
var victory := false
var beat_left := 0.0
var beat := 0
var started := false
var blood_enabled := true
var sound_enabled := true:
	set(value):
		sound_enabled = value
		update_music_mix()
var music_volume := 0.55:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		update_music_mix()
var music: AudioStreamPlayer
var sensitivity := 0.002
var hit_marker := 0.0
var hurt_flash := 0.0
var message_text := ""
var message_key := ""
var notification_left := 0.0
var language := "en"
var effects: Node3D
var sound_cache: Dictionary = {}
var navigation := AStarGrid2D.new()

func _ready() -> void:
	if OS.has_feature("web"):
		get_viewport().size_changed.connect(fit_web_view)
		fit_web_view()
	get_tree().auto_accept_quit = false
	load_settings()
	if not guest_only:
		profiles.refresh()
	configure_input()
	music = BackgroundMusic.new()
	add_child(music)
	update_music_mix()
	build_run()
	hud = HudScript.new()
	hud.game = self
	add_child(hud)
	if DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		var touch := preload("res://scripts/touch_controls.gd").new()
		touch.name = "Touch"
		touch.game = self
		hud.add_child(touch)

var web_quality := 1.0
var sample_time := 0.0
var sample_frames := 0

func adjust_web_resolution(delta: float) -> void:
	# Hysteresis avoids oscillating when the frame rate is near the target.
	sample_time += delta
	sample_frames += 1
	if sample_time < 2:
		return
	var fps := sample_frames / sample_time
	sample_frames = 0
	sample_time = 0
	var old := web_quality
	if fps < 32:
		web_quality = maxf(.68,web_quality-.12)
	elif fps > 53:
		web_quality = minf(1,web_quality+.06)
	if old != web_quality:
		fit_web_view()

func fit_web_view() -> void:
	var viewport := get_window()
	viewport.scaling_3d_scale = clampf(web_quality * 1280.0 / maxf(1280,viewport.size.x),.25,1.0)

func configure_input() -> void:
	var keys := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "reload": KEY_R, "interact": KEY_E, "holster": KEY_H,
		"pause": KEY_ESCAPE, "crouch": KEY_CTRL, "language": KEY_F2, "drink": KEY_F,
		"album": KEY_J, "photograph": KEY_C}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action, event)
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", click)

func build_run() -> void:
	active = false
	if is_instance_valid(hud):
		hud.print_index = -1
	if is_instance_valid(music):
		music.stop()
	if is_instance_valid(world):
		if is_instance_valid(world.get("cards")):
			world.cards.free()
		world.free()
	if is_instance_valid(player):
		player.free()
	if is_instance_valid(effects):
		effects.free()
	relays.clear()
	relays_online = 0
	guards_defeated = 0
	run_time = 0.0
	hit_marker = 0.0
	hurt_flash = 0.0
	notification_left = 0.0
	message_key = ""
	message_text = ""
	ended = false
	victory = false
	beat_left = 0.0
	beat = 0
	world = Nowruz.new() if story_mode else WorldScript.new()
	world.game = self
	if not story_mode:
		world.late_night = late_night
	add_child(world)
	if OS.has_feature("web"):
		# Skip distant tabletop objects and trim. Keep walls and landmarks.
		for part: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
			var parent := part.get_parent()
			if parent is Skeleton3D or parent.has_meta("standing_pose") or parent.name == "Gaze":
				continue
			var size := (part.global_transform * part.get_aabb()).size.length()
			if size < 1.5:
				part.visibility_range_end = clampf(size * 48.0, 14.0, 48.0)
	if not story_mode:
		build_navigation()
	effects = Node3D.new()
	add_child(effects)
	player = PlayerScript.new()
	player.game = self
	player.position = Vector3(0, 0.05, 18)
	add_child(player)
	if story_mode:
		world.spawn_player()
		return
	var spawns := [Vector3(-10, 0.05, 0), Vector3(9, 0.05, -10), Vector3(-4, 0.05, -19)]
	for i in range(spawns.size()):
		var guard := GuardScript.new()
		guard.game = self
		guard.position = spawns[i]
		guard.guard_index = i
		world.add_child(guard)

func build_navigation() -> void:
	# The neighborhood is flat; use the actual static geometry as blocked cells.
	navigation.region = world.navigation_bounds()
	navigation.cell_size = Vector2.ONE
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for geometry in get_tree().get_nodes_in_group("level_geometry"):
		var size: Vector3 = geometry.mesh.size
		var at: Vector3 = geometry.global_position
		if at.y + size.y / 2.0 < 0.4 or at.y - size.y / 2.0 > 2.0:
			continue
		for x in range(navigation.region.position.x, navigation.region.end.x):
			for z in range(navigation.region.position.y, navigation.region.end.y):
				if absf(x - at.x) <= size.x / 2.0 + 0.38 and absf(z - at.z) <= size.z / 2.0 + 0.38:
					navigation.set_point_solid(Vector2i(x, z))

func chase_path(from: Vector3, to: Vector3) -> PackedVector2Array:
	var bounds := navigation.region
	var start := Vector2i(clampi(roundi(from.x), bounds.position.x, bounds.end.x - 1), clampi(roundi(from.z), bounds.position.y, bounds.end.y - 1))
	var goal := Vector2i(clampi(roundi(to.x), bounds.position.x, bounds.end.x - 1), clampi(roundi(to.z), bounds.position.y, bounds.end.y - 1))
	if navigation.is_point_solid(start) or navigation.is_point_solid(goal):
		return PackedVector2Array()
	return navigation.get_point_path(start, goal)

func start_or_resume() -> void:
	# Button signals run outside the physics step, so rebuilding here is safe.
	if ended and not victory:
		if profiles.entries.has(profile_id):
			load_profile(profile_id)
			return
		build_run()
	started = true
	active = true
	music.start_or_resume()
	hud.hide_menu()
	player.update_viewmodel()
	if story_mode and world.life.trip_phase == "driving":
		player.empty_hands.hide()

func begin_profile(display_name: String, night: bool, unsaved := false) -> void:
	patrol_start = 0
	var reuse := not started and story_mode == (not night) and not late_night
	if guest_only or unsaved:
		story_mode = not night
		late_night = false
		keepsakes.clear()
		other_side = {}
		if not reuse:
			build_run()
		hud.apply_language()
		start_or_resume()
		return
	var problem := profiles.create_name_error(display_name)
	if problem != "":
		hud.show_profile_error(problem)
		return
	var original_story := story_mode
	story_mode = not night
	late_night = false
	keepsakes.clear()
	other_side = {}
	if not reuse:
		build_run()
	profile_id = profiles.new_id()
	profile_name = display_name.strip_edges()
	started = true
	if not save_progress():
		profile_id = ""
		profile_name = ""
		started = false
		story_mode = original_story
		build_run()
		hud.show_profile_error("save_failed")
		return
	hud.apply_language()
	start_or_resume()

func start_square() -> void:
	begin_profile("", false, true)
	world.enter_square()

func start_partners() -> void:
	begin_profile("", false, true)
	world.open_cards(true)

func load_profile(id: String) -> void:
	var entry: Dictionary = profiles.entries[id]
	var data: Dictionary = entry.run
	profile_id = id
	profile_name = entry.name
	other_side = data.get("other_side", {})
	patrol_start = data.get("patrol_start",0)
	story_mode = data.story
	late_night = data.late
	build_run()
	RunState.restore(self, data)
	save_left = 5.0
	save_failed = false
	start_or_resume()

func save_progress() -> bool:
	if profile_id == "" or not started or (ended and not victory):
		return true
	save_left = 5.0
	save_failed = not profiles.write(profile_id, profile_name, RunState.capture(self))
	return not save_failed

func return_to_title() -> void:
	if not save_progress():
		hud.show_profile_error("save_failed")
		return
	profile_id = ""
	profile_name = ""
	started = false
	active = false
	story_mode = true
	late_night = false
	keepsakes.clear()
	other_side = {}
	build_run()
	if not guest_only:
		profiles.refresh()
	hud.populate_profiles()
	hud.show_menu("title")

func quit_game() -> void:
	if active:
		pause_run()
	elif started:
		save_progress()
	if not started or not save_failed:
		get_tree().quit()
	else:
		hud.show_profile_error("save_failed")
		hud.confirm_quit.popup_centered()

func restart_mission() -> void:
	if story_mode:
		other_side = {}
	else:
		patrol_start = (patrol_start+3)%GuardScript.Portraits.FITS.size()
	build_run()
	start_or_resume()
	save_progress()

func start_night(after_visit: bool = false) -> void:
	if not after_visit:
		other_side = {}
	if story_mode and is_instance_valid(world.cards):
		world.cards.free()
	story_mode = false
	late_night = after_visit
	build_run()
	hud.apply_language()
	start_or_resume()
	save_progress()

func finish_visit(chapter_id: int) -> void:
	# A restart or title-screen launch may have replaced the requesting chapter.
	if not story_mode or world.get_instance_id() != chapter_id:
		return
	if not active:
		world.leaving = false
		return
	if world.stage != world.STEPS.size() - 1:
		return
	if other_side.is_empty():
		other_side = RunState.capture_current(self)
		start_night(true)
		notify("lane_arrival", 14)
	else:
		cross_gate(chapter_id)

func cross_gate(origin_id: int) -> void:
	if not active or world.get_instance_id() != origin_id or (ended and not victory):
		return
	var destination := other_side
	other_side = RunState.capture_current(self)
	story_mode = not story_mode
	late_night = destination.get("late", false)
	build_run()
	if not destination.is_empty():
		RunState.restore(self, destination)
		keepsakes.assign(other_side.album)
	if story_mode:
		world.return_from_lane(destination.is_empty())
	else:
		player.position = Vector3(0,.05,21.8)
		player.rotation.y = 0
		player.camera.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	notification_left = 0
	hud.apply_language()
	start_or_resume()
	save_progress()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("album") and not event.is_echo() and started and (not ended or victory):
		if active:
			pause_run()
			hud.open_album()
		elif hud.album.visible:
			start_or_resume()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("photograph") and not event.is_echo() and active and story_mode:
		world.take_photo()
		get_viewport().set_input_as_handled()
		return
	if story_mode and active and event.is_action_pressed("drink") and not event.is_echo():
		world.drink()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("language") and not event.is_echo():
		set_language("fa" if language == "en" else "en")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and not event.is_echo() and started and (not ended or victory):
		if active:
			pause_run()
		else:
			start_or_resume()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and is_instance_valid(hud):
		pause_run()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(hud):
		quit_game()

func pause_run() -> void:
	active = false
	music.stream_paused = true
	save_progress()
	hud.show_menu("pause")

func update_music_mix() -> void:
	if is_instance_valid(music):
		music.set_mix(sound_enabled, music_volume)

func localize(key: String) -> String:
	if StoryText.STRINGS.has(key) or key in ["book_0", "book_1", "book_2", "book_3"]:
		return StoryText.text(language, key)
	return Locale.text(language, key)

func set_language(value: String, persist: bool = true) -> void:
	if value != "en" and value != "fa":
		return
	language = value
	refresh_message()
	if is_instance_valid(world):
		world.apply_language()
		for child in world.get_children():
			if child.has_method("refresh_language"):
				child.refresh_language()
	if is_instance_valid(hud):
		hud.apply_language()
	if persist:
		save_settings()

func notify(key: String, duration: float) -> void:
	message_key = key
	notification_left = duration
	refresh_message()

func refresh_message() -> void:
	if message_key.begins_with("friend_line_"):
		var suffix := message_key.trim_prefix("friend_line_")
		message_text = "%s: %s" % [localize("friend_name_" + suffix), localize(message_key)]
	elif message_key != "":
		message_text = localize(message_key)

func _process(delta: float) -> void:
	if active:
		if OS.has_feature("web"):
			adjust_web_resolution(delta)
		run_time += delta
		if profile_id != "":
			save_left -= delta
			if save_left <= 0:
				save_progress()
		hit_marker = maxf(0.0, hit_marker - delta)
		hurt_flash = maxf(0.0, hurt_flash - delta)
		notification_left = maxf(0.0, notification_left - delta)
		if victory:
			beat_left -= delta
			if beat_left <= 0.0:
				beat_left = 0.32
				# An original placeholder melody for the gathering.
				var notes := [293.66, 349.23, 392.0, 440.0, 392.0, 349.23, 293.66, 261.63]
				play_tone(notes[beat % notes.size()], 0.24, 0.10)
				if beat % 2 == 0:
					play_tone(73.42, 0.09, 0.12)
				beat += 1
	# HUD queries are performed in the physics tick, where raycasts are safe.

func _physics_process(_delta: float) -> void:
	if is_instance_valid(hud):
		hud.update()

func near_and_visible(target: Node3D) -> bool:
	var point := target.global_position + Vector3(0, 1.1, 0)
	var direction: Vector3 = point - player.camera.global_position
	if direction.length() > 3.0:
		return false
	if direction.normalized().dot(-player.camera.global_basis.z) < 0.55:
		return false
	var query := PhysicsRayQueryParameters3D.create(player.camera.global_position, point, 1, [player.get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return result.is_empty() or target.is_ancestor_of(result.collider)

func interaction_prompt() -> String:
	if not story_mode and near_and_visible(world.family_gate):
		return localize("leave_lane")
	if notification_left > 0.0:
		return message_text
	if story_mode:
		return world.prompt()
	var cafe_prompt: String = world.cafe.prompt()
	if cafe_prompt != "":
		return cafe_prompt
	for friend in world.neighbors:
		if near_and_visible(friend):
			return localize("prompt_friend")
	for guest in world.party_house.guests:
		if near_and_visible(guest):
			return localize("party_prompt")
	if victory:
		return localize("prompt_victory")
	for relay in relays:
		if not relay.online and near_and_visible(relay.node):
			return localize("prompt_relay")
	if near_and_visible(broadcast):
		return localize("prompt_gather") if relays_online == 3 else localize("prompt_need_power")
	return message_text if notification_left > 0.0 else ""

func interact() -> void:
	if not active or (ended and not victory):
		return
	if story_mode:
		world.interact()
		return
	if near_and_visible(world.family_gate):
		call_deferred("cross_gate",world.get_instance_id())
		return
	if world.cafe.interact():
		return
	for friend in world.neighbors:
		if near_and_visible(friend):
			notify(str(friend.get_meta("line_key")), 5.0)
			return
	for guest in world.party_house.guests:
		if near_and_visible(guest):
			notify(str(guest.get_meta("line_key")), 6.0)
			return
	if victory:
		return
	for relay in relays:
		if not relay.online and near_and_visible(relay.node):
			light_relay(relays.find(relay))
			player.health = mini(100, player.health + 25)
			notify("relay_message_%d" % (relays_online - 1), 4.0)
			play_tone(640.0, 0.2, 0.18)
			save_progress()
			return
	if relays_online == 3 and near_and_visible(broadcast):
		finish(true)

func light_relay(index: int) -> void:
	var relay := relays[index]
	relay.online = true
	relays_online += 1
	relay.screen.material_override = PoofShapes.material(Color("81dbc8"), 1.0)
	relay.label.text = localize("power_restored")
	relay.label.modulate = Color("81dbc8")
	world.restore_district(index)
	if relays_online == 3:
		broadcast_screen.material_override = PoofShapes.material(Color("81dbc8"), 1.0)

func finish(won: bool) -> void:
	if ended:
		return
	active = false
	ended = true
	music.stream_paused = true
	victory = won
	if won:
		world.celebrate()
		player.set_gun_drawn(false)
		save_progress()
	hud.show_menu("won" if won else "lost")

func tracer(from: Vector3, to: Vector3, color: Color) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var streak := PoofShapes.box(effects, (from + to) / 2.0, Vector3(0.018, 0.018, length), color, false, 1.0)
	streak.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var tween := streak.create_tween()
	tween.tween_interval(0.045)
	tween.tween_callback(streak.queue_free)

func impact(point: Vector3, organic: bool) -> void:
	var blood := organic and blood_enabled
	var color := Color("983d48") if blood else Color("efce91")
	for i in range(5 if blood else 3):
		var particle := PoofShapes.box(effects, point, Vector3.ONE * (0.045 if blood else 0.025), color)
		var target := point + Vector3(randf_range(-0.32, 0.32), randf_range(-0.25, 0.3), randf_range(-0.32, 0.32))
		var tween := particle.create_tween()
		tween.tween_property(particle, "position", target, 0.18)
		tween.parallel().tween_property(particle, "scale", Vector3.ONE * 0.1, 0.22)
		tween.tween_callback(particle.queue_free)

func play_tone(frequency: float, duration: float, volume: float) -> void:
	if not sound_enabled:
		return
	var key := "%s:%s" % [frequency, duration]
	if not sound_cache.has(key):
		var sample := AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = 22050
		var count := int(duration * sample.mix_rate)
		var data := PackedByteArray()
		data.resize(count * 2)
		for i in range(count):
			var t := float(i) / sample.mix_rate
			var envelope := pow(1.0 - float(i) / count, 2.0)
			var wave := sin(t * TAU * frequency) * envelope
			data.encode_s16(i * 2, int(wave * 16000.0))
		sample.data = data
		sound_cache[key] = sample
	var audio_player := AudioStreamPlayer.new()
	audio_player.stream = sound_cache[key]
	audio_player.volume_db = linear_to_db(volume)
	effects.add_child(audio_player)
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()

func load_settings() -> void:
	if guest_only:
		return
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		var saved_language := str(config.get_value("preferences", "language", "en"))
		language = saved_language if saved_language == "en" or saved_language == "fa" else "en"
		blood_enabled = bool(config.get_value("preferences", "blood", true))
		sound_enabled = bool(config.get_value("preferences", "sound", true))
		music_volume = float(config.get_value("preferences", "music_volume", 0.55))
		sensitivity = clampf(float(config.get_value("preferences", "sensitivity", 0.002)), 0.0005, 0.006)

func save_settings() -> void:
	if guest_only:
		return
	var config := ConfigFile.new()
	config.set_value("preferences", "blood", blood_enabled)
	config.set_value("preferences", "sound", sound_enabled)
	config.set_value("preferences", "music_volume", music_volume)
	config.set_value("preferences", "sensitivity", sensitivity)
	config.set_value("preferences", "language", language)
	var result := config.save("user://settings.cfg")
	if result != OK:
		push_warning("Could not save preferences: %s" % error_string(result))
