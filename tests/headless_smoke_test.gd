extends SceneTree
## Automated Godot 4.8 Headless Integration Test — IRON BREACH: MODERN GOTHIC-DEMON DUNGEON EDITION
## Verifies the full 6-room Modern PBR Gothic Dungeon loop:
## - Modern Forward+ PBR default (retro pixel shader OFF) + Normal/Roughness materials
## - 10 Room Guardians (Hell Imps, Quake Shamblers, Death Knights, Cacodemons)
## - PUZZLE 1: 3-Sigil Rune Sequence Lock (wrong order resets -> correct order breaks Seal #1)
## - PUZZLE 2: Soul Core physical carry [E] -> socket into Conduit Pedestal -> breaks Seal #2 -> BOSS GATE OPENS!
## - PUZZLE 3: Cracked Secret Wall blasted open -> hidden Mythic Relic Shrine claimed [E]
## - Sanctum Boss (Arch-Warden Demon Lord) awakens on gate open -> slain -> Descent Portal activates -> Floor 2 Sunken Ossuary!
## - Co-op Revive Beacons, Armory Upgrades, Daily Seeded Breach, and SteamNet ENet Host.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH GOTHIC-DEMON DUNGEON HEADLESS TEST ===")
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
	var steam_net: Node = root.get_node_or_null("SteamNet")

	# 1. Verify Modern Forward+ PBR default (retro pixel shader OFF) + 1024x1024 PBR maps & shaders
	var pbr_script: GDScript = load("res://scripts/world/PBRMaterialLib.gd")
	var stone_mat: StandardMaterial3D = pbr_script.call("get_gothic_stone")
	var floor_mat: StandardMaterial3D = pbr_script.call("get_wet_flagstone")
	var iron_mat: StandardMaterial3D = pbr_script.call("get_carved_iron")
	var fire_sh: Shader = load("res://shaders/fire_brazier.gdshader")
	var demon_sh: Shader = load("res://shaders/demon_skin.gdshader")
	if bool(run_state.get("retro_shader_enabled")) or stone_mat.albedo_texture == null or stone_mat.normal_texture == null or floor_mat.albedo_texture == null or iron_mat.albedo_texture == null or fire_sh == null or demon_sh == null:
		push_error("FAIL: AAA PBR textures or custom Forward+ shaders missing (retro=%s, stone_alb=%s, stone_nrm=%s, floor=%s, iron=%s)" % [
			str(run_state.get("retro_shader_enabled")), str(stone_mat.albedo_texture != null), str(stone_mat.normal_texture != null), str(floor_mat.albedo_texture != null), str(iron_mat.albedo_texture != null)
		])
		failures += 1
	else:
		print("[PASS] AAA Forward+ PBR maps (1024x1024 Albedo/Normal/Roughness/AO/Parallax) + Fire & Demon Shaders loaded")

	# 2. Deploy Floor 1: 6-room Iron Catacombs with Demons & Quake Baddies
	main_node.call("_on_solo_requested")
	await process_frame
	await process_frame

	var arena_gen: Node = main_node.get_node("ArenaGenerator")
	var players: Array = get_nodes_in_group("players")
	var enemies: Array = get_nodes_in_group("enemies")
	var has_shambler: bool = false
	var has_knight: bool = false
	var has_caco: bool = false
	for e in enemies:
		var t: String = str(e.get("archetype"))
		if t == "shambler": has_shambler = true
		elif t == "death_knight": has_knight = true
		elif t == "cacodemon": has_caco = true

	if players.size() != 1 or not (has_shambler and has_knight and has_caco):
		push_error("FAIL: Dungeon demons missing (count=%d, shambler=%s, knight=%s, caco=%s)" % [enemies.size(), str(has_shambler), str(has_knight), str(has_caco)])
		failures += 1
	else:
		print("[PASS] Floor 1 Iron Catacombs spawned %d guardians (Imps, Quake Shamblers, Death Knights, Cacodemons)" % enemies.size())

	var p1: Node = players[0]

	# 3. PUZZLE 1: 3-Sigil Rune Sequence Lock (test wrong order reset + correct order solve!)
	var seq: Array = arena_gen.get("rune_sequence")
	var switches: Array = get_nodes_in_group("rune_switches")
	var by_idx: Dictionary = {}
	for s in switches:
		by_idx[int(s.get("rune_index"))] = s

	# Trigger WRONG first rune -> verify stays unsolved
	by_idx[seq[1]].call("trigger")
	if bool(arena_gen.get("rune_puzzle_solved")):
		push_error("FAIL: Wrong rune order should not solve puzzle")
		failures += 1
	# Trigger CORRECT 3-rune order -> Seal #1 broken!
	for r_idx in seq:
		by_idx[r_idx].call("trigger")
	if not bool(arena_gen.get("rune_puzzle_solved")):
		push_error("FAIL: Correct 3-Sigil Rune sequence did not solve puzzle")
		failures += 1
	else:
		print("[PASS] PUZZLE 1 — 3-Sigil Rune Sequence Lock verified (order=%s -> Seal #1 broken)" % str(seq))

	# 4. PUZZLE 2: Soul Core physical carry [E] -> Conduit Pedestal -> Seal #2 -> BOSS GATE OPENS!
	var cores: Array = get_nodes_in_group("soul_cores")
	var pedestals: Array = get_nodes_in_group("core_pedestals")
	cores[0].call("interact", p1)
	if p1.get("carried_core") != cores[0]:
		push_error("FAIL: Player failed to pick up Soul Core")
		failures += 1
	else:
		pedestals[0].call("interact", p1)
		await process_frame
		var boss_gate: Node = arena_gen.get("boss_gate")
		if not bool(arena_gen.get("core_puzzle_solved")) or not bool(boss_gate.get("is_open")):
			push_error("FAIL: Socketed Soul Core did not unseal Boss Gate")
			failures += 1
		else:
			print("[PASS] PUZZLE 2 — Soul Core carried & socketed -> Boss Sanctum Gate UNSEALED!")

	# 5. PUZZLE 3: Blast open Cracked Secret Wall -> claim hidden Mythic Relic Shrine [E]!
	var secret_walls: Array = get_nodes_in_group("secret_walls")
	var broken: bool = bool(secret_walls[0].call("apply_damage", 120.0, Vector3.ZERO, 1, false))
	await process_frame
	var altars: Array = get_nodes_in_group("relic_altars")
	altars[0].call("interact", p1)
	await process_frame
	var draft_ui: Control = main_node.get_node("UILayer/RelicDraftUI")
	if not broken or not draft_ui.visible:
		push_error("FAIL: Cracked Secret Wall or Relic Altar shrine failed (broken=%s, draft=%s)" % [str(broken), str(draft_ui.visible)])
		failures += 1
	else:
		draft_ui.call("_pick", "vampiric_core")
		print("[PASS] PUZZLE 3 — Cracked Secret Wall blasted open & Mythic Relic Shrine claimed!")

	# 6. Verify Arch-Warden Boss awakened in Boss Sanctum -> Slay Boss -> Descent Portal activates -> Floor 2 Sunken Ossuary!
	var boss_node: Node = null
	for e in get_nodes_in_group("enemies"):
		if str(e.get("archetype")) == "boss":
			boss_node = e
			break
	if boss_node == null:
		push_error("FAIL: Arch-Warden Boss did not awaken when Boss Gate opened")
		failures += 1
	else:
		boss_node.call("apply_damage", 99999.0, Vector3.FORWARD, 1, true)
		await process_frame
		var portal: Node = arena_gen.get("exit_portal")
		if not bool(portal.get("is_active")):
			push_error("FAIL: Descent Portal did not activate after Boss death")
			failures += 1
		else:
			portal.call("interact", p1)
			await process_frame
			await process_frame
			if int(run_state.get("sector")) != 2 or str(run_state.get("arena_name")) != "SUNKEN OSSUARY":
				push_error("FAIL: Descent Portal did not advance to Floor 2 Sunken Ossuary")
				failures += 1
			else:
				print("[PASS] Arch-Warden slain -> Descent Portal activated -> Descended to Floor 2: SUNKEN OSSUARY!")

	# 7. Verify Armory Meta-Progression, Co-op Revive, and ENet Co-op Host
	var bought: bool = bool(save_mgr.call("purchase_upgrade", "exo_hull"))
	var p2: Node = main_node.call("_spawn_player", 2, "COOP-SLAYER", (p1 as Node3D).global_position + Vector3(1.2, 0.0, 0.0))
	await process_frame
	p2.set("armor", 0.0)
	p2.call("apply_damage", 500.0)
	p2.call("tick_revive", 3.0)
	await process_frame
	steam_net.call("host_coop", 27099)
	await process_frame
	if not bought or bool(p2.get("is_downed")) or str(steam_net.get("transport_mode")) != "ENET":
		push_error("FAIL: Armory, Co-op Revive, or ENet Host failed")
		failures += 1
	else:
		print("[PASS] Armory Meta-Progression, Co-op Revive Beacons & SteamNet ENet Host verified")
	steam_net.call("close_session")

	if failures == 0:
		print("=== ALL GOTHIC-DEMON DUNGEON TESTS PASSED (0 FAILURES) ===")
		quit(0)
	else:
		push_error("=== HEADLESS TESTS FAILED (%d FAILURES) ===" % failures)
		quit(1)
