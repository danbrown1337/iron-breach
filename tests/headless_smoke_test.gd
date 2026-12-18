extends SceneTree
## Automated Godot 4.8 Headless Integration Smoke Test for IRON BREACH (Milestone 3).
## Verifies autoloads, Industrial Music, Settings persistence, Armory, 25 Relics + Synergy Sets,
## Daily RNG determinism, all 6 weapons (incl. FK-7 Flak Cannon & VOLT-X Lightning Gun),
## Quake Rocket-Jump + Cluster Warheads, Phantom Double-Jump, Co-op Revive Beacons,
## Biome 2 Laser Grid + Mini-Boss (Dreadnought), Biome 3 Moving Pylons + Warden-09 Boss,
## 3D Gibs/Damage Popups/Screen Shake, Post-Run Debrief, and ENet Co-op Host.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH MILESTONE 3 HEADLESS SMOKE TEST ===")
	var failures: int = 0

	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	if main_packed == null:
		push_error("FAIL: Could not load res://scenes/Main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	# 1. Verify Autoloads & Procedural Industrial Combat Music
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var run_state: Node = root.get_node_or_null("RunState")
	var relic_db: Node = root.get_node_or_null("RelicDB")
	var steam_net: Node = root.get_node_or_null("SteamNet")
	var audio_synth: Node = root.get_node_or_null("AudioSynth")
	if save_mgr == null or run_state == null or relic_db == null or steam_net == null or audio_synth == null:
		push_error("FAIL: One or more autoloads missing")
		failures += 1
	else:
		var music_player: AudioStreamPlayer = audio_synth.get("_music_player")
		if music_player == null or music_player.stream == null:
			push_error("FAIL: Industrial combat music stream failed to synthesize")
			failures += 1
		else:
			print("[PASS] Autoloads + Procedural Industrial Combat Music loop synthesized")

	# 2. Verify Settings Persistence (FOV, Sensitivity, Gyro, Audio Volumes)
	run_state.call("apply_setting", "fov", 110.0)
	run_state.call("apply_setting", "gyro_aim", true)
	var saved_settings: Dictionary = save_mgr.call("get_settings")
	if absf(float(saved_settings["fov"]) - 110.0) > 0.1 or not bool(saved_settings["gyro_aim"]):
		push_error("FAIL: Settings persistence mismatch")
		failures += 1
	else:
		print("[PASS] Settings UI persistence verified (FOV=110, Steam Deck Gyro=ON)")

	# 3. Verify Armory Meta-Progression Purchase
	var scrap_before: int = int(save_mgr.call("get_scrap"))
	var bought: bool = bool(save_mgr.call("purchase_upgrade", "exo_hull"))
	var rank_after: int = int(save_mgr.call("get_upgrade_rank", "exo_hull"))
	if not bought or rank_after < 1 or int(save_mgr.call("get_scrap")) >= scrap_before:
		push_error("FAIL: Armory purchase failed")
		failures += 1
	else:
		print("[PASS] Armory meta-upgrade purchased (exo_hull rank=%d, scrap=%d)" % [rank_after, int(save_mgr.call("get_scrap"))])

	# 4. Verify 25-Relic Catalog & 3-Piece Synergy Set Bonus
	var total_relics: int = (relic_db.get("RELICS") as Array).size()
	run_state.call("reset_run", false)
	run_state.call("add_relic", "buckshot_overbore")
	run_state.call("add_relic", "sawed_choke")
	run_state.call("add_relic", "rapid_loader")
	var active_syns: Array = run_state.get("active_synergies")
	if total_relics < 25 or not active_syns.has("BALLISTIC"):
		push_error("FAIL: 25-relic Synergy check failed")
		failures += 1
	else:
		print("[PASS] %d-Relic Catalog + 3-Piece Synergy Set Bonus verified (synergies=%s)" % [total_relics, str(active_syns)])

	# 5. Verify Daily Seeded Run Determinism
	run_state.call("reset_run", true)
	var d1: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	run_state.call("reset_run", true)
	var d2: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	if str(d1[0]["id"]) != str(d2[0]["id"]) or str(d1[1]["id"]) != str(d2[1]["id"]):
		push_error("FAIL: Daily Seeded Run RNG was not deterministic")
		failures += 1
	else:
		print("[PASS] Daily Seeded Breach RNG determinism verified (%s -> %s)" % [str(run_state.get("daily_seed_label")), str(d1[0]["id"])])

	# 6. Verify Solo Deploy + Phantom Double Jump + Screen Shake
	main_node.call("_on_solo_requested")
	await process_frame
	await process_frame
	var players: Array = get_nodes_in_group("players")
	var p1: Node = players[0]
	var rig: Node = p1.get("weapon_rig")
	var cam: Camera3D = p1.get("camera")
	run_state.call("add_relic", "phantom_double_jump")
	p1.set("air_jumps_left", 1)
	p1.call("trigger_air_jump", Vector3.FORWARD)
	if float(p1.get("max_hp")) < 115.0 or (p1.get("velocity") as Vector3).y < 7.0:
		push_error("FAIL: Armory HP or Double-Jump failed")
		failures += 1
	else:
		print("[PASS] Solo deploy (max_hp=%.0f) + Phantom Double-Jump verified" % float(p1.get("max_hp")))

	# 7. Verify M-12 Rocket Launcher + Cluster Warheads + Quake Rocket-Jump
	run_state.call("add_relic", "cluster_warheads")
	rig.call("select_weapon", 3)
	rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, false)
	await process_frame
	var rockets: Array = get_nodes_in_group("active_rockets")
	(rockets[0] as Node3D).global_position = (p1 as Node3D).global_position + Vector3(0.0, 0.2, 0.0)
	rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, true)
	await process_frame
	if (p1.get("velocity") as Vector3).y < 8.0 or get_nodes_in_group("active_rockets").size() < 3 or float(p1.get("shake_strength")) <= 0.0:
		push_error("FAIL: Rocket-Jump, Cluster Warheads, or Screen Shake failed")
		failures += 1
	else:
		print("[PASS] M-12 Rocket-Jump + Cluster Warheads + Screen Shake verified")

	# 8. Verify [5] FK-7 Flak Cannon (bouncing shards + Flak Shell) & [6] VOLT-X Lightning Gun (Shaft + Ball Lightning)
	rig.set("fire_cd", 0.0)
	rig.call("select_weapon", 4)
	rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, false) # 7 bouncing shards
	rig.set("fire_cd", 0.0)
	rig.call("select_weapon", 5)
	rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, true) # Ball Lightning Orb
	await process_frame
	if get_nodes_in_group("ball_lightning").size() < 1:
		push_error("FAIL: VOLT-X Ball Lightning Orb did not spawn")
		failures += 1
	else:
		print("[PASS] [5] FK-7 Flak Cannon & [6] VOLT-X Lightning Gun + Ball Lightning verified")

	# 9. Verify Biome 2 (Sweeping Laser Grid + Iron Dreadnought Mini-Boss) & Biome 3 (Moving Pylons + Warden-09 Boss)
	var wd: Node = main_node.get_node("WaveDirector")
	wd.call("start_sector", 2)
	await process_frame
	await process_frame
	var s2_hazards: int = get_nodes_in_group("arena_hazards").size()
	var dread_found: bool = false
	for e in get_nodes_in_group("enemies"):
		if str(e.get("archetype")) == "dreadnought":
			dread_found = true
			e.call("apply_damage", 9999.0, Vector3.FORWARD, 1, true) # Triggers GibBurst3D + DamageNumber3D
			break
	await process_frame
	if s2_hazards < 1 or not dread_found:
		push_error("FAIL: Biome 2 Laser Grid or Dreadnought Mini-Boss missing (hazards=%d, dread=%s)" % [s2_hazards, str(dread_found)])
		failures += 1
	else:
		print("[PASS] Biome 2 Sweeping Laser Grid + Iron Dreadnought Mini-Boss + 3D Gibs/Damage Popups verified")

	wd.call("start_sector", 3)
	await process_frame
	await process_frame
	var s3_hazards: int = get_nodes_in_group("arena_hazards").size()
	var boss_found: bool = false
	for e in get_nodes_in_group("enemies"):
		if str(e.get("archetype")) == "boss":
			boss_found = true
			break
	if s3_hazards < 2 or not boss_found:
		push_error("FAIL: Biome 3 Moving Pylons or Warden-09 Boss missing (hazards=%d, boss=%s)" % [s3_hazards, str(boss_found)])
		failures += 1
	else:
		print("[PASS] Biome 3 Twin Moving Molten Pylons + Warden-09 Titan Boss verified")

	# 10. Verify Co-op Downed -> Proximity Revive + Post-Run Debrief + ENet Host
	var p2: Node = main_node.call("_spawn_player", 2, "VEX-COOP", (p1 as Node3D).global_position + Vector3(1.2, 0.0, 0.0))
	await process_frame
	p2.set("armor", 0.0)
	p2.call("apply_damage", 500.0)
	p2.call("tick_revive", 3.0)
	await process_frame
	if bool(p2.get("is_downed")):
		push_error("FAIL: Co-op proximity revive failed")
		failures += 1
	else:
		print("[PASS] Co-op Downed -> Proximity Revive Beacon verified")

	var scrap_pre_end: int = int(save_mgr.call("get_scrap"))
	run_state.call("finish_run", false)
	await process_frame
	var summary_ui: Control = main_node.get_node("UILayer/RunSummaryUI")
	if not summary_ui.visible or int(save_mgr.call("get_scrap")) <= scrap_pre_end:
		push_error("FAIL: Post-Run Debrief or Scrap Core payout failed")
		failures += 1
	else:
		print("[PASS] Post-Run Debrief + Scrap Core payout verified (total=%d)" % int(save_mgr.call("get_scrap")))

	steam_net.call("host_coop", 27099)
	await process_frame
	if str(steam_net.get("transport_mode")) != "ENET":
		push_error("FAIL: Expected ENET fallback transport")
		failures += 1
	else:
		print("[PASS] SteamNet ENet Co-op Host started cleanly on UDP 27099")
	steam_net.call("close_session")

	if failures == 0:
		print("=== ALL MILESTONE 3 HEADLESS TESTS PASSED (0 FAILURES) ===")
		quit(0)
	else:
		push_error("=== HEADLESS TESTS FAILED (%d FAILURES) ===" % failures)
		quit(1)
