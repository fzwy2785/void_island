extends Node
## 头less 逻辑自测：实例化主场景，程序化验证核心闭环断言

var main: Node
var lines: Array = []
var fails := 0

func _ready() -> void:
	_run()

func _log(s: String) -> void:
	lines.append(s)
	print(s)

func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		_log("PASS %s %s" % [name, detail])
	else:
		fails += 1
		_log("FAIL %s %s" % [name, detail])

func _wait_world(target: String, timeout: float = 5.0) -> bool:
	var t := 0.0
	while main.current_world != target and t < timeout:
		await get_tree().create_timer(0.15).timeout
		t += 0.15
	return main.current_world == target

func _wait_idle(timeout: float = 4.0) -> void:
	var t := 0.0
	while main.falling and t < timeout:
		await get_tree().create_timer(0.15).timeout
		t += 0.15

func _run() -> void:
	var packed: PackedScene = load("res://Main.tscn")
	main = packed.instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout

	# 1 玩家生成
	_check("player_spawned", main.player != null and main.current_world == "home" and main.home_cells.has(main.pos_to_cell(main.player.global_position)),
		"world=%s" % main.current_world)

	# 2 采集树木 -> 木材+2
	var tree_cell := Vector2i(-1, -1)
	for c in main.home_objects.keys():
		if main.home_objects[c]["type"] == "tree":
			tree_cell = c
			break
	var wood0: int = main.wood
	if tree_cell.x >= 0:
		main.player.global_position = main.cell_to_pos(tree_cell) + Vector2(54, 0)
		await get_tree().create_timer(0.2).timeout
		var ok_gather: bool = main.try_gather()
		_check("gather_tree", ok_gather and main.wood == wood0 + 2 and main.home_objects[tree_cell]["type"] == "stump",
			"wood %d->%d" % [wood0, main.wood])
	else:
		_check("gather_tree", false, "no tree found")

	# 3 跳虚空 -> 异世界
	main.player.global_position = Vector2(-30, main.home_spawn_cell.y * main.CELL + 24)
	var ok_fall := await _wait_world("other", 6.0)
	await _wait_idle()
	_check("fall_to_otherworld", ok_fall, "world=%s" % main.current_world)

	# 4 采集晶体 -> 能量+3
	var cry_cell := Vector2i(-1, -1)
	if not main.other_crystals.is_empty():
		cry_cell = main.other_crystals.keys()[0]
	var e0: int = main.energy
	if cry_cell.x >= 0:
		main.player.global_position = main.cell_to_pos(cry_cell) + Vector2(54, 0)
		await get_tree().create_timer(0.2).timeout
		var ok_c: bool = main.try_gather()
		_check("gather_crystal", ok_c and main.energy == e0 + 3 and not main.other_crystals.has(cry_cell),
			"energy %d->%d" % [e0, main.energy])
	else:
		_check("gather_crystal", false, "no crystal found")

	# 5 传送门回岛
	await _wait_idle()
	main.enter_portal()
	var ok_portal := await _wait_world("home", 6.0)
	await _wait_idle()
	_check("portal_return", ok_portal, "world=%s" % main.current_world)

	# 6 创造地块：耗5能量，地块+1
	main.energy = 12
	var land0: int = main.home_cells.size()
	main.set_create_mode(true)
	var cands: Array = main.compute_candidates()
	var ok_create := false
	var detail := "no candidate"
	if not cands.is_empty():
		ok_create = main.try_create_at(cands[0])
		detail = "cell=%s" % str(cands[0])
	main.set_create_mode(false)
	_check("create_tile", ok_create and main.energy == 7 and main.home_cells.size() == land0 + 1,
		"energy=12->%d land %d->%d %s" % [main.energy, land0, main.home_cells.size(), detail])

	# 7 存档往返
	main.energy = 33
	main.wood = 7
	main.save_game_to("user://test_save.json")
	main.energy = 0
	main.wood = 0
	main.load_game_from("user://test_save.json")
	_check("save_load_roundtrip", main.energy == 33 and main.wood == 7,
		"energy=%d wood=%d" % [main.energy, main.wood])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.json"))

	# 8 抬升：耗 8 能量/级，高度连升两级到 2
	main.set_create_mode(true)
	main.set_create_tab("raise")
	main.energy = 30
	main.cores = 0
	var rc: Vector2i = main.created_cells[0]
	var ok_r1: bool = main.try_raise_at(rc)
	var h1: int = main.get_height(rc)
	var ok_r2: bool = main.try_raise_at(rc)
	_check("raise_tile", ok_r1 and ok_r2 and h1 == 1 and main.get_height(rc) == 2 and main.energy == 14,
		"h=%d->%d energy=30->%d" % [h1, main.get_height(rc), main.energy])

	# 9 高度差 2 阻挡移动；差 1 可走
	var nb := Vector2i(-1, -1)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cc: Vector2i = rc + d
		if main.home_cells.get(cc, -1) == main.GRASS and not main.home_objects.has(cc) and not main.placed_objects.has(cc):
			nb = cc
			break
	var blocked2 := false
	var blocked1 := true
	if nb.x >= 0:
		main.player.global_position = main.cell_to_pos(nb)
		await get_tree().create_timer(0.2).timeout
		blocked2 = main._is_blocked(main.cell_to_pos(rc))
		main.home_heights[rc] = 1
		blocked1 = main._is_blocked(main.cell_to_pos(rc))
		main.home_heights[rc] = 2
	_check("height_block", nb.x >= 0 and blocked2 and not blocked1,
		"nb=%s blocked_h2=%s blocked_h1=%s" % [str(nb), str(blocked2), str(blocked1)])

	# 10 放置篝火：扣料（木-3 石-2）且发展度 +3
	main.set_create_tab("place")
	main.place_sel = "campfire"
	main.wood = 10
	main.stone = 10
	var dev0: int = main.development()
	var pc := Vector2i(-1, -1)
	for cc2 in main.compute_place_candidates():
		if main.get_height(cc2) == 0:
			pc = cc2
			break
	var ok_p: bool = main.try_place_at(pc) if pc.x >= 0 else false
	_check("place_item", ok_p and main.wood == 7 and main.stone == 8 and main.placed_objects.has(pc) and main.development() == dev0 + 3,
		"wood=10->%d stone=10->%d dev %d->%d" % [main.wood, main.stone, dev0, main.development()])
	main.set_create_mode(false)

	# 11 吸收晶核：体魄 +1 且双倍概率上升
	main.cores = 1
	var dc0: float = main.double_chance()
	var ok_a: bool = main.absorb("might")
	_check("absorb_stat", ok_a and main.stat_might == 1 and main.cores == 0 and main.absorbed_total == 1 and main.double_chance() > dc0,
		"might=%d cores=%d dc=%.2f->%.2f" % [main.stat_might, main.cores, dc0, main.double_chance()])

	# 12 晶核折抵创造：能量 0 + 晶核 2 枚（=6 能量）创造 1 格，余能 1
	main.energy = 0
	main.cores = 2
	main.set_create_mode(true)
	main.set_create_tab("land")
	var cands2: Array = main.compute_candidates()
	var ok_f := false
	if not cands2.is_empty():
		ok_f = main.try_create_at(cands2[0])
	main.set_create_mode(false)
	_check("core_fold_create", ok_f and main.cores == 0 and main.energy == 1,
		"cores=2->%d energy=0->%d" % [main.cores, main.energy])

	_log("SUMMARY fails=%d total=%d" % [fails, 12])
	var dir := ProjectSettings.globalize_path("res://test_evidence")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + "/logic_test_log.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines))
		f.close()
	get_tree().quit(1 if fails > 0 else 0)
