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
