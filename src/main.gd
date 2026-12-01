extends Node2D
## 虚空浮岛 - 第一期核心闭环
## 家园浮岛(32x32) -> 跳虚空 -> 异世界晶能荒原 -> 采能量 -> 传送门回岛 -> 消耗能量创造地块
## P1.5 表现层：Elin 式等距投影（64x48 菱格 + 直立精灵 Y 排序 + 岛缘崖壁 + 近景跟随镜头）
## 逻辑层仍是方形格子坐标，仅 cell_to_pos / pos_to_cell 的映射数学换成等距变换。

signal world_switched(world_name)

const CELL := 48
const HOME_W := 32
const HOME_H := 32
const OTHER_W := 24
const OTHER_H := 18
const CREATE_COST := 5
const RAISE_COST := 8
const LIFT := 40.0
const CORE_CELL := Vector2i(15, 15)
const PLACE_ITEMS := {
	"fence": {"name": "木栅栏", "wood": 2, "stone": 0},
	"campfire": {"name": "篝火", "wood": 3, "stone": 2},
	"chest": {"name": "木箱", "wood": 4, "stone": 0},
	"workbench": {"name": "工作台", "wood": 6, "stone": 4},
}
const GRASS := 0
const WATER := 1
# P1.6 散布（asset_pack_p16 scatter/）：manifest 建议密度（每100格）×4，合计 25 件/100 格，类别比例照 manifest
const SCATTER_FILES := {
	"grass": ["grass_01.png", "grass_02.png", "grass_03.png", "grass_04.png", "grass_05.png"],
	"flower": ["flower_01.png", "flower_02.png", "flower_03.png", "flower_04.png", "flower_05.png", "flower_06.png"],
	"rubble": ["rubble_01.png", "rubble_02.png", "rubble_03.png", "rubble_04.png"],
	"berry": ["berry_01.png", "berry_02.png", "berry_03.png"],
	"mushroom": ["mushroom_01.png", "mushroom_02.png", "mushroom_03.png", "mushroom_04.png"],
	"twig": ["twig_01.png", "twig_02.png"],
	"stump": ["stump_01.png", "stump_02.png", "stump_03.png"],
	"bones": ["bones_01.png", "bones_02.png", "bones_03.png"],
}
const SCATTER_DENSITY := {"grass": 8.0, "flower": 4.8, "rubble": 4.0, "berry": 2.4, "mushroom": 2.0, "twig": 1.6, "stump": 1.2, "bones": 1.0}
const PLAYER_SPEED := 190.0
const SAVE_PATH := "user://save.json"
# 等距表现层常量：菱格 64x48，脚点在格中心下方 10px
const TILE_W := 64
const TILE_H := 48
const CLIFF_H := 84
const FACE_H := 132
const ISO_OX := 1024.0
const ISO_OY := 80.0
const CAM_ZOOM := 1.5
const P_SCALE := 1.5

var energy := 0
var wood := 0
var stone := 0
var cores := 0
var stat_might := 0
var stat_dex := 0
var stat_per := 0
var absorbed_total := 0
var home_heights: Dictionary = {}
var height_nodes: Dictionary = {}
var tile_nodes: Dictionary = {}
var decor_nodes: Dictionary = {}
var placed_objects: Dictionary = {}
var island_level := 1
var home_decor_count := 0
var core_node: Node2D
var core_sprite: Sprite2D
var create_tab := "land"
var place_sel := "fence"
var campfire_fx: Array = []
var player_lift := 0.0
var current_world := "home"
var test_mode := false
var ui_test := false
var evidence_dir := ""

var home_cells: Dictionary = {}      # Vector2i -> GRASS/WATER
var home_objects: Dictionary = {}    # Vector2i -> {type, node}
var created_cells: Array = []        # Array[Vector2i]
var other_cells: Dictionary = {}     # Vector2i -> GRASS
var other_crystals: Dictionary = {}  # Vector2i -> node
var portal_cell := Vector2i(12, 3)
var home_spawn_cell := Vector2i(16, 16)
var other_spawn_cell := Vector2i(12, 14)

var rng := RandomNumberGenerator.new()
var rng2 := RandomNumberGenerator.new()
var player: Node2D
var player_sprite: Sprite2D
var player_row := 0
var player_frame := 0
var player_row_shown := -1
var camera: Camera2D
var home_root: Node2D
var other_root: Node2D
var home_actors: Node2D
var other_actors: Node2D
var created_root: Node2D
var overlay: CreateOverlay
var portal_node: Node2D
var fog_nodes: Array = []

var tex_grass: Texture2D
var tex_water: Texture2D
var tex_snow: Texture2D
var tex_player: Texture2D
var tex_tree: Texture2D
var tex_rock: Texture2D
var tex_stump: Texture2D
var tex_crystal: Texture2D
var tex_portal: Texture2D
var tex_fog: Texture2D
var tex_star: Texture2D
var img_grass: Image
var img_water: Image
var img_snow: Image
var tex_shadow: Texture2D
var tex_grass_tiles: Array = []
var tex_snow_tiles: Array = []
var tex_tree_list: Array = []
var tex_rock_list: Array = []
var tex_bush_list: Array = []
var tex_decor: Dictionary = {}
var tex_face_se: Texture2D
var tex_face_sw: Texture2D
var tex_face_se_snow: Texture2D
var tex_face_sw_snow: Texture2D
var tex_core: Texture2D
var tex_chest: Texture2D
var tex_fence: Texture2D
var tex_workbench: Texture2D
var tex_logs: Texture2D
var tex_cobble_tiles: Array = []
var tex_cliff_list: Array = []
var img_trans: Dictionary = {}
var tex_scatter: Dictionary = {}
var tex_treeL2: Texture2D
var tex_treeL5: Texture2D
var home_panel: PanelContainer
var panel_overview: VBoxContainer
var panel_char: VBoxContainer
var panel_labels: Dictionary = {}
var absorb_panel: PanelContainer
var create_ui: VBoxContainer
var palette_ui: VBoxContainer
var palette_btns: Dictionary = {}
var tab_btns: Dictionary = {}
var img_grass_tiles: Array = []
var img_snow_tiles: Array = []
var img_water_tile: Image
var img_face_se: Image
var img_face_sw: Image
var img_face_se_snow: Image
var img_face_sw_snow: Image
var used_rects: Dictionary = {}

var move_target: Vector2 = Vector2.ZERO
var has_move_target := false
var falling := false
var create_mode := false
var bob_time := 0.0
var hud_world: Label
var hud_res: Label
var hud_hint: Label
var hud_toast: Label
var btn_create: Button
var toast_tween: Tween
var bgm_home: AudioStreamPlayer
var bgm_other: AudioStreamPlayer
var sfx: Dictionary = {}
var cam_override := false
var hint_timer := 0.0

class CreateOverlay extends Node2D:
	var cells: Array = []
	var tint := Color(0.45, 0.95, 0.55, 0.30)
	var tint_line := Color(0.65, 1.0, 0.75, 0.95)
	const OX := 1024.0
	const OY := 80.0
	func _draw() -> void:
		for c in cells:
			var ctr := Vector2(OX + float(c.x - c.y) * 32.0, OY + float(c.x + c.y) * 24.0)
			var pts := PackedVector2Array([
				ctr + Vector2(0, -24), ctr + Vector2(32, 0),
				ctr + Vector2(0, 24), ctr + Vector2(-32, 0)])
			draw_polygon(pts, PackedColorArray([tint]))
			var loop := PackedVector2Array(pts)
			loop.append(pts[0])
			draw_polyline(loop, tint_line, 2.0)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--logic-test" or a == "--ui-test":
			test_mode = true
		if a == "--ui-test":
			ui_test = true
		if a.begins_with("--evidence="):
			evidence_dir = a.trim_prefix("--evidence=")
	if evidence_dir == "":
		evidence_dir = ProjectSettings.globalize_path("res://test_evidence")
	_load_assets()
	_build_background()
	_build_home()
	_build_other()
	_build_player()
	_build_hud()
	_build_audio()
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	add_child(camera)
	camera.make_current()
	_set_world_active()
	if not test_mode:
		load_game()
	_update_hud()
	_play_bgm()
	if ui_test:
		_run_ui_test()

func _load_assets() -> void:
	tex_grass = load("res://assets/grass.png")
	tex_water = load("res://assets/water.png")
	tex_snow = load("res://assets/snow.png")
	tex_player = load("res://assets/player_sheet.png")
	tex_tree = load("res://assets/tree.png")
	tex_rock = load("res://assets/rock.png")
	tex_stump = load("res://assets/stump.png")
	tex_crystal = load("res://assets/crystal.png")
	tex_portal = load("res://assets/portal.png")
	tex_fog = load("res://assets/fog.png")
	tex_star = load("res://assets/star.png")
	img_grass = tex_grass.get_image()
	img_grass.convert(Image.FORMAT_RGBA8)
	img_water = tex_water.get_image()
	img_water.convert(Image.FORMAT_RGBA8)
	img_snow = tex_snow.get_image()
	img_snow.convert(Image.FORMAT_RGBA8)
	# ---- P1.5 正规素材 ----
	tex_shadow = load("res://assets/shadow.png")
	# 草地基底（P1.6 素材包：8 噪点变体已染色+噪点+明暗档，另 2 高草簇砖低频混入）
	var grass_bases: Array = []
	for i in range(1, 9):
		var gt: Texture2D = load("res://assets/p16_grass_%02d.png" % i)
		tex_grass_tiles.append(gt)
		var gi := gt.get_image()
		gi.convert(Image.FORMAT_RGBA8)
		grass_bases.append(gi)
	for gb in grass_bases:
		img_grass_tiles.append(gb)
		img_grass_tiles.append(_shade_image(gb, 0.94))
	for i in range(1, 3):
		var ti := (load("res://assets/p16_tuft_%02d.png" % i) as Texture2D).get_image()
		ti.convert(Image.FORMAT_RGBA8)
		img_grass_tiles.append(ti)
	for i in range(4):
		var st: Texture2D = load("res://assets/snow%d.png" % i)
		tex_snow_tiles.append(st)
		var si := st.get_image()
		si.convert(Image.FORMAT_RGBA8)
		img_snow_tiles.append(_shade_image(si, 0.95))
		img_snow_tiles.append(si)
		img_snow_tiles.append(_shade_image(si, 1.05))
	img_water_tile = (load("res://assets/water0.png") as Texture2D).get_image()
	img_water_tile.convert(Image.FORMAT_RGBA8)
	for i in range(5):
		tex_tree_list.append(load("res://assets/tree%d.png" % i))
	for i in range(2):
		tex_rock_list.append(load("res://assets/rock%d.png" % i))
		tex_bush_list.append(load("res://assets/bush%d.png" % i))
	tex_decor["tuft0"] = load("res://assets/tuft0.png")
	tex_decor["tuft1"] = load("res://assets/tuft1.png")
	tex_decor["tuft2"] = load("res://assets/tuft2.png")
	tex_decor["shoot0"] = load("res://assets/shoot0.png")
	tex_decor["flower0"] = load("res://assets/flower0.png")
	tex_decor["igloo"] = load("res://assets/igloo.png")
	tex_decor["cryblock"] = load("res://assets/cryblock.png")
	tex_decor["icecube"] = load("res://assets/icecube.png")
	tex_face_se = load("res://assets/cliff_se.png")
	tex_face_sw = load("res://assets/cliff_sw.png")
	tex_face_se_snow = load("res://assets/cliff_se_snow.png")
	tex_face_sw_snow = load("res://assets/cliff_sw_snow.png")
	img_face_se = tex_face_se.get_image()
	img_face_se.convert(Image.FORMAT_RGBA8)
	img_face_sw = tex_face_sw.get_image()
	img_face_sw.convert(Image.FORMAT_RGBA8)
	img_face_se_snow = tex_face_se_snow.get_image()
	img_face_se_snow.convert(Image.FORMAT_RGBA8)
	img_face_sw_snow = tex_face_sw_snow.get_image()
	img_face_sw_snow.convert(Image.FORMAT_RGBA8)
	# ---- P1.6 包内其余素材 ----
	for i in range(1, 4):
		tex_cobble_tiles.append(load("res://assets/p16_cobble_%02d.png" % i))
		tex_cliff_list.append(load("res://assets/p16_cliff_%02d.png" % i))
	for role in ["edge_NE", "edge_SE", "edge_SW", "edge_NW", "corner_N", "corner_E", "corner_S", "corner_W", "inner_NE", "inner_SE", "inner_SW", "inner_NW", "ring_full"]:
		var timg := (load("res://assets/trans/sand_%s.png" % role) as Texture2D).get_image()
		timg.convert(Image.FORMAT_RGBA8)
		timg.resize(68, 52, Image.INTERPOLATE_NEAREST)
		img_trans[role] = timg
	for cat in SCATTER_FILES:
		var arr: Array = []
		for f in SCATTER_FILES[cat]:
			arr.append(load("res://assets/scatter/" + f))
		tex_scatter[cat] = arr
	tex_core = load("res://assets/core.png")
	tex_chest = load("res://assets/chest.png")
	tex_fence = load("res://assets/fence.png")
	tex_workbench = load("res://assets/workbench.png")
	tex_logs = load("res://assets/logs.png")
	tex_treeL2 = load("res://assets/treeL2.png")
	var l5 := (load("res://assets/treeL5.png") as Texture2D).get_image()
	l5.convert(Image.FORMAT_RGBA8)
	tex_treeL5 = ImageTexture.create_from_image(_dye_gray(l5, Vector3(0.72, 1.0, 0.66)))
	# 地砖放大到 68x52，烘焙时重叠 2px 压住菱形砖的深色描边接缝
	for arr in [img_grass_tiles, img_snow_tiles]:
		for im in arr:
			(im as Image).resize(68, 52, Image.INTERPOLATE_NEAREST)
	img_water_tile.resize(68, 52, Image.INTERPOLATE_NEAREST)
	var all_tex: Array = []
	all_tex.append_array(tex_tree_list)
	all_tex.append_array(tex_rock_list)
	all_tex.append_array(tex_bush_list)
	all_tex.append_array(tex_decor.values())
	all_tex.append(tex_portal)
	all_tex.append(tex_crystal)
	all_tex.append(tex_core)
	all_tex.append(tex_chest)
	all_tex.append(tex_fence)
	all_tex.append(tex_workbench)
	all_tex.append(tex_logs)
	all_tex.append(tex_treeL2)
	all_tex.append(tex_treeL5)
	for cat in tex_scatter:
		all_tex.append_array(tex_scatter[cat])
	for t in all_tex:
		used_rects[t] = t.get_image().get_used_rect()

func _shade_image(src: Image, f: float) -> Image:
	var img := src.duplicate() as Image
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var px := img.get_pixel(x, y)
			if px.a > 0.0:
				img.set_pixel(x, y, Color(minf(px.r * f, 1.0), minf(px.g * f, 1.0), minf(px.b * f, 1.0), px.a))
	return img

func _dye_gray(src: Image, ratio: Vector3) -> Image:
	# 灰度稿按明度×通道比染色（ART_BIBLE：灰度稿+材质染色）
	var img := src.duplicate() as Image
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var px := img.get_pixel(x, y)
			if px.a > 0.0:
				var lum := 0.299 * px.r + 0.587 * px.g + 0.114 * px.b
				img.set_pixel(x, y, Color(minf(lum * ratio.x * 1.9, 1.0), minf(lum * ratio.y * 1.9, 1.0), minf(lum * ratio.z * 1.9, 1.0), px.a))
	return img

func get_height(c: Vector2i) -> int:
	return int(home_heights.get(c, 0))

func _make_face(c: Vector2i, is_se: bool, drop: float, phase: float) -> Polygon2D:
	# 抬升格侧面：包内崖面纹理（64x96，左半=SW 面板/右半=SE 面板），按 drop 分段平铺、相邻格错相位
	var holder := Polygon2D.new()
	if drop <= 0.5:
		return holder
	var tex: Texture2D = tex_cliff_list[_hash2(c.x * 3 + (1 if is_se else 0), c.y * 5) % tex_cliff_list.size()]
	var u0 := 32.0 if is_se else 0.0
	var remain := drop
	var yoff := 0.0
	while remain > 0.5:
		var v0 := fmod(phase + yoff, 96.0)
		var seg := minf(remain, 96.0 - v0)
		var p := Polygon2D.new()
		p.texture = tex
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.color = Color(0.86, 0.86, 0.88) if is_se else Color(0.70, 0.70, 0.74)
		if is_se:
			# SE 面：右角 (32,0) → 下角 (0,24) 一边向下延伸（原点=菱形中心）
			p.polygon = PackedVector2Array([Vector2(32, yoff), Vector2(0, 24 + yoff), Vector2(0, 24 + yoff + seg), Vector2(32, yoff + seg)])
			p.uv = PackedVector2Array([Vector2(u0 + 32, v0), Vector2(u0, v0), Vector2(u0, v0 + seg), Vector2(u0 + 32, v0 + seg)])
		else:
			# SW 面：下角 (0,24) → 左角 (-32,0) 一边向下延伸
			p.polygon = PackedVector2Array([Vector2(0, 24 + yoff), Vector2(-32, yoff), Vector2(-32, yoff + seg), Vector2(0, 24 + yoff + seg)])
			p.uv = PackedVector2Array([Vector2(u0 + 32, v0), Vector2(u0, v0), Vector2(u0, v0 + seg), Vector2(u0 + 32, v0 + seg)])
		holder.add_child(p)
		yoff += seg
		remain -= seg
	return holder

func _refresh_height_cell(c: Vector2i) -> void:
	# 重建某格的高度节点（顶面+两侧崖面）；高度 0 且非创造格时清除
	if height_nodes.has(c):
		(height_nodes[c] as Node).queue_free()
		height_nodes.erase(c)
	var h := get_height(c)
	if h <= 0:
		return
	var node := Node2D.new()
	node.position = _iso_center(c) + Vector2(0, 2.0 - float(h) * LIFT)
	var top := Sprite2D.new()
	top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if h >= 2:
		top.texture = tex_cobble_tiles[_hash2(c.x, c.y) % tex_cobble_tiles.size()]
	else:
		top.texture = tex_grass_tiles[_hash2(c.x, c.y) % tex_grass_tiles.size()]
	node.add_child(top)
	var phase := float((_hash2(c.x, c.y) % 3) * 32)
	# +x 方向（SE）：邻格更低或水面/虚空时露面
	var hx := c + Vector2i(1, 0)
	var drop_se := 0.0
	if not home_cells.has(hx):
		drop_se = float(h) * LIFT + CLIFF_H
	elif home_cells[hx] == WATER:
		drop_se = float(h) * LIFT
	else:
		drop_se = float(h - get_height(hx)) * LIFT
	if drop_se > 0.5:
		node.add_child(_make_face(c, true, drop_se, phase))
	var hy := c + Vector2i(0, 1)
	var drop_sw := 0.0
	if not home_cells.has(hy):
		drop_sw = float(h) * LIFT + CLIFF_H
	elif home_cells[hy] == WATER:
		drop_sw = float(h) * LIFT
	else:
		drop_sw = float(h - get_height(hy)) * LIFT
	if drop_sw > 0.5:
		node.add_child(_make_face(c, false, drop_sw, phase))
	home_actors.add_child(node)
	height_nodes[c] = node

func _lift_attached(c: Vector2i, dh: float) -> void:
	# 抬升时把站在该格上的物件/散布/放置物一并抬高
	if home_objects.has(c):
		(home_objects[c]["node"] as Node2D).position.y -= dh
	if placed_objects.has(c):
		(placed_objects[c]["node"] as Node2D).position.y -= dh
	if decor_nodes.has(c):
		for n in decor_nodes[c]:
			(n as Node2D).position.y -= dh

func _iso_center(c: Vector2i) -> Vector2:
	return Vector2(ISO_OX + float(c.x - c.y) * 32.0, ISO_OY + float(c.x + c.y) * 24.0)

func cell_to_pos(c: Vector2i) -> Vector2:
	return _iso_center(c) + Vector2(0, 10)

func pos_to_cell(p: Vector2) -> Vector2i:
	var q := p - Vector2(ISO_OX, ISO_OY + 10.0)
	var u := q.x / 32.0
	var v := q.y / 24.0
	return Vector2i(roundi((u + v) / 2.0), roundi((v - u) / 2.0))

func _hash2(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663))

func _bottom_offset(tex: Texture2D, sc: float) -> float:
	# 让贴图内容底边落在节点原点下方 2px 处所需的 offset.y
	var r: Rect2i = used_rects.get(tex, Rect2i(0, 0, tex.get_width(), tex.get_height()))
	return 2.0 - (float(r.end.y) - float(tex.get_height()) / 2.0) * sc

func _make_shadow(parent: Node, sc: float) -> void:
	var sh := Sprite2D.new()
	sh.texture = tex_shadow
	sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sh.scale = Vector2(sc, sc)
	sh.position = Vector2(0, 3)
	sh.modulate = Color(1, 1, 1, 0.85)
	sh.z_index = -1
	parent.add_child(sh)

func cur_cells() -> Dictionary:
	return home_cells if current_world == "home" else other_cells

func _make_sky(parent: Node2D, tint: Color) -> void:
	var sky := Node2D.new()
	sky.z_index = -100
	parent.add_child(sky)
	for i in 110:
		var s := Sprite2D.new()
		s.texture = tex_star
		s.position = Vector2(rng.randf_range(-700, 2300), rng.randf_range(-700, 2300))
		var sc := rng.randf_range(0.3, 1.1)
		s.scale = Vector2(sc, sc)
		s.modulate = Color(tint, rng.randf_range(0.25, 0.9))
		sky.add_child(s)
	for i in 5:
		var f := Sprite2D.new()
		f.texture = tex_fog
		f.position = Vector2(rng.randf_range(-300, 1800), rng.randf_range(-200, 1700))
		f.scale = Vector2(rng.randf_range(2.0, 3.6), rng.randf_range(1.2, 2.0))
		f.modulate = Color(0.75, 0.8, 0.95, 0.16)
		f.z_index = 60
		parent.add_child(f)
		fog_nodes.append(f)

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0.027, 0.043, 0.118)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)

func _bake_ground(cells: Dictionary, tiles: Array, water_img: Image, face_se: Image, face_sw: Image, w: int, h: int, shore: bool = false) -> Sprite2D:
	# 等距烘焙：按 (x+y) 升序逐格 blend 菱形砖，边缘格补 SE/SW 崖面
	var minx := ISO_OX - float(h - 1) * 32.0 - 40.0
	var maxx := ISO_OX + float(w - 1) * 32.0 + 40.0
	var miny := ISO_OY - 28.0
	var maxy := ISO_OY + float(w + h - 2) * 24.0 + 24.0 + float(CLIFF_H) + 8.0
	var img := Image.create(int(maxx - minx), int(maxy - miny), false, Image.FORMAT_RGBA8)
	var order: Array = cells.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.x + a.y) * 100000 + a.x < (b.x + b.y) * 100000 + b.x)
	for c in order:
		var ctr := _iso_center(c)
		var tl := Vector2i(int(ctr.x - 32.0 - minx), int(ctr.y - 24.0 - miny))
		if cells[c] == WATER:
			img.blend_rect(water_img, Rect2i(Vector2i.ZERO, water_img.get_size()), tl - Vector2i(2, 2))
		else:
			var piece: Image = tiles[_hash2(c.x, c.y) % tiles.size()]
			img.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), tl - Vector2i(2, 2))
		if not cells.has(c + Vector2i(1, 0)):
			img.blend_rect(face_se, Rect2i(0, 0, TILE_W, FACE_H), tl)
		if not cells.has(c + Vector2i(0, 1)):
			img.blend_rect(face_sw, Rect2i(0, 0, TILE_W, FACE_H), tl)
	# P1.6 沙岸过渡：水格按陆地邻接掩码叠 autotile 沙件（草不直接贴水）
	if shore:
		for c in order:
			if cells[c] != WATER:
				continue
			var ctr2 := _iso_center(c)
			var tl2 := Vector2i(int(ctr2.x - 32.0 - minx), int(ctr2.y - 24.0 - miny)) - Vector2i(2, 2)
			var is_land := func(d: Vector2i) -> bool:
				return cells.get(c + d, -1) == GRASS
			var l_ne: bool = is_land.call(Vector2i(0, -1))
			var l_se: bool = is_land.call(Vector2i(1, 0))
			var l_sw: bool = is_land.call(Vector2i(0, 1))
			var l_nw: bool = is_land.call(Vector2i(-1, 0))
			var l_e: bool = is_land.call(Vector2i(1, -1))
			var l_s: bool = is_land.call(Vector2i(1, 1))
			var l_w: bool = is_land.call(Vector2i(-1, 1))
			var l_n: bool = is_land.call(Vector2i(-1, -1))
			var pieces: Array = []
			if l_ne and l_se and l_sw and l_nw:
				pieces.append("ring_full")
			else:
				if l_ne:
					pieces.append("edge_NE")
				if l_se:
					pieces.append("edge_SE")
				if l_sw:
					pieces.append("edge_SW")
				if l_nw:
					pieces.append("edge_NW")
				if l_e and l_ne and l_se:
					pieces.append("corner_E")
				if l_s and l_se and l_sw:
					pieces.append("corner_S")
				if l_w and l_sw and l_nw:
					pieces.append("corner_W")
				if l_n and l_nw and l_ne:
					pieces.append("corner_N")
				if l_e and not (l_ne and l_se):
					pieces.append("inner_NE")
				if l_s and not (l_se and l_sw):
					pieces.append("inner_SE")
				if l_w and not (l_sw and l_nw):
					pieces.append("inner_SW")
				if l_n and not (l_nw and l_ne):
					pieces.append("inner_NW")
			for pn in pieces:
				var pim: Image = img_trans[pn]
				img.blend_rect(pim, Rect2i(Vector2i.ZERO, pim.get_size()), tl2)
	var sp := Sprite2D.new()
	sp.texture = ImageTexture.create_from_image(img)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.position = Vector2(minx, miny)
	sp.z_index = -90
	return sp

func _build_home() -> void:
	rng.seed = 12345
	home_root = Node2D.new()
	home_root.name = "Home"
	add_child(home_root)
	_make_sky(home_root, Color(1, 1, 1))
	for y in HOME_H:
		for x in HOME_W:
			home_cells[Vector2i(x, y)] = GRASS
	# ponds: two random-walk blobs
	for blob in 2:
		var c := Vector2i(rng.randi_range(5, 26), rng.randi_range(5, 26))
		for step in 12:
			if c.x >= 2 and c.x < HOME_W - 2 and c.y >= 2 and c.y < HOME_H - 2:
				if c.distance_squared_to(home_spawn_cell) > 9:
					home_cells[c] = WATER
			c += [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][rng.randi_range(0, 3)]
	var ground := _bake_ground(home_cells, img_grass_tiles, img_water_tile, img_face_se, img_face_sw, HOME_W, HOME_H, true)
	home_root.add_child(ground)
	var shadow := Sprite2D.new()
	shadow.texture = tex_fog
	shadow.position = Vector2(ISO_OX, ISO_OY + 62.0 * 24.0 + float(CLIFF_H) + 120.0)
	shadow.scale = Vector2(11.0, 3.4)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.z_index = -95
	home_root.add_child(shadow)
	created_root = Node2D.new()
	home_root.add_child(created_root)
	home_actors = Node2D.new()
	home_actors.y_sort_enabled = true
	home_root.add_child(home_actors)
	_place_landmarks_and_core()
	# scatter trees and rocks
	var placed := 0
	var tries := 0
	while placed < 85 and tries < 900:
		tries += 1
		var c := Vector2i(rng.randi_range(1, HOME_W - 2), rng.randi_range(1, HOME_H - 2))
		if home_cells.get(c, GRASS) == WATER or home_objects.has(c) or c == CORE_CELL:
			continue
		if c.distance_squared_to(home_spawn_cell) <= 4:
			continue
		_add_home_object(c, "tree")
		placed += 1
	placed = 0
	tries = 0
	while placed < 35 and tries < 900:
		tries += 1
		var c := Vector2i(rng.randi_range(1, HOME_W - 2), rng.randi_range(1, HOME_H - 2))
		if home_cells.get(c, GRASS) == WATER or home_objects.has(c) or c == CORE_CELL:
			continue
		if c.distance_squared_to(home_spawn_cell) <= 4:
			continue
		_add_home_object(c, "rock")
		placed += 1
	_scatter_home_decor()
	overlay = CreateOverlay.new()
	overlay.z_index = 50
	overlay.visible = false
	home_root.add_child(overlay)

func _add_home_object(c: Vector2i, type: String) -> void:
	var node := Node2D.new()
	node.position = cell_to_pos(c)
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if type == "tree":
		var tex: Texture2D = tex_tree_list[[0, 1, 0, 1, 2, 3, 4, 2][_hash2(c.x, c.y) % 8]]
		sp.texture = tex
		var sc: float = [2.2, 2.2, 2.0, 2.0, 1.9][tex_tree_list.find(tex)]
		sp.scale = Vector2(sc, sc)
		sp.offset = Vector2(0, _bottom_offset(tex, sc))
		_make_shadow(node, 1.7)
	elif type == "rock":
		var tex2: Texture2D = tex_rock_list[_hash2(c.x * 3 + 1, c.y) % tex_rock_list.size()]
		sp.texture = tex2
		var sc2: float = [2.4, 1.8][tex_rock_list.find(tex2)]
		sp.scale = Vector2(sc2, sc2)
		sp.offset = Vector2(0, _bottom_offset(tex2, sc2))
		_make_shadow(node, 1.3)
	else:
		sp.texture = tex_stump
		sp.offset = Vector2(0, -12)
	node.add_child(sp)
	home_actors.add_child(node)
	home_objects[c] = {"type": type, "node": node, "sprite": sp}

func _make_decor(parent: Node, c: Vector2i, tex: Texture2D, sc: float, tint: Color) -> void:
	var node := Node2D.new()
	node.position = cell_to_pos(c) + Vector2(rng2.randf_range(-14.0, 14.0), rng2.randf_range(-4.0, 4.0))
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(sc, sc)
	sprite.offset = Vector2(0, _bottom_offset(tex, sc))
	sprite.modulate = tint
	node.add_child(sprite)
	parent.add_child(node)
	if parent == home_actors:
		if not decor_nodes.has(c):
			decor_nodes[c] = []
		decor_nodes[c].append(node)

func _place_landmarks_and_core() -> void:
	# L 级地标大树 2 株：包内整株最大约 2.1 人高，按素材线结论放大 1.9-2.0 倍作地标
	var spots := [Vector2i(9, 7), Vector2i(22, 8), Vector2i(8, 22), Vector2i(24, 24)]
	var texs: Array = [tex_treeL2, tex_treeL5]
	var scs := [2.0, 1.9]
	var anchors := [Vector2(35.6, 82.0), Vector2(35.6, 82.0)]
	var done := 0
	for i in spots.size():
		if done >= 2:
			break
		var c: Vector2i = spots[i]
		if home_cells.get(c, GRASS) != GRASS or home_objects.has(c):
			continue
		if c.distance_squared_to(home_spawn_cell) <= 36:
			continue
		var node := Node2D.new()
		node.position = cell_to_pos(c)
		var sp := Sprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tex: Texture2D = texs[done]
		sp.texture = tex
		var sc: float = scs[done]
		sp.scale = Vector2(sc, sc)
		var a: Vector2 = anchors[done]
		sp.offset = Vector2((float(tex.get_width()) / 2.0 - a.x) * sc, (float(tex.get_height()) / 2.0 - a.y) * sc + 2.0)
		node.add_child(sp)
		_make_shadow(node, 2.6)
		home_actors.add_child(node)
		home_objects[c] = {"type": "bigtree", "node": node, "sprite": sp}
		done += 1
	# 岛核：出生点旁固定格（石碑嵌晶）
	var knode := Node2D.new()
	knode.position = cell_to_pos(CORE_CELL)
	var ksp := Sprite2D.new()
	ksp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ksp.texture = tex_core
	ksp.scale = Vector2(2.0, 2.0)
	ksp.offset = Vector2(0, _bottom_offset(tex_core, 2.0))
	knode.add_child(ksp)
	_make_shadow(knode, 1.6)
	home_actors.add_child(knode)
	core_node = knode
	core_sprite = ksp
	home_objects[CORE_CELL] = {"type": "core", "node": knode, "sprite": ksp}

func _scatter_home_decor() -> void:
	rng2.seed = 4242
	home_decor_count = 0
	var land := 0
	for c in home_cells:
		if home_cells[c] == GRASS:
			land += 1
	# 包内散布 8 类：密度 = manifest 建议 ×4（合计 25 件/100 格），类别比例照 manifest
	for cat in SCATTER_DENSITY:
		var target := int(round(float(SCATTER_DENSITY[cat]) * float(land) / 100.0))
		var arr: Array = tex_scatter[cat]
		var placed := 0
		var tries := 0
		while placed < target and tries < 6000:
			tries += 1
			var c := Vector2i(rng2.randi_range(0, HOME_W - 1), rng2.randi_range(0, HOME_H - 1))
			if home_cells.get(c, GRASS) != GRASS or home_objects.has(c) or c == CORE_CELL:
				continue
			if c.distance_to(home_spawn_cell) < 2.0:
				continue
			_make_decor(home_actors, c, arr[rng2.randi_range(0, arr.size() - 1)], rng2.randf_range(1.0, 1.3), Color.WHITE)
			placed += 1
			home_decor_count += 1
	# 灌木（原有散布，略增至 30）
	var placed2 := 0
	var tries2 := 0
	while placed2 < 30 and tries2 < 900:
		tries2 += 1
		var c := Vector2i(rng2.randi_range(0, HOME_W - 1), rng2.randi_range(0, HOME_H - 1))
		if home_cells.get(c, GRASS) != GRASS or home_objects.has(c) or c == CORE_CELL:
			continue
		if c.distance_to(home_spawn_cell) < 2.0:
			continue
		var tex: Texture2D = tex_bush_list[rng2.randi_range(0, tex_bush_list.size() - 1)]
		_make_decor(home_actors, c, tex, rng2.randf_range(1.3, 1.6), Color.WHITE)
		placed2 += 1
		home_decor_count += 1

func _build_other() -> void:
	other_root = Node2D.new()
	other_root.name = "Other"
	add_child(other_root)
	_make_sky(other_root, Color(0.65, 0.9, 1.0))
	for y in OTHER_H:
		for x in OTHER_W:
			other_cells[Vector2i(x, y)] = GRASS
	var ground := _bake_ground(other_cells, img_snow_tiles, img_water_tile, img_face_se_snow, img_face_sw_snow, OTHER_W, OTHER_H)
	other_root.add_child(ground)
	var shadow := Sprite2D.new()
	shadow.texture = tex_fog
	shadow.position = Vector2(ISO_OX + 96.0, ISO_OY + 40.0 * 24.0 + float(CLIFF_H) + 80.0)
	shadow.scale = Vector2(8.0, 2.8)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.z_index = -95
	other_root.add_child(shadow)
	other_actors = Node2D.new()
	other_actors.y_sort_enabled = true
	other_root.add_child(other_actors)
	# portal
	portal_node = Node2D.new()
	portal_node.position = cell_to_pos(portal_cell)
	var psp := Sprite2D.new()
	psp.texture = tex_portal
	psp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	psp.scale = Vector2(0.9, 0.9)
	psp.offset = Vector2(0, _bottom_offset(tex_portal, 0.9))
	portal_node.add_child(psp)
	other_actors.add_child(portal_node)
	# crystals
	var placed := 0
	var tries := 0
	while placed < 10 and tries < 500:
		tries += 1
		var c := Vector2i(rng.randi_range(1, OTHER_W - 2), rng.randi_range(1, OTHER_H - 2))
		if c == portal_cell or c == other_spawn_cell or other_crystals.has(c):
			continue
		_add_crystal(c)
		placed += 1
	_scatter_other_decor()

func _add_crystal(c: Vector2i) -> void:
	var node := Node2D.new()
	node.position = cell_to_pos(c)
	_make_shadow(node, 0.9)
	var sp := Sprite2D.new()
	sp.texture = tex_crystal
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2(1.7, 1.7)
	sp.offset = Vector2(0, _bottom_offset(tex_crystal, 1.7))
	node.add_child(sp)
	other_actors.add_child(node)
	other_crystals[c] = node

func _scatter_other_decor() -> void:
	var cold := Color(0.84, 0.91, 1.08)
	var placed := 0
	var tries := 0
	while placed < 56 and tries < 3000:
		tries += 1
		var c := Vector2i(rng2.randi_range(0, OTHER_W - 1), rng2.randi_range(0, OTHER_H - 1))
		if other_crystals.has(c) or c == portal_cell or c == other_spawn_cell:
			continue
		if c.distance_to(other_spawn_cell) < 2.0:
			continue
		var roll := rng2.randi_range(1, 20)
		if roll <= 8:
			_make_decor(other_actors, c, tex_decor[["tuft0", "tuft1", "tuft2"][rng2.randi_range(0, 2)]], rng2.randf_range(1.0, 1.3), cold)
		elif roll <= 12:
			_make_decor(other_actors, c, tex_decor["icecube"], rng2.randf_range(1.3, 1.7), Color.WHITE)
		elif roll <= 16:
			_make_decor(other_actors, c, tex_decor["icecube"], rng2.randf_range(1.1, 1.4), Color.WHITE)
		elif roll <= 18:
			_make_decor(other_actors, c, tex_bush_list[rng2.randi_range(0, 1)], rng2.randf_range(1.2, 1.5), cold)
		else:
			_make_decor(other_actors, c, tex_bush_list[rng2.randi_range(0, 1)], rng2.randf_range(1.3, 1.6), cold)
		placed += 1
	for spot in [Vector2i(3, 3), Vector2i(20, 14)]:
		if other_crystals.has(spot) or spot == portal_cell:
			continue
		_make_decor(other_actors, spot, tex_decor["igloo"], 2.0, Color.WHITE)

func _build_player() -> void:
	player = Node2D.new()
	player.name = "Player"
	player_sprite = Sprite2D.new()
	player_sprite.texture = tex_player
	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_sprite.region_enabled = true
	player_sprite.region_rect = Rect2(0, 0, 32, 48)
	player_sprite.scale = Vector2(P_SCALE, P_SCALE)
	player_sprite.offset = Vector2(0, -22.5)
	player.add_child(player_sprite)
	home_actors.add_child(player)
	player.global_position = cell_to_pos(home_spawn_cell)

func _set_player_frame(row: int, col: int) -> void:
	player_row = row
	player_frame = col
	player_row_shown = row
	player_sprite.region_rect = Rect2(col * 32, row * 48, 32, 48)

func _set_world_active() -> void:
	home_root.visible = current_world == "home"
	other_root.visible = current_world == "other"

func _play_bgm() -> void:
	if bgm_home == null:
		return
	bgm_home.stream_paused = current_world != "home"
	bgm_other.stream_paused = current_world != "other"

func _build_hud() -> void:
	var font: Font = load("res://assets/font.ttf")
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 20
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	layer.add_child(root)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.72)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	top.add_theme_stylebox_override("panel", sb)
	root.add_child(top)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 26)
	top.add_child(hbox)
	var title := Label.new()
	title.text = "虚空浮岛"
	title.add_theme_font_size_override("font_size", 24)
	hbox.add_child(title)
	hud_world = Label.new()
	hbox.add_child(hud_world)
	hud_res = Label.new()
	hbox.add_child(hud_res)
	hud_toast = Label.new()
	hud_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_toast.position = Vector2(-200, 64)
	hud_toast.size = Vector2(400, 34)
	hud_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_toast.add_theme_font_size_override("font_size", 24)
	hud_toast.modulate = Color(1, 1, 1, 0)
	root.add_child(hud_toast)
	hud_hint = Label.new()
	hud_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hud_hint.position = Vector2(0, -44)
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hud_hint.add_theme_constant_override("shadow_offset_x", 1)
	hud_hint.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(hud_hint)
	var btns := HBoxContainer.new()
	btns.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btns.position = Vector2(-500, -108)
	btns.size = Vector2(484, 56)
	btns.add_theme_constant_override("separation", 12)
	root.add_child(btns)
	var btn_gather := Button.new()
	btn_gather.text = "采集 (E)"
	btn_gather.focus_mode = Control.FOCUS_NONE
	btn_gather.custom_minimum_size = Vector2(112, 56)
	btn_gather.pressed.connect(func() -> void:
		play_sfx("click")
		try_gather()
	)
	btns.add_child(btn_gather)
	btn_create = Button.new()
	btn_create.text = "创造 (C)"
	btn_create.focus_mode = Control.FOCUS_NONE
	btn_create.custom_minimum_size = Vector2(112, 56)
	btn_create.pressed.connect(func() -> void:
		play_sfx("click")
		set_create_mode(not create_mode)
	)
	btns.add_child(btn_create)
	var btn_home := Button.new()
	btn_home.text = "家园 (H)"
	btn_home.focus_mode = Control.FOCUS_NONE
	btn_home.custom_minimum_size = Vector2(112, 56)
	btn_home.pressed.connect(func() -> void:
		play_sfx("click")
		_open_home_panel("overview")
	)
	btns.add_child(btn_home)
	var btn_abs := Button.new()
	btn_abs.text = "吸收 (R)"
	btn_abs.focus_mode = Control.FOCUS_NONE
	btn_abs.custom_minimum_size = Vector2(112, 56)
	btn_abs.pressed.connect(func() -> void:
		play_sfx("click")
		_open_absorb()
	)
	btns.add_child(btn_abs)
	_build_panels(root)

func _paper_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("F7E6C5")
	sb.border_color = Color("4D3A28")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

func _dark_label(t: String, size: int = 20) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color("4D3A28"))
	l.add_theme_font_size_override("font_size", size)
	return l

func _build_panels(root: Control) -> void:
	# 家园面板（羊皮纸色系，照 ART_BIBLE UI 色板）
	home_panel = PanelContainer.new()
	home_panel.add_theme_stylebox_override("panel", _paper_style())
	home_panel.set_anchors_preset(Control.PRESET_CENTER)
	home_panel.position = Vector2(-230, -190)
	home_panel.size = Vector2(460, 380)
	home_panel.visible = false
	root.add_child(home_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	home_panel.add_child(vb)
	vb.add_child(_dark_label("家园 · 浮岛总览", 24))
	var tabrow := HBoxContainer.new()
	tabrow.add_theme_constant_override("separation", 8)
	vb.add_child(tabrow)
	var b1 := Button.new()
	b1.text = "总览"
	b1.focus_mode = Control.FOCUS_NONE
	b1.pressed.connect(func() -> void: _show_panel_page("overview"))
	tabrow.add_child(b1)
	var b2 := Button.new()
	b2.text = "角色"
	b2.focus_mode = Control.FOCUS_NONE
	b2.pressed.connect(func() -> void: _show_panel_page("char"))
	tabrow.add_child(b2)
	var b3 := Button.new()
	b3.text = "关闭 (H)"
	b3.focus_mode = Control.FOCUS_NONE
	b3.pressed.connect(func() -> void: home_panel.visible = false)
	tabrow.add_child(b3)
	panel_overview = VBoxContainer.new()
	panel_overview.add_theme_constant_override("separation", 6)
	vb.add_child(panel_overview)
	for i in 7:
		var l := _dark_label("")
		panel_overview.add_child(l)
		panel_labels["ov%d" % i] = l
	panel_char = VBoxContainer.new()
	panel_char.add_theme_constant_override("separation", 6)
	panel_char.visible = false
	vb.add_child(panel_char)
	for i in 6:
		var l2 := _dark_label("")
		panel_char.add_child(l2)
		panel_labels["ch%d" % i] = l2
	# 吸收三选一面板
	absorb_panel = PanelContainer.new()
	absorb_panel.add_theme_stylebox_override("panel", _paper_style())
	absorb_panel.set_anchors_preset(Control.PRESET_CENTER)
	absorb_panel.position = Vector2(-190, -130)
	absorb_panel.size = Vector2(380, 260)
	absorb_panel.visible = false
	root.add_child(absorb_panel)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	absorb_panel.add_child(av)
	av.add_child(_dark_label("吸收晶核 · 选择成长", 22))
	for o in [["1 · 体魄 +1（采集双倍）", "might"], ["2 · 灵巧 +1（移动速度）", "dex"], ["3 · 感知 +1（采晶增益）", "per"]]:
		var b := Button.new()
		b.text = o[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(320, 44)
		var kind: String = o[1]
		b.pressed.connect(func() -> void: _do_absorb(kind))
		av.add_child(b)
	# 创造模式页签 + 放置调色板（左上）
	create_ui = VBoxContainer.new()
	create_ui.set_anchors_preset(Control.PRESET_TOP_LEFT)
	create_ui.position = Vector2(12, 64)
	create_ui.add_theme_constant_override("separation", 6)
	create_ui.visible = false
	root.add_child(create_ui)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	create_ui.add_child(trow)
	for t in [["地块", "land"], ["抬升", "raise"], ["放置", "place"]]:
		var tb := Button.new()
		tb.text = t[0]
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(76, 40)
		var tk: String = t[1]
		tb.pressed.connect(func() -> void: set_create_tab(tk))
		trow.add_child(tb)
		tab_btns[tk] = tb
	palette_ui = VBoxContainer.new()
	palette_ui.add_theme_constant_override("separation", 6)
	palette_ui.visible = false
	create_ui.add_child(palette_ui)
	for kind in PLACE_ITEMS:
		var pb := Button.new()
		pb.focus_mode = Control.FOCUS_NONE
		pb.custom_minimum_size = Vector2(250, 40)
		var kk: String = kind
		pb.pressed.connect(func() -> void:
			place_sel = kk
			_refresh_palette()
		)
		palette_ui.add_child(pb)
		palette_btns[kind] = pb

func _show_panel_page(page: String) -> void:
	panel_overview.visible = page == "overview"
	panel_char.visible = page == "char"
	_refresh_panel()

func _open_home_panel(page: String) -> void:
	home_panel.visible = true
	_show_panel_page(page)

func _refresh_panel() -> void:
	if home_panel == null or not home_panel.visible:
		return
	if panel_overview.visible:
		var dev := development()
		var lv := level_for_dev(dev)
		var next_need := ""
		if lv < 4:
			var thr: int = [50, 150, 350][lv - 1]
			next_need = "（距 Lv.%d 还差 %d）" % [lv + 1, thr - dev]
		panel_labels["ov0"].text = "领地：%d 格" % land_count()
		panel_labels["ov1"].text = "发展度：%d" % dev
		panel_labels["ov2"].text = "岛屿等级：Lv.%d %s" % [lv, next_need]
		panel_labels["ov3"].text = "肥沃度：%d%%（草地占比）" % fertility_pct()
		panel_labels["ov4"].text = "幸福度：%d / 100" % happiness()
		panel_labels["ov5"].text = "人口：1"
		panel_labels["ov6"].text = "发展 = 创造格×1 + 放置物件×3 + 抬升格×2"
	else:
		panel_labels["ch0"].text = "体魄：%d（采集双倍概率 +%d%%）" % [stat_might, stat_might * 2]
		panel_labels["ch1"].text = "灵巧：%d（移动速度 +%d%%）" % [stat_dex, mini(stat_dex, 20)]
		panel_labels["ch2"].text = "感知：%d（采晶额外+1能量概率 +%d%%）" % [stat_per, stat_per * 2]
		panel_labels["ch3"].text = "晶核：%d 枚（R 吸收 / 创造时 1 枚折抵 3 能量）" % cores
		panel_labels["ch4"].text = "已吸收总数：%d" % absorbed_total
		panel_labels["ch5"].text = "晶核来自晶能荒原的能量晶体（采集 +1 枚）"

func _open_absorb() -> void:
	if cores < 1:
		play_sfx("error")
		_toast("没有晶核：去晶能荒原采集能量晶体（+1 晶核/颗）")
		return
	absorb_panel.visible = true

func _do_absorb(kind: String) -> void:
	if absorb(kind):
		absorb_panel.visible = false
		_toast("吸收晶核：%s +1" % {"might": "体魄", "dex": "灵巧", "per": "感知"}[kind])
		_refresh_panel()

func _refresh_create_ui() -> void:
	if create_ui == null:
		return
	create_ui.visible = create_mode
	var names := {"land": "地块", "raise": "抬升", "place": "放置"}
	for t in tab_btns:
		(tab_btns[t] as Button).text = ("▶ " if create_tab == t else "") + String(names[t])
	_refresh_palette()

func _refresh_palette() -> void:
	if palette_ui == null:
		return
	palette_ui.visible = create_mode and create_tab == "place"
	for kind in palette_btns:
		var spec: Dictionary = PLACE_ITEMS[kind]
		var b: Button = palette_btns[kind]
		b.text = "%s%s（木%d 石%d）" % ["▶ " if place_sel == kind else "", String(spec["name"]), int(spec["wood"]), int(spec["stone"])]
		b.disabled = wood < int(spec["wood"]) or stone < int(spec["stone"])

func _build_audio() -> void:
	bgm_home = _make_bgm("res://assets/audio/bgm_home.ogg")
	bgm_other = _make_bgm("res://assets/audio/bgm_other.ogg")
	for n in ["chop", "break", "mine", "pickup", "crystal", "create", "portal", "fall", "click", "error"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/" + n + ".wav")
		p.volume_db = -15.0 if n == "pickup" else -6.0
		add_child(p)
		sfx[n] = p

func _make_bgm(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif stream is AudioStreamOggVorbis:
		var o := stream as AudioStreamOggVorbis
		o.loop = true
		o.loop_offset = 0.0
	p.stream = stream
	p.volume_db = -21.0
	add_child(p)
	p.play()
	return p

func play_sfx(n: String) -> void:
	if sfx.has(n):
		sfx[n].play()

func play_sfx_delayed(n: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	play_sfx(n)

func _update_hud() -> void:
	if hud_world == null:
		return
	hud_world.text = "世界：家园浮岛" if current_world == "home" else "世界：晶能荒原"
	hud_res.text = "能量 %d    木材 %d    石材 %d    晶核 %d" % [energy, wood, stone, cores]
	btn_create.text = "退出创造" if create_mode else "创造 (C)"

func _toast(msg: String) -> void:
	hud_toast.text = msg
	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()
	hud_toast.modulate = Color(1, 1, 1, 1)
	toast_tween = create_tween()
	toast_tween.tween_interval(1.1)
	toast_tween.tween_property(hud_toast, "modulate:a", 0.0, 0.6)

func _physics_process(delta: float) -> void:
	if player == null or falling:
		return
	# portal proximity
	if current_world == "other":
		if player.global_position.distance_to(cell_to_pos(portal_cell)) < 34.0:
			enter_portal()
			return
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1
	if dir != Vector2.ZERO:
		has_move_target = false
		dir = dir.normalized()
	elif has_move_target:
		var diff := move_target - player.global_position
		if diff.length() < 7.0:
			has_move_target = false
		else:
			dir = diff.normalized()
	var moving := dir != Vector2.ZERO
	if moving:
		_move_axis(Vector2(dir.x, 0), delta)
		_move_axis(Vector2(0, dir.y), delta)
		var row := player_row
		if absf(dir.x) >= absf(dir.y):
			row = 2 if dir.x > 0.0 else 1
		else:
			row = 0 if dir.y > 0.0 else 3
		bob_time += delta * 9.0
		var f := int(bob_time) % 4
		if f != player_frame or row != player_row_shown:
			_set_player_frame(row, f)
	else:
		bob_time = 0.0
		if player_frame != 0:
			_set_player_frame(player_row, 0)
	# fall check: feet cell not in land
	var feet := player.global_position + Vector2(0, -6)
	if not cur_cells().has(pos_to_cell(feet)):
		start_fall()

func _move_axis(axis: Vector2, delta: float) -> void:
	var step := axis * PLAYER_SPEED * speed_multiplier() * delta
	var np := player.global_position + step
	if _is_blocked(np):
		has_move_target = false
		return
	player.global_position = np

func _is_blocked(p: Vector2) -> bool:
	var cells := cur_cells()
	for off in [Vector2(0, -6), Vector2(-11, -6), Vector2(11, -6)]:
		var c := pos_to_cell(p + off)
		if not cells.has(c):
			continue  # void is walkable -> fall handles it
		if cells[c] == WATER:
			return true
		if current_world == "home" and home_objects.has(c):
			return true
		if current_world == "home" and placed_objects.has(c):
			return true
		if current_world == "home":
			# 高度规则：与脚下格高度差 ≤1 可走，差 2 阻挡
			var pc := pos_to_cell(player.global_position + Vector2(0, -6))
			var ph := 0
			if cells.has(pc) and cells[pc] != WATER:
				ph = get_height(pc)
			if absi(get_height(c) - ph) > 1:
				return true
		if current_world == "other" and other_crystals.has(c):
			return true
		if current_world == "other" and c == portal_cell:
			return true
	return false

func _process(delta: float) -> void:
	if camera != null and player != null and not cam_override:
		camera.global_position = player.global_position + Vector2(0, -30)
	if portal_node != null and is_instance_valid(portal_node):
		var s := 0.9 + sin(Time.get_ticks_msec() / 280.0) * 0.07
		portal_node.scale = Vector2(s, s)
	for f in fog_nodes:
		if is_instance_valid(f):
			f.position.x += delta * 5.0
			if f.position.x > 2400:
				f.position.x = -800
	# 玩家视觉高度：平滑趋向脚下格高度（走下高地/坠落时回落）
	if player_sprite != null and player != null:
		var target_lift := 0.0
		if current_world == "home" and not falling:
			var fc := pos_to_cell(player.global_position + Vector2(0, -6))
			if home_cells.has(fc) and home_cells[fc] != WATER:
				target_lift = float(get_height(fc)) * LIFT
		player_lift = move_toward(player_lift, target_lift, delta * 300.0)
		player_sprite.position.y = -player_lift
	# 岛核呼吸脉动
	if core_sprite != null and is_instance_valid(core_sprite):
		var cs := 2.0 + sin(Time.get_ticks_msec() / 600.0) * 0.08
		core_sprite.scale = Vector2(cs, cs)
	# 篝火火焰闪烁
	for fx in campfire_fx:
		if is_instance_valid(fx):
			var fl := 0.88 + sin(Time.get_ticks_msec() / 90.0 + float(fx.get_instance_id() % 7)) * 0.12
			fx.scale = Vector2(fl, 2.0 - fl)
	if home_panel != null and home_panel.visible:
		_refresh_panel()
	hint_timer -= delta
	if hint_timer <= 0:
		hint_timer = 0.25
		_refresh_hint()

func _refresh_hint() -> void:
	if hud_hint == null:
		return
	if create_mode:
		if create_tab == "land":
			hud_hint.text = "创造·地块：点击虚空格造地（5 能量/格，晶核可折抵） · Tab 切换页签 · C 退出"
		elif create_tab == "raise":
			hud_hint.text = "创造·抬升：点击已有地块抬升 1 级（8 能量，最高 2 级） · Tab 切换页签"
		else:
			hud_hint.text = "创造·放置：点左侧调色板选物件，再点高亮格放置 · Q 切换物件 · Tab 切换页签"
		return
	var near := _nearest_interactable()
	if not near.is_empty():
		var label: String = {"tree": "砍伐树木", "rock": "开采岩石", "crystal": "采集能量晶体"}.get(near["kind"], "采集")
		hud_hint.text = "按 E 或点「采集」：" + label
	elif current_world == "home":
		hud_hint.text = "WASD/方向键或点击移动 · 走出岛屿边缘即可跳入虚空"
	else:
		hud_hint.text = "采集能量晶体 · 走进发光传送门返回家园 · 边缘跳下也可返回"

func _nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 82.0
	if current_world == "home":
		for c in home_objects.keys():
			var t: String = home_objects[c]["type"]
			if t != "tree" and t != "rock":
				continue
			var d := player.global_position.distance_to(cell_to_pos(c))
			if d < best_d:
				best_d = d
				best = {"kind": t, "cell": c}
	else:
		for c in other_crystals.keys():
			var d := player.global_position.distance_to(cell_to_pos(c))
			if d < best_d:
				best_d = d
				best = {"kind": "crystal", "cell": c}
	return best

func try_gather() -> bool:
	if falling:
		return false
	var near := _nearest_interactable()
	if near.is_empty():
		return false
	var c: Vector2i = near["cell"]
	if near["kind"] == "tree":
		# 体魄：每点 +2% 概率采集双倍
		var dbl_t := randf() < double_chance()
		wood += 4 if dbl_t else 2
		home_objects[c]["type"] = "stump"
		home_objects[c]["sprite"].texture = tex_stump
		home_objects[c]["sprite"].scale = Vector2(1, 1)
		home_objects[c]["sprite"].offset = Vector2(0, -12)
		play_sfx("chop")
		play_sfx_delayed("break", 0.22)
		_toast("+4 木材（体魄双倍！）" if dbl_t else "+2 木材")
	elif near["kind"] == "rock":
		var dbl_r := randf() < double_chance()
		stone += 4 if dbl_r else 2
		home_objects[c]["node"].queue_free()
		home_objects.erase(c)
		play_sfx("mine")
		play_sfx("pickup")
		_toast("+4 石材（体魄双倍！）" if dbl_r else "+2 石材")
	elif near["kind"] == "crystal":
		energy += 3
		cores += 1
		# 感知：每点 +2% 概率采晶时额外 +1 能量
		var bonus := randf() < perception_chance()
		if bonus:
			energy += 1
		other_crystals[c].queue_free()
		other_crystals.erase(c)
		play_sfx("crystal")
		play_sfx("pickup")
		_toast("+3 能量 · +1 晶核" + ("（感知 +1 能量）" if bonus else ""))
	_update_hud()
	save_game()
	return true

func start_fall() -> void:
	if falling:
		return
	falling = true
	has_move_target = false
	play_sfx("fall")
	var target := "other" if current_world == "home" else "home"
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player_sprite, "scale", player_sprite.scale * 0.25, 0.9)
	tw.tween_property(player_sprite, "modulate:a", 0.0, 0.9)
	tw.tween_property(camera, "zoom", Vector2(CAM_ZOOM * 1.3, CAM_ZOOM * 1.3), 0.9)
	tw.chain().tween_callback(func() -> void:
		switch_world(target)
		player_sprite.modulate.a = 0.0
		var tw2 := create_tween()
		tw2.tween_property(player_sprite, "modulate:a", 1.0, 0.45)
		tw2.tween_callback(func() -> void:
			falling = false
		)
	)

func switch_world(name: String) -> void:
	current_world = name
	_set_world_active()
	var actors := home_actors if name == "home" else other_actors
	if player.get_parent() != actors:
		player.get_parent().remove_child(player)
		actors.add_child(player)
	player.global_position = cell_to_pos(home_spawn_cell if name == "home" else other_spawn_cell)
	player_sprite.scale = Vector2(P_SCALE, P_SCALE)
	camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	camera.global_position = player.global_position + Vector2(0, -30)
	_play_bgm()
	_update_hud()
	save_game()
	world_switched.emit(name)

func enter_portal() -> void:
	if falling or current_world != "other":
		return
	falling = true
	play_sfx("portal")
	var tw := create_tween()
	tw.tween_property(player_sprite, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		switch_world("home")
		var tw2 := create_tween()
		tw2.tween_property(player_sprite, "modulate:a", 1.0, 0.4)
		tw2.tween_callback(func() -> void:
			falling = false
		)
	)

func compute_candidates() -> Array:
	var set := {}
	for c in home_cells.keys():
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not home_cells.has(n):
				set[n] = true
	var arr := set.keys()
	arr.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y * 1000 + a.x < b.y * 1000 + b.x)
	return arr

# ---------------- P1.6 成长轴 ----------------
func double_chance() -> float:
	# 体魄：每点 +2% 采集双倍概率
	return float(stat_might) * 0.02

func speed_multiplier() -> float:
	# 灵巧：每点 +1% 移速，上限 +20%
	return 1.0 + minf(float(stat_dex) * 0.01, 0.20)

func perception_chance() -> float:
	# 感知：每点 +2% 采晶额外 +1 能量概率
	return float(stat_per) * 0.02

func absorb(kind: String) -> bool:
	if cores < 1:
		return false
	cores -= 1
	absorbed_total += 1
	if kind == "might":
		stat_might += 1
	elif kind == "dex":
		stat_dex += 1
	else:
		stat_per += 1
	play_sfx("crystal")
	_update_hud()
	save_game()
	return true

func _pay_energy(cost: int) -> int:
	# 支付能量：不足时按 1 晶核 = 3 能量自动折抵。返回消耗晶核数，-1 = 支付失败（不扣任何资源）
	if energy >= cost:
		energy -= cost
		return 0
	var lack := cost - energy
	var need := int(ceil(float(lack) / 3.0))
	if cores < need:
		return -1
	cores -= need
	energy = energy + need * 3 - cost
	return need

# ---------------- P1.6 据点指标 ----------------
func land_count() -> int:
	return home_cells.size()

func development() -> int:
	# 发展度 = 创造格数×1 + 放置物件数×3 + 抬升格数×2
	return created_cells.size() + placed_objects.size() * 3 + home_heights.size() * 2

func fertility_pct() -> int:
	# 肥沃度 = 草地类格占全部陆地格的百分比
	var total := home_cells.size()
	if total == 0:
		return 0
	var g := 0
	for c in home_cells:
		if home_cells[c] == GRASS:
			g += 1
	return int(round(100.0 * float(g) / float(total)))

func happiness() -> int:
	# 幸福度（0-100）= 装饰分 50 × min(每百格散布数/25, 1) + 绿化分 50 × min(现存树木数/85, 1)
	var land := maxf(float(land_count()), 1.0)
	var dens := float(home_decor_count) / land * 100.0
	var trees := 0
	for c in home_objects:
		var t: String = home_objects[c]["type"]
		if t == "tree" or t == "bigtree":
			trees += 1
	return clampi(int(round(50.0 * minf(dens / 25.0, 1.0) + 50.0 * minf(float(trees) / 85.0, 1.0))), 0, 100)

func level_for_dev(dev: int) -> int:
	if dev >= 350:
		return 4
	if dev >= 150:
		return 3
	if dev >= 50:
		return 2
	return 1

func _check_island_level() -> void:
	var lv := level_for_dev(development())
	if lv > island_level:
		island_level = lv
		play_sfx("crystal")
		_toast("岛屿升级！当前 Lv.%d" % lv)

# ---------------- P1.6 抬升 / 放置 ----------------
func compute_raise_candidates() -> Array:
	var arr: Array = []
	for c in home_cells.keys():
		if home_cells[c] == GRASS and c != CORE_CELL and get_height(c) < 2:
			arr.append(c)
	return arr

func compute_place_candidates() -> Array:
	var arr: Array = []
	for c in home_cells.keys():
		if home_cells[c] == GRASS and not home_objects.has(c) and not placed_objects.has(c) and c != CORE_CELL:
			arr.append(c)
	return arr

func try_raise_at(c: Vector2i) -> bool:
	if not create_mode or current_world != "home" or create_tab != "raise":
		return false
	if home_cells.get(c, -1) != GRASS or c == CORE_CELL:
		return false
	var h := get_height(c)
	if h >= 2:
		play_sfx("error")
		_toast("已是最高（2 级）")
		return false
	if _pay_energy(RAISE_COST) < 0:
		play_sfx("error")
		_toast("能量不足（抬升需要 %d，晶核可折抵）" % RAISE_COST)
		return false
	home_heights[c] = h + 1
	if tile_nodes.has(c):
		(tile_nodes[c] as Node).queue_free()
		tile_nodes.erase(c)
	_lift_attached(c, LIFT)
	_refresh_height_cell(c)
	var back1 := c - Vector2i(1, 0)
	if get_height(back1) > 0:
		_refresh_height_cell(back1)
	var back2 := c - Vector2i(0, 1)
	if get_height(back2) > 0:
		_refresh_height_cell(back2)
	play_sfx("create")
	_toast("地块抬升至 %d 级（-8 能量）" % (h + 1))
	_refresh_overlay()
	_check_island_level()
	_update_hud()
	save_game()
	return true

func try_place_at(c: Vector2i) -> bool:
	if not create_mode or current_world != "home" or create_tab != "place":
		return false
	if not compute_place_candidates().has(c):
		return false
	var spec: Dictionary = PLACE_ITEMS[place_sel]
	if wood < int(spec["wood"]) or stone < int(spec["stone"]):
		play_sfx("error")
		_toast("材料不足：%s 需要 木%d 石%d" % [spec["name"], int(spec["wood"]), int(spec["stone"])])
		return false
	wood -= int(spec["wood"])
	stone -= int(spec["stone"])
	_add_placed(c, place_sel)
	play_sfx("create")
	_toast("放置了%s" % spec["name"])
	_refresh_overlay()
	_refresh_palette()
	_check_island_level()
	_update_hud()
	save_game()
	return true

func _add_placed(c: Vector2i, kind: String) -> void:
	var node := Node2D.new()
	node.position = cell_to_pos(c) + Vector2(0, -float(get_height(c)) * LIFT)
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "fence":
		sp.texture = tex_fence
		sp.scale = Vector2(1.6, 1.6)
		sp.offset = Vector2(0, _bottom_offset(tex_fence, 1.6))
		node.add_child(sp)
		_make_shadow(node, 1.2)
	elif kind == "chest":
		sp.texture = tex_chest
		sp.scale = Vector2(1.5, 1.5)
		sp.offset = Vector2(0, _bottom_offset(tex_chest, 1.5))
		node.add_child(sp)
		_make_shadow(node, 1.2)
	elif kind == "workbench":
		sp.texture = tex_workbench
		sp.scale = Vector2(1.6, 1.6)
		sp.offset = Vector2(0, _bottom_offset(tex_workbench, 1.6))
		node.add_child(sp)
		_make_shadow(node, 1.4)
	elif kind == "campfire":
		sp.texture = tex_logs
		sp.scale = Vector2(1.3, 1.3)
		sp.offset = Vector2(0, _bottom_offset(tex_logs, 1.3))
		node.add_child(sp)
		_make_shadow(node, 1.2)
		var fx := Node2D.new()
		fx.position = Vector2(0, -14)
		var glow := Sprite2D.new()
		glow.texture = tex_fog
		var gm := CanvasItemMaterial.new()
		gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = gm
		glow.scale = Vector2(1.5, 1.0)
		glow.modulate = Color(1.0, 0.55, 0.2, 0.30)
		fx.add_child(glow)
		var fl1 := Polygon2D.new()
		fl1.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(0, -22), Vector2(6, 0)])
		fl1.color = Color(1.0, 0.55, 0.15, 0.85)
		fx.add_child(fl1)
		var fl2 := Polygon2D.new()
		fl2.polygon = PackedVector2Array([Vector2(-3.5, 0), Vector2(0, -14), Vector2(3.5, 0)])
		fl2.color = Color(1.0, 0.85, 0.35, 0.9)
		fx.add_child(fl2)
		node.add_child(fx)
		campfire_fx.append(fx)
	home_actors.add_child(node)
	placed_objects[c] = {"kind": kind, "node": node}

func _refresh_overlay() -> void:
	if not create_mode:
		return
	if create_tab == "land":
		overlay.cells = compute_candidates()
		overlay.tint = Color(0.55, 1.0, 0.55, 0.30)
		overlay.tint_line = Color(0.55, 1.0, 0.55, 0.85)
	elif create_tab == "raise":
		overlay.cells = compute_raise_candidates()
		overlay.tint = Color(1.0, 0.72, 0.30, 0.30)
		overlay.tint_line = Color(1.0, 0.72, 0.30, 0.85)
	else:
		overlay.cells = compute_place_candidates()
		overlay.tint = Color(0.40, 0.75, 1.0, 0.30)
		overlay.tint_line = Color(0.40, 0.75, 1.0, 0.85)
	overlay.queue_redraw()

func set_create_tab(t: String) -> void:
	create_tab = t
	if create_mode:
		_refresh_overlay()
	_refresh_create_ui()

func set_create_mode(on: bool) -> void:
	if current_world != "home":
		on = false
	create_mode = on
	overlay.visible = on
	if on:
		_refresh_overlay()
		has_move_target = false
	_refresh_create_ui()
	_update_hud()

func try_create_at(c: Vector2i) -> bool:
	if not create_mode or current_world != "home":
		return false
	if home_cells.has(c):
		return false
	if not compute_candidates().has(c):
		return false
	var used := _pay_energy(CREATE_COST)
	if used < 0:
		play_sfx("error")
		_toast("能量不足（需要 %d，晶核可折抵）" % CREATE_COST)
		return false
	_add_created_tile(c)
	play_sfx("create")
	_toast("创造了新地块（-5 能量）" + (" · 晶核折抵 %d 枚" % used if used > 0 else ""))
	_refresh_overlay()
	_update_hud()
	save_game()
	return true

func _add_created_tile(c: Vector2i) -> void:
	home_cells[c] = GRASS
	if not created_cells.has(c):
		created_cells.append(c)
	var node := Node2D.new()
	node.position = _iso_center(c) + Vector2(0, 2)
	if not home_cells.has(c + Vector2i(1, 0)):
		var fse := Sprite2D.new()
		fse.texture = tex_face_se
		fse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fse.centered = false
		fse.position = Vector2(-32, -24)
		node.add_child(fse)
	if not home_cells.has(c + Vector2i(0, 1)):
		var fsw := Sprite2D.new()
		fsw.texture = tex_face_sw
		fsw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fsw.centered = false
		fsw.position = Vector2(-32, -24)
		node.add_child(fsw)
	var sp := Sprite2D.new()
	sp.texture = tex_grass_tiles[_hash2(c.x, c.y) % tex_grass_tiles.size()]
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(sp)
	home_actors.add_child(node)
	tile_nodes[c] = node

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if absorb_panel != null and absorb_panel.visible:
			if k == KEY_1:
				_do_absorb("might")
			elif k == KEY_2:
				_do_absorb("dex")
			elif k == KEY_3:
				_do_absorb("per")
			elif k == KEY_ESCAPE or k == KEY_R:
				absorb_panel.visible = false
			return
		if home_panel != null and home_panel.visible:
			if k == KEY_ESCAPE or k == KEY_H:
				home_panel.visible = false
			return
		if k == KEY_E:
			try_gather()
		elif k == KEY_C:
			set_create_mode(not create_mode)
		elif k == KEY_H:
			_open_home_panel("overview")
		elif k == KEY_R:
			_open_absorb()
		elif k == KEY_TAB and create_mode:
			var tabs := ["land", "raise", "place"]
			set_create_tab(tabs[(tabs.find(create_tab) + 1) % 3])
		elif k == KEY_Q and create_mode and create_tab == "place":
			var pkeys := PLACE_ITEMS.keys()
			place_sel = pkeys[(pkeys.find(place_sel) + 1) % pkeys.size()]
			_refresh_palette()
		elif k == KEY_ESCAPE and create_mode:
			set_create_mode(false)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if home_panel != null and home_panel.visible:
			return
		if absorb_panel != null and absorb_panel.visible:
			return
		var mp := get_global_mouse_position()
		if create_mode and current_world == "home":
			var c := pos_to_cell(mp)
			if create_tab == "land":
				try_create_at(c)
			elif create_tab == "raise":
				try_raise_at(c)
			else:
				try_place_at(c)
		elif not falling:
			move_target = mp
			has_move_target = true

func save_game() -> void:
	if test_mode:
		return
	save_game_to(SAVE_PATH)

func save_game_to(path: String) -> void:
	var created: Array = []
	for c in created_cells:
		created.append([c.x, c.y])
	var heights: Array = []
	for c in home_heights:
		heights.append([c.x, c.y, int(home_heights[c])])
	var placed: Array = []
	for c in placed_objects:
		placed.append([c.x, c.y, String(placed_objects[c]["kind"])])
	var data := {
		"energy": energy, "wood": wood, "stone": stone,
		"created": created, "world": current_world,
		"cores": cores, "absorbed": absorbed_total,
		"stats": [stat_might, stat_dex, stat_per],
		"heights": heights, "placed": placed,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func load_game() -> void:
	load_game_from(SAVE_PATH)

func load_game_from(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	energy = int(data.get("energy", 0))
	wood = int(data.get("wood", 0))
	stone = int(data.get("stone", 0))
	cores = int(data.get("cores", 0))
	absorbed_total = int(data.get("absorbed", 0))
	var st: Array = data.get("stats", [0, 0, 0])
	if st.size() >= 3:
		stat_might = int(st[0])
		stat_dex = int(st[1])
		stat_per = int(st[2])
	for pair in data.get("created", []):
		var c := Vector2i(int(pair[0]), int(pair[1]))
		if not home_cells.has(c):
			_add_created_tile(c)
	# 高度：先写字典并抬升附着物，再统一重建高度节点
	var hlist: Array = data.get("heights", [])
	for trip in hlist:
		var hc := Vector2i(int(trip[0]), int(trip[1]))
		if home_cells.get(hc, -1) == GRASS:
			home_heights[hc] = clampi(int(trip[2]), 1, 2)
	for hc in home_heights:
		_lift_attached(hc, float(int(home_heights[hc])) * LIFT)
		if tile_nodes.has(hc):
			(tile_nodes[hc] as Node).queue_free()
			tile_nodes.erase(hc)
	for hc in home_heights:
		_refresh_height_cell(hc)
		var b1: Vector2i = hc - Vector2i(1, 0)
		if get_height(b1) > 0:
			_refresh_height_cell(b1)
		var b2: Vector2i = hc - Vector2i(0, 1)
		if get_height(b2) > 0:
			_refresh_height_cell(b2)
	for trip in data.get("placed", []):
		var pc := Vector2i(int(trip[0]), int(trip[1]))
		var kind := String(trip[2])
		if PLACE_ITEMS.has(kind) and not placed_objects.has(pc) and home_cells.get(pc, -1) == GRASS:
			_add_placed(pc, kind)
	island_level = level_for_dev(development())
	var w := String(data.get("world", "home"))
	if w != current_world and (w == "home" or w == "other"):
		switch_world(w)
	_update_hud()

# ---------------- UI test (real window run, scripted) ----------------
func _stage(name: String) -> void:
	var f := FileAccess.open(evidence_dir + "/" + name, FileAccess.WRITE)
	if f:
		f.store_string("ok")
		f.close()

func _save_shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(evidence_dir + "/" + file_name)

func _run_ui_test() -> void:
	await get_tree().create_timer(2.2).timeout
	# 家园近景：跟随镜头（玩家站在林间出生点）
	cam_override = true
	camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	camera.global_position = player.global_position + Vector2(0, -30)
	await get_tree().create_timer(0.4).timeout
	await _save_shot("shot1_home.png")
	_stage("stage_home.txt")
	# 家园中景：镜头对准第一个水塘，略拉远看树群与水面
	var pond: Variant = null
	for c in home_cells.keys():
		if home_cells[c] == WATER:
			pond = c
			break
	if pond != null:
		camera.global_position = cell_to_pos(pond)
		camera.zoom = Vector2(0.8, 0.8)
		await get_tree().create_timer(0.4).timeout
		await _save_shot("shot1b_home_mid.png")
		_stage("stage_home_mid.txt")
	camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	# ---- P1.6：抬升 2 级/1 级高地 + 家园面板 ----
	energy = 60
	set_create_mode(true)
	set_create_tab("raise")
	var rc1: Variant = null
	var rc2: Variant = null
	for d in [Vector2i(2, 0), Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 0), Vector2i(2, -1), Vector2i(4, 1)]:
		var cc: Vector2i = home_spawn_cell + d
		if home_cells.get(cc, -1) == GRASS and not home_objects.has(cc) and cc != CORE_CELL:
			if rc1 == null:
				rc1 = cc
			elif rc2 == null:
				rc2 = cc
		if rc1 != null and rc2 != null:
			break
	if rc1 != null:
		try_raise_at(rc1)
		try_raise_at(rc1)
	if rc2 != null:
		try_raise_at(rc2)
	if rc1 != null:
		player.global_position = cell_to_pos(rc1)
		player_lift = 0.0
		await get_tree().create_timer(0.6).timeout
		set_create_mode(false)
		camera.global_position = player.global_position + Vector2(0, -30)
		camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
		await get_tree().create_timer(0.4).timeout
		await _save_shot("shot4_heights.png")
		_stage("stage_heights.txt")
	_open_home_panel("overview")
	await get_tree().create_timer(0.5).timeout
	await _save_shot("shot5_panel.png")
	_stage("stage_panel.txt")
	home_panel.visible = false
	set_create_mode(false)
	energy = 0
	cores = 0
	player.global_position = cell_to_pos(home_spawn_cell)
	# step off the west edge -> fall to otherworld
	player.global_position = Vector2(-30, home_spawn_cell.y * CELL + 24)
	await get_tree().create_timer(0.3).timeout
	var waited := 0.0
	while current_world != "other" and waited < 5.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	await get_tree().create_timer(0.8).timeout
	# 异世界近景：跟随镜头
	camera.global_position = player.global_position + Vector2(0, -30)
	camera.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	await get_tree().create_timer(0.4).timeout
	await _save_shot("shot2_other.png")
	_stage("stage_other.txt")
	cam_override = false
	# gather two crystals for energy
	for i in 2:
		if other_crystals.is_empty():
			break
		var c: Vector2i = other_crystals.keys()[0]
		player.global_position = cell_to_pos(c) + Vector2(52, 0)
		await get_tree().create_timer(0.25).timeout
		try_gather()
	await get_tree().create_timer(0.3).timeout
	enter_portal()
	waited = 0.0
	while current_world != "home" and waited < 5.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	await get_tree().create_timer(0.6).timeout
	# create one tile
	set_create_mode(true)
	var cands := compute_candidates()
	var made := false
	var made_cell: Variant = null
	if not cands.is_empty():
		# 选最南侧的候选格做创造特写（能同时拍到新地块与两侧崖壁）
		var best: Variant = cands[0]
		for cd in cands:
			if cd.x + cd.y > best.x + best.y:
				best = cd
		made = try_create_at(best)
		made_cell = best
	set_create_mode(false)
	# 创造特写：镜头对准新地块，玩家站在相邻陆地上
	if made and made_cell != null:
		cam_override = true
		camera.global_position = cell_to_pos(made_cell) + Vector2(0, 90)
		camera.zoom = Vector2(1.1, 1.1)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = made_cell + d
			if home_cells.has(nb) and nb != made_cell:
				player.global_position = cell_to_pos(nb)
				break
		await get_tree().create_timer(0.4).timeout
		await _save_shot("shot3_create.png")
	_stage("stage_create.txt")
	var f := FileAccess.open(evidence_dir + "/ui_test_done.txt", FileAccess.WRITE)
	if f:
		f.store_string("world=%s energy=%d wood=%d stone=%d created=%d made=%s" % [current_world, energy, wood, stone, created_cells.size(), str(made)])
		f.close()
	get_tree().quit()
