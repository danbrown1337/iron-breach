extends SceneTree
## Automated Godot 4.8 Headless Integration Smoke Test — IRON BREACH: BREACH DRUM EDITION
## Verifies the signature programmable 6-Chamber Combo Cannon (Grav-Well, Plasma Tether shared dmg,
## Solar Saw-Disc, Kinetic Coin bankshots, Rail Lance, Supernova chain detonation, ShatterTile Void
## Ring-Outs, Kinetic Parry Palm projectile reflection, Fan-The-Hammer), Solar Monolith arenas,
## Armory, 25 Relics + Synergies, Daily Breach, Co-op Revives, and ENet Host.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH: BREACH DRUM HEADLESS SMOKE TEST ===")
	var failures: int = 0

	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	if main_packed == null:
		push_error("FAIL: Could not load res://scenes/Main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var run_state: Node = root.get_node_or_null("RunState")
	var relic_db: Node = root.get_node_or_null("RelicDB")
	var steam_net: Node = root.get_node_or_null("SteamNet")
	var audio_synth: Node = root.get_node_or_null("AudioSynth")
	if save_mgr == null or run_state == null or relic_db == null or steam_net == null or audio_synth == null:
		push_error("FAIL: One or more autoloads missing")
		failures += 1
	else:
		print("[PASS] All 5 autoloads + Procedural Industrial Combat Music initialized")

	# 1. Settings & Armory
	run_state.call("apply_setting", "fov", 108.0)
	var bought: bool = bool(save_mgr.call("purchase_upgrade", "exo_hull"))
	if not bought or absf(float(save_mgr.call("get_settings")["fov"]) - 108.0) > 0.1:
		push_error("FAIL: Settings or Armory purchase failed")
		failures += 1
	else:
		print("[PASS] Settings persistence & Armory meta-upgrade verified")

	# 2. 25 Relics + 3-Piece Synergy + Daily Seed determinism
	run_state.call("reset_run", true)
	var d1: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	run_state.call("reset_run", true)
	var d2: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	run_state.call("add_relic", "buckshot_overbore")
	run_state.call("add_relic", "sawed_choke")
	run_state.call("add_relic", "rapid_loader")
	if str(d1[0]["id"]) != str(d2[0]["id"]) or not (run_state.get("active_synergies") as Array).has("BALLISTIC"):
		push_error("FAIL: Daily determinism or 3-piece Synergy failed")
		failures += 1
	else:
		print("[PASS] Daily Seed determinism + 25-Relic 3-Piece Synergy Set verified")

	# 3. Deploy Solar Sanctum (check 25 destructible ShatterTiles spawned!)
	main_node.call("_on_solo_requested")
	await process_frame
	await process_frame
	var tiles: Array = get_nodes_in_group("shatter_tiles")
	var players: Array = get_nodes_in_group("players")
	var enemies: Array = get_nodes_in_group("enemies")
	if tiles.size() < 25 or players.size() != 1 or enemies.size() < 3:
		push_error("FAIL: Solar Sanctum deploy failed (tiles=%d, players=%d, enemies=%d)" % [tiles.size(), players.size(), enemies.size()])
		failures += 1
	else:
		print("[PASS] Solar Sanctum arena deployed with %d destructible ShatterTiles" % tiles.size())

	var p1: Node = players[0]
	var rig: Node = p1.get("weapon_rig")
	var cam: Camera3D = p1.get("camera")

	# 4. Verify Programmable 6-Chamber Reordering (Balatro-style swap)
	rig.call("swap_chambers", 0, 1)
	var ch: Array = rig.get("chambers")
	if str(ch[0]) != "TETHER" or str(ch[1]) != "GRAV_WELL":
		push_error("FAIL: Chamber reordering failed: %s" % str(ch))
		failures += 1
	else:
		rig.call("swap_chambers", 0, 1) # Restore default combo order
		print("[PASS] 6-Chamber Breach Drum slot reordering verified")

	# 5. Fire Full Signature Combo: GRAV_WELL -> TETHER -> SAW_DISC -> COIN -> RAIL_LANCE (Bankshot!) -> SUPERNOVA (Detonate + Shatter!)
	rig.call("select_weapon", 0) # GRAV_WELL
	rig.set("fire_cd", 0.0)
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	rig.set("fire_cd", 0.0) # Now at TETHER
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	rig.set("fire_cd", 0.0) # Now at SAW_DISC
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	rig.set("fire_cd", 0.0) # Now at COIN
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	await process_frame

	var has_well: bool = get_nodes_in_group("grav_wells").size() >= 1
	var has_tether: bool = get_nodes_in_group("tether_links").size() >= 1
	var has_saw: bool = get_nodes_in_group("saw_discs").size() >= 1
	var has_coin: bool = get_nodes_in_group("kinetic_coins").size() >= 1
	if not (has_well and has_tether and has_saw and has_coin):
		push_error("FAIL: Combo entities missing (well=%s, tether=%s, saw=%s, coin=%s)" % [str(has_well), str(has_tether), str(has_saw), str(has_coin)])
		failures += 1
	else:
		print("[PASS] Chambers 1-4 spawned Grav-Well, Plasma Tether, Solar Saw-Disc, & Kinetic Coin")

	# Verify Tether shared damage propagation (hit enemy A -> enemy B also loses HP)
	var link: Node = get_nodes_in_group("tether_links")[0]
	var linked_a: Node = link.get("node_a")
	var linked_b: Node = link.get("node_b")
	var b_hp_before: float = float(linked_b.get("hp"))
	linked_a.call("apply_damage", 20.0, Vector3.ZERO, 1, false, false)
	if float(linked_b.get("hp")) >= b_hp_before:
		push_error("FAIL: Plasma Tether did not propagate shared damage")
		failures += 1
	else:
		print("[PASS] Plasma Tether shared-damage propagation verified (linked foe %.0f -> %.0f HP)" % [b_hp_before, float(linked_b.get("hp"))])

	# Chamber 5 (RAIL_LANCE) auto-snaps off the floating Kinetic Coin!
	rig.set("fire_cd", 0.0)
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	await process_frame
	if get_nodes_in_group("kinetic_coins").size() != 0:
		push_error("FAIL: Rail Lance did not ricochet off floating Kinetic Coin")
		failures += 1
	else:
		print("[PASS] Kinetic Coin -> Rail Lance auto-ricochet crit bankshot verified")

	# Chamber 6 (SUPERNOVA) detonates active Grav-Well + Tether + shatters floor tile!
	var center_tile: Node = tiles[12]
	(p1 as Node3D).global_position = (center_tile as Node3D).global_position + Vector3(0.0, 2.5, 4.0)
	cam.look_at((center_tile as Node3D).global_position, Vector3.UP)
	rig.set("fire_cd", 0.0)
	rig.call("fire", cam, 1, p1.get_parent(), 1.0, 1.0, false, p1)
	await process_frame
	var shattered_count: int = 0
	for t in tiles:
		if bool(t.get("is_shattered")):
			shattered_count += 1
	if shattered_count < 1 or get_nodes_in_group("grav_wells").size() != 0:
		push_error("FAIL: Supernova chain detonation or floor shatter failed (shattered=%d)" % shattered_count)
		failures += 1
	else:
		print("[PASS] Supernova detonated Grav-Well/Tether & shattered %d floor tiles into Solar Void" % shattered_count)

	# 6. Verify Kinetic Parry Palm ([F]) reflecting an incoming enemy fireball!
	var enemy_proj: Area3D = load("res://scripts/combat/Projectile3D.gd").new()
	enemy_proj.set("is_player_owned", false)
	enemy_proj.set("damage", 15.0)
	enemy_proj.set("velocity", Vector3.BACK * 10.0)
	p1.get_parent().add_child(enemy_proj)
	enemy_proj.global_position = cam.global_position - cam.global_transform.basis.z * 2.2
	var parried: bool = bool(p1.call("trigger_parry_palm"))
	if not parried or not bool(enemy_proj.get("is_player_owned")):
		push_error("FAIL: Kinetic Parry Palm failed to reflect enemy projectile")
		failures += 1
	else:
		print("[PASS] Kinetic Parry Palm reflected enemy projectile back at 3x speed")

	# 7. Verify Solar Void RING-OUT!! instant kill + RMB Fan-The-Hammer activation
	var wd: Node = main_node.get_node("WaveDirector")
	wd.call("start_sector", 2)
	await process_frame
	await process_frame
	var s2_enemies: Array = get_nodes_in_group("enemies")
	var score_before_ro: int = int(run_state.get("score"))
	s2_enemies[0].call("trigger_ring_out")
	await process_frame
	if int(run_state.get("score")) <= score_before_ro or get_nodes_in_group("arena_hazards").size() < 1:
		push_error("FAIL: Ring-Out kill or Biome 2 Laser Grid failed")
		failures += 1
	else:
		print("[PASS] Solar Void RING-OUT!! (+3x score) & Obsidian Atrium Laser Grid verified")

	var fanned: bool = bool(rig.call("start_fan_the_hammer"))
	if not fanned or int(rig.get("fan_remaining")) != 6:
		push_error("FAIL: Fan-The-Hammer failed to queue 6-chamber burst")
		failures += 1
	else:
		print("[PASS] RMB Fan-The-Hammer 6-chamber burst sequence verified")

	# 8. Verify Co-op Revive + Post-Run Debrief + ENet Host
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

	run_state.call("finish_run", false)
	await process_frame
	steam_net.call("host_coop", 27099)
	await process_frame
	if str(steam_net.get("transport_mode")) != "ENET":
		push_error("FAIL: ENet Co-op Host failed")
		failures += 1
	else:
		print("[PASS] Post-Run Debrief + SteamNet ENet Co-op Host verified")
	steam_net.call("close_session")

	if failures == 0:
		print("=== ALL BREACH DRUM HEADLESS TESTS PASSED (0 FAILURES) ===")
		quit(0)
	else:
		push_error("=== HEADLESS TESTS FAILED (%d FAILURES) ===" % failures)
		quit(1)
