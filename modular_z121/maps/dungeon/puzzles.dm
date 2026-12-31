// 每个实例只绑定本次模板范围内的机关。上下层的同号部件组成一对。
/obj/effect/z121_tomb_controller/puzzle
	var/pair_count = 3
	var/list/clues
	var/list/controls
	var/obj/structure/z121_tomb_gate/gate
	var/solved = FALSE

/obj/effect/z121_tomb_controller/puzzle/bind_room(list/room_tiles)
	if(controls)
		return FALSE
	clues = new/list(pair_count)
	controls = new/list(pair_count)
	for(var/turf/tile as anything in room_tiles)
		for(var/obj/structure/z121_tomb_gate/door in tile)
			if(gate)
				return FALSE
			gate = door
		for(var/obj/structure/z121_tomb_piece/piece in tile)
			var/list/row = piece.is_clue ? clues : controls
			var/index = piece.puzzle_slot
			if(index < 1 || index > pair_count || row[index] || piece.puzzle)
				return FALSE
			row[index] = piece
	if(!gate || (null in clues) || (null in controls))
		return FALSE
	prepare_puzzle()
	for(var/obj/structure/z121_tomb_piece/piece as anything in controls)
		piece.puzzle = src
	return TRUE

/obj/effect/z121_tomb_controller/puzzle/Destroy()
	for(var/obj/structure/z121_tomb_piece/piece in controls)
		piece.puzzle = null
	controls = null
	clues = null
	gate = null
	return ..()

/obj/effect/z121_tomb_controller/puzzle/proc/prepare_puzzle()
	return

/obj/effect/z121_tomb_controller/puzzle/proc/touch_piece(obj/structure/z121_tomb_piece/piece)
	return

// 棺盖和灯阵均可逐格修改，保留其他人的操作。
/obj/effect/z121_tomb_controller/puzzle/proc/check_pairs()
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/clue = clues[i]
		var/obj/structure/z121_tomb_piece/control = controls[i]
		if(clue.setting != control.setting)
			return
	open_gate()

/obj/effect/z121_tomb_controller/puzzle/proc/open_gate()
	if(solved || QDELETED(gate))
		return
	solved = TRUE
	gate.density = FALSE
	gate.icon_state = "barsopen"
	gate.desc = "铁栅深深缩入石槽。墓室的机关已停转。"
	playsound(gate, 'sound/foley/doors/ironopen.ogg', 80, FALSE)
	gate.visible_message(span_notice("石槽里传来一阵摩擦声，随葬室的铁栅缓缓升起。"))

/obj/structure/z121_tomb_gate
	name = "随葬室的铁栅"
	desc = "栅上没有锁眼。几条铜线从石槽伸入墓室的地砖下。"
	icon = 'icons/roguetown/misc/doors.dmi'
	icon_state = "bars"
	layer = ABOVE_MOB_LAYER
	density = TRUE
	move_resist = INFINITY
	resistance_flags = INDESTRUCTIBLE | UNACIDABLE

/obj/structure/z121_tomb_piece
	name = "墓室机关"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "pillar"
	density = TRUE
	move_resist = INFINITY
	resistance_flags = INDESTRUCTIBLE | UNACIDABLE
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND | INTERACT_ATOM_REQUIRES_DEXTERITY
	var/obj/effect/z121_tomb_controller/puzzle/puzzle
	var/puzzle_slot
	var/is_clue = FALSE
	var/setting = 0

/obj/structure/z121_tomb_piece/clue
	is_clue = TRUE

/obj/structure/z121_tomb_piece/Destroy()
	puzzle = null
	return ..()

/obj/structure/z121_tomb_piece/examine(mob/user)
	. = ..()
	if(puzzle?.solved)
		. += span_notice("机关已停转，随葬室的铁栅已经升起。")

/obj/structure/z121_tomb_piece/interact(mob/user)
	if(!isliving(user) || user.z != z || !user.Adjacent(src) || user.get_active_held_item())
		return FALSE
	if(is_clue)
		to_chat(user, span_notice(desc))
		return TRUE
	if(QDELETED(puzzle) || puzzle.solved || QDELETED(puzzle.gate))
		to_chat(user, span_notice("机关纹丝不动。"))
		return TRUE
	puzzle.touch_piece(src)
	if(puzzle.solved)
		var/direction = get_precise_direction_between(src, puzzle.gate)
		var/hint = direction ? "[get_direction_display(direction)]的" : ""
		visible_message(span_notice("机关应声扣合。[hint]随葬室开了！"))
	return TRUE

/obj/structure/z121_tomb_piece/proc/show_emblem(emblem_icon, emblem_state)
	cut_overlays()
	var/mutable_appearance/emblem = mutable_appearance(emblem_icon, emblem_state)
	emblem.transform = matrix().Scale(0.65)
	add_overlay(emblem)

// 守墓人的誓词
/obj/effect/z121_tomb_controller/puzzle/oath
	var/recited = 0

/obj/effect/z121_tomb_controller/puzzle/oath/prepare_puzzle()
	var/list/order = shuffle(list(1, 2, 3))
	var/list/symbols = list("颅骨", "密林", "王冠")
	var/list/vows = list("我为无名的枯骨守夜。", "我守住林间的小径。", "我不受君王的封赏。")
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/mural = clues[i]
		mural.setting = order[i]
		mural.icon = 'icons/roguetown/misc/decoration.dmi'
		mural.icon_state = "painting_[mural.setting]"
		mural.name = "守墓人的誓词·第[i]幅"
		mural.desc = "壁画上绘着[symbols[mural.setting]]。「[vows[mural.setting]]」按壁画自西向东的顺序，依次触碰楼下的石碑。"
		var/obj/structure/z121_tomb_piece/stone = controls[i]
		stone.name = "[symbols[i]]石碑"
		stone.desc = "碑上刻着[symbols[i]]。上层画廊藏着守墓人的誓词，空手依次轻触对应的石碑。"
		stone.show_emblem(mural.icon, "painting_[i]")

/obj/effect/z121_tomb_controller/puzzle/oath/touch_piece(obj/structure/z121_tomb_piece/piece)
	var/obj/structure/z121_tomb_piece/mural = clues[recited + 1]
	if(piece.puzzle_slot != mural.setting)
		recited = 0
		for(var/obj/structure/z121_tomb_piece/stone as anything in controls)
			stone.set_light(0)
			stone.color = null
		piece.visible_message(span_warning("誓词中断了。三座石碑重归沉寂，须从第一幅壁画重新开始。"))
		playsound(piece, 'sound/foley/stone_scrape.ogg', 40, FALSE)
		return
	recited++
	piece.color = "#ffda83"
	piece.set_light(3, 1, 1, l_color = "#ffc45e")
	piece.visible_message(span_notice("[piece.name]泛起金光。石室里响起第[recited]声钟鸣。"))
	playsound(piece, 'sound/misc/handbell.ogg', 40, FALSE)
	if(recited == pair_count)
		open_gate()

// 无名者骨堂
/obj/effect/z121_tomb_controller/puzzle/ossuary
	var/list/crests = list("雄鹰", "麋鹿", "蜘蛛")
	var/list/crest_icons = list("signeagle", "signelk", "signspider")

/obj/effect/z121_tomb_controller/puzzle/ossuary/prepare_puzzle()
	var/list/order = shuffle(list(1, 2, 3))
	var/list/relics = list("断剑", "残琴", "破盾")
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/crest = clues[i]
		crest.setting = order[i]
		crest.icon = 'icons/roguetown/misc/signs.dmi'
		crest.icon_state = crest_icons[crest.setting]
		crest.name = "[relics[i]]墓徽"
		crest.desc = "逝者的名字已被刮去。[relics[i]]旁刻着[crests[crest.setting]]。楼下同样刻有[relics[i]]的棺盖也该配上这枚墓徽。"
		var/obj/structure/z121_tomb_piece/lid = controls[i]
		lid.icon_state = "casket"
		lid.name = "[relics[i]]棺盖"
		lid.desc = "徽盘空白。循梯上楼查找[relics[i]]墓徽，空手转动徽盘，让三位无名者各归其位。"

/obj/effect/z121_tomb_controller/puzzle/ossuary/touch_piece(obj/structure/z121_tomb_piece/piece)
	piece.setting = (piece.setting % length(crests)) + 1
	piece.show_emblem('icons/roguetown/misc/signs.dmi', crest_icons[piece.setting])
	piece.desc = "徽盘指向[crests[piece.setting]]。空手可继续转动，与楼上同名的墓徽配对。"
	piece.visible_message(span_notice("[piece.name]的徽盘咔哒一转，露出[crests[piece.setting]]的纹样。"))
	playsound(piece, 'sound/foley/lever.ogg', 30, FALSE)
	check_pairs()

// 熄灯礼拜堂
/obj/effect/z121_tomb_controller/puzzle/chapel
	pair_count = 6

/obj/effect/z121_tomb_controller/puzzle/chapel/prepare_puzzle()
	var/list/pattern = shuffle(list(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE))
	var/list/positions = list("西北", "正北", "东北", "西南", "正南", "东南")
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/guide = clues[i]
		guide.name = "[positions[i]]引魂灯"
		guide.set_flame(pattern[i])
		var/obj/structure/z121_tomb_piece/lamp = controls[i]
		lamp.name = "[positions[i]]祈愿灯"
		lamp.set_flame(FALSE)

/obj/structure/z121_tomb_piece/proc/set_flame(lit)
	setting = lit
	icon = 'icons/roguetown/misc/tallstructure.dmi'
	icon_state = "slamp[lit]"
	set_light(lit ? 3 : 0, 0.6, 1, l_color = "#58dd90")
	desc = "[name]此刻[lit ? "亮着" : "熄着"]。[is_clue ? "灯芯封在琉璃里。楼下的祈愿灯须与此处逐盏明灭相同。" : "空手轻触即可点亮或熄灭。照着楼上六盏引魂灯，还原整座灯阵。"]"

/obj/effect/z121_tomb_controller/puzzle/chapel/touch_piece(obj/structure/z121_tomb_piece/piece)
	piece.set_flame(!piece.setting)
	piece.visible_message(span_notice("[piece.name][piece.setting ? "燃起幽绿的火光" : "悄然熄灭"]。"))
	playsound(piece, 'sound/foley/lever.ogg', 30, FALSE)
	check_pairs()

// 地下水闸。每段有两个出口，只有连续接通的渠段会亮起。
/obj/effect/z121_tomb_controller/puzzle/sluice/prepare_puzzle()
	var/list/route = shuffle(list(TRUE, FALSE, pick(TRUE, FALSE)))
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/plan = clues[i]
		plan.setting = route[i]
		plan.name = "第[i]段水路图"
		plan.desc = "石渠自西向东分作三段。第[i]道闸须向[plan.setting ? "东" : "西"]分水。让三段水流汇入蓄水池，便可升起中央铁栅。"
		plan.show_emblem('icons/roguetown/misc/structure.dmi', "leverfloor[plan.setting]")
		var/obj/structure/z121_tomb_piece/lever = controls[i]
		lever.name = "第[i]道闸杆"
		set_lever(lever, FALSE)
	update_flow()

/obj/effect/z121_tomb_controller/puzzle/sluice/proc/set_lever(obj/structure/z121_tomb_piece/lever, eastward)
	lever.setting = eastward
	lever.icon_state = "leverfloor[eastward]"
	lever.desc = "闸杆朝[lever.setting ? "东" : "西"]。空手扳动可调转水流。循梯登上南边的栈道，那里刻着三段水路图。"

/obj/effect/z121_tomb_controller/puzzle/sluice/proc/update_flow()
	var/connected = 0
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/plan = clues[i]
		var/obj/structure/z121_tomb_piece/lever = controls[i]
		if(connected == i - 1 && lever.setting == plan.setting)
			connected++
			lever.set_light(2, 0.8, 1, l_color = "#64dafa")
		else
			lever.set_light(0)
	return connected

/obj/effect/z121_tomb_controller/puzzle/sluice/touch_piece(obj/structure/z121_tomb_piece/piece)
	set_lever(piece, !piece.setting)
	playsound(piece, 'sound/foley/lever.ogg', 30, FALSE)
	var/connected = update_flow()
	if(connected < pair_count)
		piece.visible_message(span_notice("[piece.name]转向[piece.setting ? "东" : "西"]，水流在第[connected + 1]道闸前打起了旋。"))
		return
	playsound(piece, 'sound/foley/water_land2.ogg', 45, FALSE)
	piece.visible_message(span_notice("三股水流灌满蓄水池，绞盘带着铁链缓缓转动。"))
	open_gate()

// 亡者天平。砝码固定在槽内，编号也是重量。只校验总重，允许同一题有多种解法。
/obj/effect/z121_tomb_controller/puzzle/balance
	pair_count = 4
	var/target_left = 0

/obj/effect/z121_tomb_controller/puzzle/balance/prepare_puzzle()
	// 四枚砝码总重十，目标排除全在同一侧的摆法。
	var/arrangement = rand(1, 14)
	for(var/i in 1 to pair_count)
		if(arrangement & (1 << (i - 1)))
			target_left += i
	var/difference = 2 * target_left - 10
	var/epitaph = difference ? "[difference > 0 ? "左" : "右"]盘须重[abs(difference)]两" : "两盘须等重"
	var/list/ingots = list("ingotcop", "ingotiron", "ingotsilv", "ingotgold")
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/stone = clues[i]
		stone.name = "司秤人的墓碑·第[i]块"
		stone.desc = "「亡者无名，惟以分量辨之。」第[i]枚砝码重[i]两。碑脚刻着遗愿：[epitaph]。"
		stone.show_emblem('icons/roguetown/items/ore.dmi', ingots[i])
		var/obj/structure/z121_tomb_piece/weight = controls[i]
		weight.show_emblem('icons/roguetown/items/ore.dmi', ingots[i])
		set_weight(weight, FALSE)

/obj/effect/z121_tomb_controller/puzzle/balance/proc/set_weight(obj/structure/z121_tomb_piece/weight, on_left)
	weight.setting = on_left
	weight.name = "[weight.puzzle_slot]两砝码（[on_left ? "左" : "右"]盘）"
	weight.desc = "砝码固定在滑槽内，空手轻推即可移到另一盘。楼上的墓碑记着司秤人的遗愿。"
	weight.pixel_x = on_left ? -5 : 5

/obj/effect/z121_tomb_controller/puzzle/balance/touch_piece(obj/structure/z121_tomb_piece/piece)
	set_weight(piece, !piece.setting)
	var/left_total = 0
	for(var/obj/structure/z121_tomb_piece/weight as anything in controls)
		if(weight.setting)
			left_total += weight.puzzle_slot
	playsound(piece, 'sound/foley/stone_scrape.ogg', 35, FALSE)
	piece.visible_message(span_notice("砝码滑入[piece.setting ? "左" : "右"]盘。秤针停下，左盘重[left_total]两，右盘重[10 - left_total]两。"))
	if(left_total == target_left)
		open_gate()

// 联动石盘。沿一排转动本盘和相邻盘，首尾不相接。
/obj/effect/z121_tomb_controller/puzzle/discs
	pair_count = 4
	var/static/list/motif_names = list("日轮", "弦月", "星涡")
	var/static/list/motif_icons = list("suntile", "moontile_bw", "masonicspiral")

/obj/effect/z121_tomb_controller/puzzle/discs/prepare_puzzle()
	for(var/i in 1 to pair_count)
		var/obj/structure/z121_tomb_piece/chart = clues[i]
		chart.setting = rand(1, 3)
		chart.name = "第[i]幅星纹"
		chart.desc = "第[i]盘应显出[motif_names[chart.setting]]。楼下石盘由北向南依次排列，转动一盘会带动紧邻的石盘。"
		chart.show_emblem('icons/turf/roguefloor.dmi', motif_icons[chart.setting])
		var/obj/structure/z121_tomb_piece/disc = controls[i]
		disc.setting = chart.setting
		disc.icon = 'icons/roguetown/misc/forge.dmi'
		disc.icon_state = "grindwheel"

	// 从目标逆转至少两组不同的石盘，玩家可按相反的步骤还原。
	var/list/order = shuffle(list(1, 2, 3, 4))
	var/turns = rand(2, pair_count)
	for(var/i in 1 to turns)
		turn_discs(order[i], pick(1, 2))
	update_discs()

/obj/effect/z121_tomb_controller/puzzle/discs/proc/turn_discs(center, steps)
	for(var/i in max(1, center - 1) to min(pair_count, center + 1))
		var/obj/structure/z121_tomb_piece/disc = controls[i]
		disc.setting = (disc.setting - 1 + steps) % 3 + 1

/obj/effect/z121_tomb_controller/puzzle/discs/proc/update_discs()
	var/list/pattern = list()
	for(var/obj/structure/z121_tomb_piece/disc as anything in controls)
		var/motif = motif_names[disc.setting]
		disc.name = "第[disc.puzzle_slot]座石盘（[motif]）"
		disc.desc = "空手转动会带动紧邻的石盘。日轮、弦月、星涡，周而复始。楼上四幅星纹记着各盘应有的图案。"
		disc.show_emblem('icons/turf/roguefloor.dmi', motif_icons[disc.setting])
		pattern += motif
	return jointext(pattern, "、")

/obj/effect/z121_tomb_controller/puzzle/discs/touch_piece(obj/structure/z121_tomb_piece/piece)
	turn_discs(piece.puzzle_slot, 1)
	var/pattern = update_discs()
	playsound(piece, 'sound/foley/stone_scrape.ogg', 45, FALSE)
	piece.visible_message(span_notice("石盘咬合转动，由北向南依次显出[pattern]。"))
	check_pairs()

// 机关房的奖箱只生成各自的随葬品，不再抽取通用宝箱内容。
/obj/structure/closet/crate/chest/z121_puzzle
	anchored = TRUE

/obj/structure/closet/crate/chest/z121_puzzle/sluice
	name = "守闸人的工具箱"

/obj/structure/closet/crate/chest/z121_puzzle/sluice/PopulateContents()
	..()
	new /obj/effect/spawner/lootdrop/roguetown/dungeon/medical(src)
	new /obj/effect/spawner/lootdrop/roguetown/dungeon/tools(src)

/obj/structure/closet/crate/chest/z121_puzzle/balance
	name = "司秤人的银匣"

/obj/structure/closet/crate/chest/z121_puzzle/balance/PopulateContents()
	..()
	new /obj/item/ingot/silver(src)

/obj/structure/closet/crate/chest/z121_puzzle/discs
	name = "观星者的宝箱"
	icon_state = "chest3"
	base_icon_state = "chest3"

/obj/structure/closet/crate/chest/z121_puzzle/discs/PopulateContents()
	..()
	var/prize_type = pick(/obj/item/ingot/gold, /obj/item/clothing/ring/ruby, /obj/item/clothing/ring/diamond)
	new prize_type(src)
