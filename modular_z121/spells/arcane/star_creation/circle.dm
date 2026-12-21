/// 银匕按类型收录四级符文。这个法阵有独立会话，不进入普通仪式的配方池。
/proc/can_weave_stars(mob/living/carbon/human/user, level = SKILL_LEVEL_JOURNEYMAN)
	if(QDELETED(user) || !isarcyne(user) || !user.client || user.incapacitated() || user.stat != CONSCIOUS || !isturf(user.loc))
		return FALSE
	if(user.get_skill_level(/datum/skill/magic/arcane) < level || !user.can_speak_vocal() || (user.client.prefs?.muted & MUTE_IC))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_SPELLBLOCK) || HAS_TRAIT(user, TRAIT_SPELLCOCKBLOCK) || HAS_TRAIT(user, TRAIT_SPELL_VAMPIRE_BLOCK) || HAS_TRAIT(user, TRAIT_CURSE_NOC))
		return FALSE
	return !HAS_TRAIT(user, TRAIT_ANTIMAGIC) && !user.has_status_effect(/datum/status_effect/debuff/cast_disrupted) && !is_riding_flying_broom(user)

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation
	name = "造星大阵"
	desc = "三位法师在此为天穹添上一颗星。站到阵心或左右相距两格的星位上，空手触碰正北一格的印记。空手右击印记可用五秒擦去整座法阵。"
	icon = 'icons/mob/screen_gen.dmi'
	icon_state = "blank"
	can_be_scribed = TRUE
	mergeable_decal = FALSE
	runesize = 3
	tier = 4
	req_invokers = 3
	erase_time = 5 SECONDS
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	var/obj/effect/star_plate/plate
	var/list/seals = list()
	var/list/casters = list(null, null, null)
	var/list/roles = list("左辅", "主持", "右辅")
	var/datum/star_rite/rite
	// 章、相对于阵心的坐标、祭位和配方。检查、起阵和扣料共用同一份表。
	var/static/list/offerings = list(
		list(1, -2, 3, "西北 · 炼狱", list(/obj/item/magic/infernal/core = 1, /obj/item/magic/infernal/flame = 1)),
		list(1, 0, 3, "正北 · 仙灵", list(/obj/item/magic/fae/core = 1, /obj/item/magic/fae/essence = 1)),
		list(1, 2, 3, "东北 · 元素", list(/obj/item/magic/elemental/fragment = 1, /obj/item/magic/elemental/relic = 1)),
		list(1, 0, 2, "北二 · 织结", list(/obj/item/magic/melded/t3 = 2, /obj/item/magic/melded/t4 = 2)),
		list(2, 0, -3, "正南 · 虚空", list(/obj/item/magic/voidstone = 1)),
		list(2, -2, -2, "西南 · 星骨", list(/obj/item/ingot/copper = 1, /obj/item/ingot/iron = 1, /obj/item/ingot/silver = 1, /obj/item/ingot/gold = 1, /obj/item/ingot/blacksteel = 1)),
		list(3, 0, -3, "正南 · 星核", list(/obj/item/magic/melded/t5 = 3)),
		list(3, 2, -2, "东南 · 星光", list(/obj/item/roguegem/ruby = 1, /obj/item/roguegem/green = 1, /obj/item/roguegem/yellow = 1, /obj/item/roguegem/violet = 1, /obj/item/roguegem/diamond = 1)),
	)

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/Initialize(mapload, set_keyword)
	. = ..()
	if(GLOB.created_star_name)
		visible_message(span_warning("天穹已有一颗凡人之星，阵纹不再回应。"))
		return INITIALIZE_HINT_QDEL
	if(!valid_site())
		return INITIALIZE_HINT_QDEL
	plate = new(loc)
	for(var/i in 1 to 3)
		var/obj/effect/star_seal/seal = new(get_offset_target_turf(src, 2 * (i - 2), 1), src, i)
		seals += seal
	visible_message(span_notice("七重星环刻入大地。查看印记可知造星所需的材料和阵位。"))

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/valid_site(mob/user)
	var/problem = site_problem()
	if(!problem)
		return TRUE
	var/message = span_warning("造星需要七格见方的露天空地。[problem]")
	if(user)
		to_chat(user, message)
	else
		visible_message(message)
	return FALSE

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/site_position(atom/target)
	var/dx = target.x - x
	var/dy = target.y - y
	var/position = "阵心"
	if(dx)
		position += "往[dx > 0 ? "东" : "西"][abs(dx)]格"
	if(dy)
		position += "[dx ? "再" : ""]往[dy > 0 ? "北" : "南"][abs(dy)]格"
	return position

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/obstacle_problem(obj/obstacle)
	// 不让绘阵暴露隐藏物或陷阱的位置。
	if(!obstacle.icon || obstacle.invisibility || obstacle.alpha < 255 || istype(obstacle, /obj/structure/trap) || !(obstacle in view(6, src)))
		return "阵地受阻，请另选一片空地。"
	if(istype(obstacle, /obj/effect/decal/cleanable/roguerune) || istype(obstacle, /obj/structure/ritualcircle))
		return "[site_position(obstacle)]的法阵与阵纹重叠。"
	var/label = obstacle.building_label_display("name", obstacle.name) || "障碍物"
	return "[site_position(obstacle)]有「[html_encode(label)]」挡住了阵纹。"

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/site_problem()
	if(!isturf(loc))
		return "请将阵心刻在地面上。"
	if(x <= 3 || y <= 3 || x > world.maxx - 3 || y > world.maxy - 3)
		return "阵心离地图边缘太近。"
	for(var/turf/tile in range(3, src))
		if(islava(tile))
			return "[site_position(tile)]有熔岩。"
		if(!isfloorturf(tile) || tile.density)
			return "[site_position(tile)]的地形无法刻画阵纹。"
		if(!tile.can_see_sky())
			return "[site_position(tile)]看不见天空。"
		if(tile.is_transition_turf())
			return "[site_position(tile)]位于地图交界处。"
		for(var/obj/obstacle in tile)
			if(obstacle.density || istype(obstacle, /obj/structure))
				return obstacle_problem(obstacle)
	for(var/obj/effect/decal/cleanable/roguerune/other in range(6, src))
		if(other != src && !QDELETED(other) && get_dist(other, src) <= runesize + other.runesize)
			return obstacle_problem(other)
	for(var/obj/structure/ritualcircle/other in range(4, src))
		return obstacle_problem(other)
	return null

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/Destroy()
	if(rite)
		rite.interrupt()
	rite = null
	QDEL_LIST(seals)
	QDEL_NULL(plate)
	casters = null
	return ..()

/// 只认各自星位上的散件。保存物品引用，后面的章节不能用别的材料顶替。
/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/inventory(list/chapters, list/lines)
	var/complete = TRUE
	for(var/list/row as anything in offerings)
		var/turf/tile = get_offset_target_turf(src, row[2], row[3])
		var/list/cost = row[5]
		var/list/manifest = chapters?[row[1]]
		var/list/detail = list()
		for(var/obj/item/material as anything in cost)
			var/remaining = cost[material]
			for(var/obj/item/piece in tile)
				if(QDELETED(piece) || piece.type != material)
					continue
				if(manifest)
					manifest[piece] = tile
				if(!--remaining)
					break
			if(remaining)
				complete = FALSE
			if(lines)
				var/label = "[initial(material.name)]×[cost[material]]"
				if(rite && row[1] <= rite.chapter)
					detail += "[label]（已投入）"
				else
					detail += remaining ? span_warning("[label]（缺[remaining]）") : span_notice("[label]（齐）")
		if(lines)
			lines += "第[row[1]]章 · [row[4]]（东[row[2]]，北[row[3]]）　[jointext(detail, "、")]"
	return complete

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/examine(mob/user)
	. = ..()
	. += span_notice("以阵心为原点，向西或向南为负数。请将祭品直接放在对应圆印上。")
	inventory(null, .)
	var/list/names = list()
	var/present = 0
	for(var/i in 1 to 3)
		var/mob/living/person = casters[i]
		if(!QDELETED(person))
			present++
		names += "[roles[i]]（奥术[i == 2 ? 6 : 3]级）[QDELETED(person) ? "空缺" : person.name]"
	. += "守阵人数 [present]/3　[jointext(names, "　")]"
	. += "三人确认后，由主持者再触印起阵。左辅在第20～30秒、右辅在第50～60秒、主持在第74～84秒空手再触本位的印记。"
	. += span_warning("第0、30、60秒依次耗尽各章祭品。法师离位、失能、失声、遭到施法打断、未及时应答、祭品被动过或阵纹被擦去都会失败。阵内所有人将按当前章节承受25、45或70点灼伤，并倒地2、4或6秒。")
	if(rite)
		. += "仪式已进行[round((world.time - rite.started) / 10)]秒。"
	else if(GLOB.created_star_name)
		. += "天穹已有「[GLOB.created_star_name]」。"

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/eligible(mob/living/carbon/human/user, slot)
	return can_weave_stars(user, slot == 2 ? SKILL_LEVEL_LEGENDARY : SKILL_LEVEL_JOURNEYMAN) && user.loc == get_offset_target_turf(src, 2 * (slot - 2), 0)

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/attack_hand(mob/living/user)
	touch(user, 2)
	return TRUE

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/can_start_rite(mob/user)
	if(GLOB.created_star_name)
		to_chat(user, span_warning("凡人之星已经诞生。"))
		return FALSE
	if(GLOB.star_rite)
		to_chat(user, span_warning("远处已有法师在造星。"))
		return FALSE
	if(GLOB.star_retry_time > world.time)
		to_chat(user, span_warning("星海尚未平息，仍需等待[CEILING((GLOB.star_retry_time - world.time) / 10, 1)]秒。"))
		return FALSE
	return TRUE

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/touch(mob/living/carbon/human/user, slot)
	if(!eligible(user, slot) || user.get_active_held_item())
		to_chat(user, span_warning("请站到印记正南一格的星位上，空出手并保持施法能力。[roles[slot]]需要至少[slot == 2 ? 6 : 3]级奥术。"))
		return
	if(rite)
		rite.respond(user, slot)
		return
	if(!can_start_rite(user))
		return
	if(casters[slot] != user)
		if(casters[slot])
			to_chat(user, span_warning("这一星位已有人守候。"))
			return
		if(tgui_alert(user, "以[roles[slot]]身份参与造星？须守住星位、按时触印。失败会灼伤并击倒阵内所有人。", "天穹补遗", list("守阵", "取消")) != "守阵")
			return
		if(QDELETED(src) || rite || !eligible(user, slot) || casters[slot] || (user in casters))
			return
		casters[slot] = user
		RegisterSignal(user, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MIND_TRANSFER), PROC_REF(lose_caster))
		var/obj/effect/star_seal/seal = seals[slot]
		seal.color = "#8cf2ff"
		visible_message(span_notice("[user]守住了[roles[slot]]的星位。人手齐备后，主持者再触中央印记即可起阵。"))
		return

	if(slot != 2)
		to_chat(user, span_notice("我已守住星位。移步可以退出，起阵后离开将引发反噬。"))
		return
	if(!ready(user))
		return
	var/star_name = tgui_input_text(user, "为即将升起的星辰命名。确认后立即消耗第一章祭品，仪式不可暂停。", "天穹补遗", max_length = 16, timeout = 45 SECONDS)
	if(QDELETED(src) || !star_name || !length(trim(star_name)) || casters[2] != user || !ready(user))
		return
	var/list/chapters = list(list(), list(), list())
	if(!inventory(chapters))
		return
	// 直到全局占用完成为止不再让出执行权。
	rite = new
	GLOB.star_rite = rite
	rite.begin(src, trim(star_name), chapters)

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/ready(mob/user)
	if(rite || !can_start_rite(user))
		return FALSE
	for(var/i in 1 to 3)
		if(!eligible(casters[i], i))
			to_chat(user, span_warning("[roles[i]]尚未就位，或暂时不能施法。"))
			return FALSE
	if(!valid_site(user))
		return FALSE
	if(!inventory())
		to_chat(user, span_warning("祭品不全。查看印记可核对每一处祭位。"))
		return FALSE
	return TRUE

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/lose_caster(mob/source)
	SIGNAL_HANDLER
	var/slot = casters.Find(source)
	if(!slot)
		return
	UnregisterSignal(source, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MIND_TRANSFER))
	casters[slot] = null
	var/obj/effect/star_seal/seal = seals[slot]
	seal.color = initial(seal.color)
	if(rite)
		rite.interrupt()
	else
		visible_message(span_warning("[roles[slot]]的星位熄灭了。"))

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/attack_right(mob/living/user)
	erase(user, src)

/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/proc/erase(mob/living/user, atom/target)
	if(!isliving(user) || user.incapacitated() || user.get_active_held_item() || !user.Adjacent(target))
		return
	var/speed = user.do_after_coefficent()
	if(speed <= 0)
		return
	user.visible_message(span_warning("[user]开始擦除造星大阵的纹路！"), span_warning("五秒后，整座法阵将被擦去。"))
	if(do_after(user, erase_time / speed, target = target) && !QDELETED(src) && !QDELETED(target) && !user.get_active_held_item() && user.Adjacent(target))
		qdel(src)

/obj/effect/star_seal
	name = "应星印"
	desc = "站在印记正南一格，空手触碰以守阵或应答。"
	icon = STAR_ICON
	icon_state = "seat"
	color = "#e0ba79"
	anchored = TRUE
	layer = SIGIL_LAYER
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	var/obj/effect/decal/cleanable/roguerune/arcyne/star_creation/circle
	var/slot

/obj/effect/star_seal/Initialize(mapload, obj/effect/decal/cleanable/roguerune/arcyne/star_creation/center, index)
	. = ..()
	circle = center
	slot = index
	name = "[center.roles[index]] · 应星印"

/obj/effect/star_seal/examine(mob/user)
	. = ..()
	if(circle)
		. += circle.examine(user)

/obj/effect/star_seal/attack_hand(mob/living/user)
	circle?.touch(user, slot)
	return TRUE

/obj/effect/star_seal/attack_right(mob/living/user)
	circle?.erase(user, src)

/obj/effect/star_seal/Destroy()
	if(!QDELETED(circle))
		qdel(circle)
	circle = null
	return ..()
