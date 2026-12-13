/obj/item/celestial_orrery
	name = "天穹仪"
	desc = "一颗初生的星辰悬在五重金环之间。只要拨动其中一环，人间便要遵守它的星律。"
	icon = STAR_ICON
	icon_state = "orrery"
	w_class = WEIGHT_CLASS_SMALL
	possible_item_intents = list(/datum/intent/use)
	sellprice = 0
	var/star_name = "无名星"
	var/creator_names = "佚名"
	var/datum/star_sanctuary/sanctuary
	var/laws_ready_at = 0
	var/selected_law = 0
	var/datum/weakref/selected_mind
	var/datum/weakref/selected_sanctuary
	var/menu_epoch = 0
	var/choosing_law = FALSE
	var/invoking_law = FALSE
	var/static/list/star_laws = list(
		list("name" = "众生不朽", "glyph" = "ward", "sound" = 'modular_z121/spells/arcane/star_creation/sound/immortal.ogg',
			"detail" = "二十秒内，星域中的生灵免受伤害与死亡。离开星域便失去庇护。",
			"verse" = "在这颗星熄灭之前，死亡不得踏足此地。"),
		list("name" = "万法齐鸣", "glyph" = "resonance", "sound" = 'modular_z121/spells/arcane/star_creation/sound/chorus.ogg',
			"detail" = "三十秒内，每位施法者在星域中施展的前五次普通奥术立即恢复冷却，施法消耗照常支付。",
			"verse" = "让所有未曾说尽的咒语，再度响彻天地。"),
		list("name" = "群星坍缩", "glyph" = "darkstar", "sound" = 'modular_z121/spells/arcane/star_creation/sound/collapse.ogg',
			"detail" = "引力将周围生灵拉向暗星，五秒后重创并击倒星域中的生灵。中心三格伤害加倍，施术者也会被波及。",
			"verse" = "群星亦有其终焉。"),
		list("name" = "昨日重现", "glyph" = "rewind", "sound" = 'modular_z121/spells/arcane/star_creation/sound/yesterday.ogg',
			"detail" = "为星域中的活人留下星影。三十秒后，仍在域内者回到原位，恢复期间新增的伤势与失血。无法传送时原地恢复。期间死去的人可选择归返，施术者无法借此复生。",
			"verse" = "我曾见过一个，你们尚未倒下的世界。"),
		list("name" = "天外天", "glyph" = "gate",
			"detail" = "开辟一座持续十分钟的星界圣所，最多连接三处现实地点。触碰星门六秒即可穿行。增设和管理星门不消耗冷却。",
			"verse" = "既然人间容不下这片星空，那便另辟一方天地。"),
	)

/obj/item/celestial_orrery/Initialize(mapload, datum/star_rite/origin, creators)
	. = ..()
	// 只在终章发放一次。按类型重建或复制出的空壳不能再开一座圣所。
	if(!istype(origin) || origin != GLOB.star_rite || !origin.finished || origin.broken || origin.forged || !GLOB.created_star_name)
		return INITIALIZE_HINT_QDEL
	origin.forged = TRUE
	star_name = GLOB.created_star_name
	creator_names = creators

/obj/item/celestial_orrery/Destroy()
	if(!QDELETED(sanctuary))
		// 若星仪本身留在圣所中，等它从地块移除后再清场，避免地块回收递归删除星仪。
		sanctuary.closing = TRUE
		addtimer(CALLBACK(sanctuary, TYPE_PROC_REF(/datum/star_sanctuary, close)), 1, TIMER_UNIQUE)
		sanctuary = null
	return ..()

/obj/item/celestial_orrery/proc/law_status()
	if(world.time < laws_ready_at)
		return "星光仍在凝聚，距下次施展还需 [CEILING((laws_ready_at - world.time) / (1 SECONDS), 1)] 秒。"
	return "星光已满，可以施展星律。"

/obj/item/celestial_orrery/examine(mob/user)
	. = ..()
	. += span_notice("星名「[star_name]」　造星者 [creator_names]")
	. += "奥术达到三级且能施法者，手持激活后可点选七格内看得见的目标。前四道星律以目标为中心，覆盖周围七格。"
	for(var/list/law as anything in star_laws)
		. += "[icon2html(src, user?.client, law["glyph"])] <b>[law["name"]]</b>　[law["detail"]]"
	. += span_notice("五道星律共用天穹仪的一百八十秒冷却。[law_status()]")
	if(sanctuary?.closing)
		. += span_warning("圣所正在送回旅客和物品。")
	else if(sanctuary?.expires_at > world.time)
		. += span_notice("星界圣所还可维持[DisplayTimeText(sanctuary.expires_at - world.time, chinese = TRUE)]，已布设 [length(sanctuary.anchors)]/3 座星门。")

/obj/item/celestial_orrery/proc/clear_selection()
	menu_epoch++
	choosing_law = FALSE
	selected_law = 0
	selected_mind = null
	selected_sanctuary = null

/obj/item/celestial_orrery/dropped(mob/user, silent = FALSE)
	clear_selection()
	return ..()

/obj/item/celestial_orrery/Moved(atom/OldLoc, Dir, Forced = FALSE)
	if(OldLoc != loc)
		clear_selection()
	return ..()

/obj/item/celestial_orrery/proc/can_invoke(mob/user)
	return !QDELETED(src) && ishuman(user) && loc == user && user.get_active_held_item() == src && can_weave_stars(user)

/obj/item/celestial_orrery/attack_self(mob/user)
	if(choosing_law || invoking_law)
		return TRUE
	clear_selection()
	if(!can_invoke(user))
		to_chat(user, span_warning("我必须手持天穹仪，具备三级奥术并能正常施法，才能拨动星环。"))
		return TRUE
	var/list/choices = list()
	if(world.time >= laws_ready_at)
		for(var/law_number in 1 to length(star_laws))
			if(law_number == 5 && sanctuary)
				continue
			var/list/law = star_laws[law_number]
			choices[law["name"]] = law_number
	var/datum/weakref/current_space
	if(!QDELETED(sanctuary) && !sanctuary.closing && sanctuary.expires_at > world.time)
		current_space = WEAKREF(sanctuary)
		if(length(sanctuary.anchors) < 3)
			choices["天外天 · 增设星门"] = 5
		choices["天外天 · 管理星门"] = 6
	if(!length(choices))
		to_chat(user, span_warning(law_status()))
		return TRUE

	// 丢弃或转交时令旧菜单作废，即使稍后被同一人拾回也不能提交旧选择。
	var/epoch = menu_epoch
	var/datum/mind/chooser = user.mind
	var/client/controller = user.client
	choosing_law = TRUE
	var/choice = tgui_input_list(user, "[law_status()]请选择星律，再点击七格内可见的目标。", "天穹仪", choices, timeout = 1 MINUTES)
	if(QDELETED(src) || epoch != menu_epoch)
		return TRUE
	choosing_law = FALSE
	if(!choice || !choices[choice] || !can_invoke(user) || user.client != controller || user.mind != chooser)
		return TRUE
	var/index = choices[choice]
	if(index >= 5 && current_space && (QDELETED(sanctuary) || current_space.resolve() != sanctuary || sanctuary.closing))
		to_chat(user, span_warning("方才的圣所已经关闭。"))
		return TRUE
	if(index == 6)
		choosing_law = TRUE
		sanctuary.manage(user, src)
		if(!QDELETED(src) && epoch == menu_epoch)
			choosing_law = FALSE
		return TRUE
	selected_law = index
	selected_mind = WEAKREF(chooser)
	if(index == 5)
		selected_sanctuary = current_space
	to_chat(user, span_notice("我已选中「[choice]」。点击七格内可见的目标施展，再次激活天穹仪可改选或取消。"))
	return TRUE

// 近处点击先经过 pre_attack，远处点击直接进入 afterattack。只接管已选定星律的点击。
/obj/item/celestial_orrery/pre_attack(atom/target, mob/living/user, params)
	if(!selected_law && !invoking_law && !choosing_law)
		return ..()
	invoke_at(user, target)
	return TRUE

/obj/item/celestial_orrery/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!selected_law && !invoking_law && !choosing_law)
		return ..()
	invoke_at(user, target)

/obj/item/celestial_orrery/proc/invoke_at(mob/user, atom/target)
	if(!selected_law || invoking_law || choosing_law)
		return
	if(!can_invoke(user) || !user.mind || selected_mind?.resolve() != user.mind)
		clear_selection()
		to_chat(user, span_warning("我已无法维持这道星律。"))
		return
	var/turf/center = get_turf(target)
	if(QDELETED(target) || (!isturf(target) && !isturf(target.loc)) || !center || user.z != center.z || !(target in view(7, user)))
		to_chat(user, span_warning("请点击七格内看得见的地面、物品或生灵。"))
		return
	var/index = selected_law
	var/extra_gate = !!selected_sanctuary
	if(extra_gate && (QDELETED(sanctuary) || selected_sanctuary.resolve() != sanctuary || sanctuary.closing || sanctuary.expires_at <= world.time))
		clear_selection()
		to_chat(user, span_warning("那座圣所已经关闭，无法再为它增设星门。"))
		return
	clear_selection()
	if(!extra_gate && world.time < laws_ready_at)
		to_chat(user, span_warning(law_status()))
		return
	// 开辟空间时可能让出执行权。执行锁与持有状态分离，掉落和重新拾取不能解锁或刷新冷却。
	invoking_law = TRUE
	var/success
	if(index == 5)
		if(!sanctuary)
			sanctuary = new
		success = sanctuary.open_gate(user, center, src)
	else
		success = cast_star_law(index, user, center)
	if(QDELETED(src))
		return
	invoking_law = FALSE
	if(!success)
		return
	if(!extra_gate)
		laws_ready_at = world.time + 180 SECONDS
	var/list/law = star_laws[index]
	new /obj/effect/temp_visual/star_fx(get_turf(user), law["glyph"], 16, "#fff4bc", 1.5)
	center.visible_message(span_boldnotice("「[law["verse"]]」"), vision_distance = 7)
	// 天外天在开门处分别向两端播放音效。
	if(law["sound"])
		playsound(center, law["sound"], 65, FALSE)
	log_game("[key_name(user)]在[AREACOORD(center)]用天穹仪施展了[law["name"]]。")
