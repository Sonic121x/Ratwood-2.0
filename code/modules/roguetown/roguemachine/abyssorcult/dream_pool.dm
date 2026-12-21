/obj/structure/roguemachine/dream_pool
	name = "梦泉"
	desc = ""
	icon = 'icons/obj/structures/abyssor_pool.dmi'
	icon_state = "whirl"
	resistance_flags = INDESTRUCTIBLE
	pixel_x = -32
	pixel_y = -32
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND
	var/obj/structure/dream_pool_door/linked_door

	/// Tracks if a group ritual is actively processing right now
	var/ritual_active = FALSE
	redstone_structure = TRUE
	/// Ticks until the next refund. only counts while processing
	var/refund_ticks = 0

/obj/structure/roguemachine/dream_pool/proc/skill_check_text(patron_name, skill_check, vision_text)
	var/status_text = skill_check ? "成功" : "失败"
	var/bracket_text = "\[[patron_name]: [status_text]\]"
	var/prefix = skill_check ? span_greentext(bracket_text) : span_redtext(bracket_text)
	return "[prefix] [span_notice(vision_text)]"

/obj/structure/roguemachine/dream_pool/Initialize(mapload)
	. = ..()
	linked_door = new /obj/structure/dream_pool_door(get_turf(src))
	linked_door.linked_pool = src
	update_icon()

/obj/structure/roguemachine/dream_pool/Destroy()
	STOP_PROCESSING(SSmachines, src)
	// Dump any stored parchments so they aren't silently deleted
	var/list/turf/outer_rim = get_outer_rim_turfs()
	for(var/obj/item/stored_item in contents)
		var/turf/dump = length(outer_rim) ? pick(outer_rim) : get_turf(src)
		stored_item.forceMove(dump)
	return ..()

/obj/structure/roguemachine/dream_pool/process()
	if(!length(contents))
		refund_ticks = 0
		STOP_PROCESSING(SSmachines, src)
		return
	if(refund_ticks > 0)
		refund_ticks--
		return
	refund_stored_parchments()

/obj/structure/roguemachine/dream_pool/proc/ensure_refund_processing()
	if(!length(contents))
		return
	if(refund_ticks <= 0)
		refund_ticks = 5 MINUTES / (1 SECONDS)
		START_PROCESSING(SSmachines, src)

/obj/structure/roguemachine/dream_pool/proc/store_parchment(obj/item/parchment)
	if(!parchment)
		return FALSE
	parchment.forceMove(src)
	ensure_refund_processing()
	return TRUE

/obj/structure/roguemachine/dream_pool/proc/refund_stored_parchments()
	var/list/turf/outer_rim = get_outer_rim_turfs()
	var/refunded = 0
	if(length(outer_rim))
		for(var/obj/item/stored_item in contents)
			var/list/turf/valid = list()
			for(var/turf/rim_turf in outer_rim)
				if(!rim_turf.density)
					valid += rim_turf
			if(!length(valid))
				valid = outer_rim
			stored_item.forceMove(pick(valid))
			refunded++
	if(refunded)
		visible_message(span_purple("梦泉一阵震颤，将 [refunded] 张羊皮纸吐到泉边！"))
		playsound(src, 'sound/magic/abyssor_splash.ogg', 80, TRUE)
	// Sanity fallback in case there's no valid edge turfs to stop errors
	if(length(contents))
		refund_ticks = 5 MINUTES / (1 SECONDS)

/obj/structure/roguemachine/dream_pool/proc/get_outer_rim_turfs()
	var/list/turf/outer_rim = list()
	var/turf/center = get_turf(src)
	if(!center)
		return outer_rim
	for(var/turf/nearby_turf in range(2, center))
		if(get_dist(center, nearby_turf) == 2)
			outer_rim += nearby_turf
	return outer_rim

/obj/structure/roguemachine/dream_pool/examine(mob/user)
	. = ..()
	if(linked_door?.gate_closed)
		. += "\n<span class='notice'>厚重无比的锈蚀闸门遮住了这座精巧金属凹池的内部。看起来年代久远。</span>"
	else
		. += "\n<span class='notice'>闸门已经收起。漩涡涌动，异域的景象纷至沓来。只看一眼就叫人头晕，最好别盯着看……何况水面下还有什么东西正回望着你。</span>"
		INVOKE_ASYNC(src, PROC_REF(do_patron_gaze), user)

/obj/structure/roguemachine/dream_pool/proc/do_patron_gaze(mob/user)
	if(!user || !user.client)
		return

	to_chat(user, span_notice("你凝望漩涡深处，聆听旋转的颜料下传来的低语……水纹渐平，一幅朦胧的异象逐渐勾勒出来。"))

	if(!do_after(user, 4 SECONDS, target = src))
		to_chat(user, span_warning("影像成形前你就移开了视线，颜料又飘散开来。"))
		return

	if(!ishuman(user))
		to_chat(user, span_notice("异象翻涌，仍旧只有一团杂乱无章的色彩与噪声。"))
		return

	var/mob/living/carbon/human/human_user = user
	var/datum/patron/patron = human_user.patron

	if(!patron)
		to_chat(user, span_notice("你凝望深处。没有守护神指引心灵，你只觉灵辉中一片空洞。"))
		return

	var/out_text = ""

	switch(patron.type)
		// Divine Patrons
		if(/datum/patron/divine/abyssor)
			out_text = skill_check_text(patron.name, TRUE, "仿佛正凝望深海，海床的微光穿透黑暗。古老的文明安眠于此，只留下先民的器物和居所的废墟。奇异的生灵注视着你，似在质问这个闯入者来此何干。")
		if(/datum/patron/divine/astrata)
			out_text = skill_check_text(patron.name, TRUE, "一道刺眼的金光贯穿漩涡。炽烈的光辉焚尽阴影，一道严厉而不容违抗的谕令响彻你的脑海。征服亵渎者，驱逐威胁祂王权秩序的邪魔。")
		if(/datum/patron/divine/dendor)
			out_text = skill_check_text(patron.name, TRUE, "泉中飘来一丝湿土的气息。无尽的草甸铺展在眼前，偶有古老的心木林将其隔开。你借飞鸟的心眼，俯瞰自然。")
		if(/datum/patron/divine/eora)
			out_text = skill_check_text(patron.name, TRUE, "旋转的漩涡化为温暖的柔光。无所求的深切慰藉将你包围，护住你的心神，免受那令人眩晕的深渊侵扰。我的孩子，别窥探未知，它会伤害你。")
		if(/datum/patron/divine/malum)
			out_text = skill_check_text(patron.name, TRUE, "泉边的凉气陡然变得灼热逼人。这里是普赛多尼亚地底深处的空腔。万千珍宝的光芒都不及正中铁砧上的炽热金属。拿起锤子，干活，别再来烦我。")
		if(/datum/patron/divine/necra)
			out_text = skill_check_text(patron.name, TRUE, "冷雾从泉中飘来。蒙着面纱的身影向你招手，丝丝缕缕的雾气缠绕着你，安抚着你。泉的彼端无论有什么，都只是万物自然的终点。无数眼睛终将睁开，一切都将回归冥下侍女。")
		if(/datum/patron/divine/noc)
			out_text = skill_check_text(patron.name, TRUE, "被遗忘的奥术文字泛着微光，在回旋的雾中漂浮。海底传来低语，诉说埋藏于此的失落古智。你看见深潜者正囤积来自远方的古物。")
		if(/datum/patron/divine/pestra)
			out_text = skill_check_text(patron.name, TRUE, "光是气味就令你作呕，泉水仿佛已然腐败。可你看见一个绝望的女人哭泣着，在水边抿了一口。她血管里的黑色逐渐褪去。")
		if(/datum/patron/divine/ravox)
			out_text = skill_check_text(patron.name, TRUE, "隔着水幕，刀剑交击声沉闷而颤动。好一场光荣的战斗，盔甲闪亮的圣堂武士斩下邪魔的双手。然而身处纷乱中心的窃贼开口求饶，便免受了惩罚。")
		if(/datum/patron/divine/xylix)
			out_text = skill_check_text(patron.name, TRUE, "海浪洗着背面缀满星辰的纸牌。隐约传来笑声。鱼群用鳍各捧一张牌，亮出各自的预言。它们要看一出好戏，要人嘲弄它们，卸下它们的心防，好将真相的种子悄悄埋进它们心里。")

		// Inhumen Patrons
		if(/datum/patron/inhumen/baotha)
			out_text = skill_check_text(patron.name, TRUE, "你感到被遗忘的亡魂所受的煎熬。无数溺亡的水手，连尸骨被冲上岸的机会都没有。然而在这共同的苦痛中，有个甜美温柔的声音低声告诉你，你并不孤单。")
		if(/datum/patron/inhumen/graggar)
			out_text = skill_check_text(patron.name, TRUE, "猩红的泉水冒着气泡，散发出铜腥味。锚链自行缠上你的手腕。下方有个身影被尖锐的金属贯穿，一边嘲弄你，一边拉扯锁链。要么支配，要么被支配，别无选择。")
		if(/datum/patron/inhumen/matthios)
			out_text = skill_check_text(patron.name, TRUE, "深处有千万点微光。玛门币。那样多……却又那样遥远。大海真是个手段高明的无赖，被它偷走的东西谁也讨不回来。")
		if(/datum/patron/inhumen/zizo)
			out_text = skill_check_text(patron.name, TRUE, "泉面结起厚冰。倒影中依稀可见一个失落的时代。机械铿锵，宏伟的都城里人影幢幢。冰层轰然开裂，你从异象中求得真知的机会也随之破碎。")

		// Old God Patrons
		if(/datum/patron/old_god)
			out_text = skill_check_text(patron.name, TRUE, "泉水有一瞬间静如明镜。一个模糊至极、令人恐惧的轮廓……潜伏在黑水深处。你感到自己正被注视。被审判。被质疑。")

		else
			out_text = skill_check_text(patron.name, FALSE, "我的信仰不够虔诚，虚空的低语依旧沉寂。")

	to_chat(user, out_text)

/obj/structure/roguemachine/dream_pool/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(linked_door)
		linked_door.attack_hand(user, modifiers)

/obj/structure/dream_pool_door
	name = "梦泉闸门"
	desc = ""
	icon = 'icons/obj/structures/abyssor_pool.dmi'
	icon_state = "door"
	resistance_flags = INDESTRUCTIBLE
	pixel_x = -32
	pixel_y = -32
	layer = ABOVE_OBJ_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/gate_closed = TRUE
	var/animating = FALSE
	var/obj/structure/roguemachine/dream_pool/linked_pool
	var/mutable_appearance/frame_overlay

/obj/structure/dream_pool_door/Initialize(mapload)
	. = ..()
	frame_overlay = mutable_appearance(icon, "frame")
	update_icon()

/obj/structure/dream_pool_door/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(animating)
		to_chat(user, span_warning("闸门机关正在运转！"))
		return
	if(gate_closed)
		open_gate(user)
	else
		close_gate(user)

/obj/structure/dream_pool_door/proc/open_gate(mob/user)
	animating = TRUE
	visible_message(span_notice("门锁转动，[src]沉重的门框发出呻吟。"))
	flick("door_opening", src)
	addtimer(CALLBACK(src, PROC_REF(finish_open_gate)), 50)

/obj/structure/dream_pool_door/proc/close_gate(mob/user)
	animating = TRUE
	visible_message(span_notice("门框铿然作响，梦泉闸门开始滑回原位。"))
	flick("door_closing", src)
	addtimer(CALLBACK(src, PROC_REF(finish_close_gate)), 50)

/obj/structure/dream_pool_door/proc/finish_open_gate()
	gate_closed = FALSE
	animating = FALSE
	icon_state = null
	visible_message(span_purple("随着一声沉重的嘶响，梦泉闸门完全滑开了！"))
	update_icon()
	playsound(src, 'sound/foley/lever.ogg', 100)

/obj/structure/dream_pool_door/proc/finish_close_gate()
	gate_closed = TRUE
	animating = FALSE
	icon_state = "door"
	visible_message(span_notice("[src]锈蚀的封条紧紧扣住了。"))
	update_icon()
	playsound(src, 'sound/foley/lever.ogg', 100)

/obj/structure/dream_pool_door/update_overlays()
	. = ..()
	if(frame_overlay)
		. += frame_overlay

/obj/structure/dream_pool_door/Destroy()
	if(linked_pool)
		linked_pool.linked_door = null
		linked_pool = null
	return ..()

/obj/structure/roguemachine/dream_pool/proc/handle_ritual_start(mob/living/carbon/human/user)
	if(!linked_door || linked_door.gate_closed)
		to_chat(user, span_warning("梦泉闸门必须完全敞开，才能驾驭深渊之力！"))
		return
	if(ritual_active)
		to_chat(user, span_warning("泉水已经随着另一场仪式翻涌起来了！"))
		return
	if(!length(GLOB.abyssal_rituals))
		initialize_abyssal_rituals()

	var/datum/tgui_module/vortex_ritual_selection/module = new(src, user)
	module.ui_interact(user)

/obj/structure/roguemachine/dream_pool/proc/coordinate_channeling_loop(mob/living/carbon/human/leader, datum/abyssal_ritual/ritual)
	ritual_active = TRUE
	visible_message(span_purple("[leader]开始吟唱，呼唤深渊的洋流……"))

	var/duration = ritual.base_channel_time
	var/list/turf/outer_rim = get_outer_rim_turfs()
	var/list/mob/living/active_channelers
	var/list/datum/beam/active_beams

	var/list/invocations = ritual.invocation_phases
	if(!length(invocations))
		invocations = list("阿比索尔，哈维亚阿迦巴！")
	var/phases = invocations.len
	var/phase_time = duration / phases

	playsound(src, 'sound/magic/teleport_diss.ogg', 100, TRUE)

	for(var/phase in 1 to phases)
		active_channelers = list(leader)
		for(var/mob/living/carbon/human/candidate in range(2, src))
			if(candidate == leader || candidate.stat != CONSCIOUS)
				continue
			if(get_turf(candidate) in outer_rim)
				active_channelers += candidate

		if(!active_channelers.len)
			visible_message(span_warning("无人继续引导，仪式瓦解了！"))
			collapse_ritual()
			return

		var/phase_invocation = invocations[phase] || "阿比索尔，哈维亚阿迦巴！"
		for(var/mob/living/channeler in active_channelers)
			channeler.say(phase_invocation, language = /datum/language/abyssal, ignore_spam = TRUE)

		active_beams = list()
		var/turf/pool_turf = get_turf(src)
		for(var/mob/living/channeler in active_channelers)
			active_beams += pool_turf.Beam(channeler, icon_state = "b_beam", time = phase_time, maxdistance = 10)

		var/drain_per_phase = 15
		for(var/mob/living/channeler in active_channelers)
			if(channeler.energy)
				channeler.energy_add(-drain_per_phase)

		if(!do_after(leader, phase_time, target = src, extra_checks = CALLBACK(src, PROC_REF(channel_check), leader, outer_rim)))
			to_chat(leader, span_warning("你与深渊的联系动摇了！仪式中断。"))
			for(var/datum/beam/active_beam in active_beams)
				qdel(active_beam)
			collapse_ritual()
			return

		for(var/datum/beam/active_beam in active_beams)
			qdel(active_beam)

		if(linked_door?.gate_closed || !ritual.check_ingredients(src))
			visible_message(span_warning("泉边的布置在仪式中途发生了变化！深渊退却了。"))
			collapse_ritual()
			return

	var/list/mob/living/final_channelers = list()
	for(var/mob/living/nearby_mob in range(2, src))
		if(nearby_mob.stat == CONSCIOUS && (get_turf(nearby_mob) in outer_rim))
			final_channelers += nearby_mob

	if(ritual.on_success(src, leader, final_channelers))
		ritual.consume_ingredients(src, final_channelers)
	playsound(src, 'sound/magic/cosmic_expansion.ogg', 100, TRUE)
	ritual_active = FALSE

/obj/structure/roguemachine/dream_pool/proc/collapse_ritual()
	ritual_active = FALSE
	playsound(src, 'sound/misc/slip.ogg', 100, TRUE)

/obj/structure/roguemachine/dream_pool/proc/channel_check(mob/living/carbon/human/leader, list/turf/outer_rim)
	if(QDELETED(leader) || leader.stat != CONSCIOUS)
		return FALSE
	return (get_turf(leader) in outer_rim)

/obj/structure/roguemachine/dream_pool/proc/spawn_deep_one_wave(spawns_remaining, list/landing_spots)
	if(spawns_remaining <= 0 || !length(landing_spots))
		return

	var/static/list/deep_ones_pool = list(
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone/arm,
		/mob/living/simple_animal/hostile/rogue/deepone/spit,
		/mob/living/simple_animal/hostile/rogue/deepone/wiz,
		/mob/living/simple_animal/hostile/rogue/deepone
	)

	var/deep_one_path = pick(deep_ones_pool)
	var/turf/spawn_turf = pick(landing_spots)

	var/mob/living/deep_one = new deep_one_path(spawn_turf)
	if(deep_one)
		deep_one.setDir(pick(NORTH, SOUTH, EAST, WEST))
		deep_one.visible_message(span_purple("又一股暗流涌来，将[deep_one]抛到地上！"))
		generate_inundation_loot(pick(landing_spots))
		if(prob(60))
			generate_inundation_loot(pick(landing_spots))
		if(prob(25))
			generate_inundation_loot(pick(landing_spots))

	spawns_remaining--

	if(spawns_remaining > 0)
		addtimer(CALLBACK(src, PROC_REF(spawn_deep_one_wave), spawns_remaining, landing_spots), 1 SECONDS)
		return

	var/turf/finale_turf = pick(landing_spots)
	finale_turf.visible_message(span_purple("潮水退去，岸边散落着许多宝物！"))
	for(var/i in 1 to rand(4, 6))
		generate_inundation_loot(pick(landing_spots))

/obj/structure/roguemachine/dream_pool/proc/generate_inundation_loot(turf/spawn_turf)
	if(!spawn_turf)
		return null

	var/list/loot_weights = list(
		/obj/item/reagent_containers/food/snacks/fish/oyster = 25,
		/obj/item/reagent_containers/food/snacks/fish/shrimp = 25,
		/obj/item/reagent_containers/food/snacks/fish/plaice = 22,
		/obj/item/reagent_containers/food/snacks/fish/angler = 21,
		/obj/item/reagent_containers/food/snacks/fish/clam = 19,
		/obj/item/reagent_containers/food/snacks/fish/crab = 25,
		/obj/item/clothing/head/roguetown/helmet/heavy/abyssor_painter = 36,
		/obj/item/reagent_containers/food/snacks/fish/lobster = 42,
		/obj/item/reagent_containers/food/snacks/fish/clownfish = 36,
		/obj/item/reagent_containers/food/snacks/fish/creepy_eel = 30,
		/obj/item/reagent_containers/food/snacks/fish/creepy_squid = 30,
		/obj/item/reagent_containers/food/snacks/fish/creepy_shark = 30,

		/obj/item/reagent_containers/glass/bottle/rogue/wine = 40,
		/obj/item/clothing/ring/gold = 50,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 50,
		/obj/item/storage/belt/rogue/pouch/coins/mid = 70,
		/obj/item/storage/belt/rogue/pouch/coins/rich = 30,

		/obj/item/grown/log/tree/stick = 25,
		/obj/item/natural/cloth = 2,
		/obj/item/ammo_casing/caseless/rogue/arrow = 2,
		/obj/item/reagent_containers/glass/bottle/rogue = 3,

		/obj/item/roguegem/green = 15,
		/obj/item/roguegem/blue = 15,
		/obj/item/roguegem/yellow = 15,
		/obj/item/roguegem/violet = 15,
		/obj/item/roguegem/ruby = 20,
		/obj/item/roguegem/diamond = 4,
		/obj/item/roguegem/onyxa = 10,
		/obj/item/roguegem/jade = 10,
		/obj/item/roguegem/oyster = 50,
		/obj/item/roguegem/coral = 15,
		/obj/item/roguegem/turq = 15,
		/obj/item/roguegem/amber = 10,
		/obj/item/roguegem/opal = 10,

		/obj/item/carvedgem/shell/rawshell = 45,
		/obj/item/carvedgem/shell/cameo = 30,
		/obj/item/kitchen/fork/carved/jade = 25,
		/obj/item/kitchen/spoon/carved/onyxa = 25,
		/obj/item/reagent_containers/glass/bowl/carved/shell = 25,

		/obj/item/clothing/ring/jade = 20,
		/obj/item/clothing/neck/roguetown/carved/shellamulet = 20,
		/obj/item/carvedgem/jade/fish = 22,
		/obj/item/carvedgem/rose/fish = 22,
		/obj/item/carvedgem/onyxa/fish = 22,
		/obj/item/reagent_containers/glass/bucket/pot/carved/teapotshell = 15,

		/obj/item/carvedgem/jade/duck = 15,
		/obj/item/carvedgem/shell/duck = 15,
		/obj/item/carvedgem/rose/duck = 15,
		/obj/item/carvedgem/onyxa/duck = 15,
		/obj/item/clothing/wrists/roguetown/gem/jadebracelet = 12,
		/obj/item/clothing/head/roguetown/circlet/carvedgem/onyxa = 10,
		/obj/item/carvedgem/rose/fancyvase = 12,

		/obj/item/clothing/mask/rogue/facemask/carved/jademask = 6,
		/obj/item/clothing/mask/rogue/facemask/carved/shellmask = 6,
		/obj/item/carvedgem/shell/statue = 5,
		/obj/item/carvedgem/rose/statue = 5,
		/obj/item/carvedgem/onyxa/statue = 5,
		/obj/item/carvedgem/shell/turtle = 8,
		/obj/item/carvedgem/rose/carp = 8,
		/obj/item/carvedgem/jade/wyrm = 3,
		/obj/item/rogueweapon/huntingknife/combat = 4,
		/obj/item/rogueweapon/mace/cudgel/shellrungu = 4
	)

	var/chosen_loot_path = pickweight(loot_weights)
	if(!chosen_loot_path)
		return null

	return new chosen_loot_path(spawn_turf)

/turf/open/rebound
	name = "暗流"
	desc = "这片水域排斥意志不坚的人。"
	icon_state = "water"
	icon = 'icons/turf/roguefloor.dmi'
	color = "#2a3852"
	alpha = 50

/turf/open/rebound/Entered(atom/movable/AM)
	..()
	if(AM.throwing)
		return

	if(!isliving(AM) && !isitem(AM))
		return
	var/turf/previous_turf = AM.loc
	if(istype(AM))
		previous_turf = get_step(src, REVERSE_DIR(AM.dir))

	var/entry_dir = get_dir(previous_turf, src)
	if(!entry_dir)
		entry_dir = AM.dir || pick(NORTH, SOUTH, EAST, WEST)

	var/rebound_dir = REVERSE_DIR(entry_dir)
	var/turf/target_turf = get_ranged_target_turf(src, rebound_dir, 5)
	if(istype(target_turf, /turf/open/rebound))
		var/list/safe_landings = list()
		for(var/turf/landing_turf in orange(2, target_turf))
			if(landing_turf.density || istype(landing_turf, /turf/open/rebound))
				continue
			safe_landings += landing_turf
		if(length(safe_landings))
			target_turf = pick(safe_landings)
	if(target_turf)
		if(isliving(AM))
			var/mob/living/rebounded_mob = AM
			to_chat(rebounded_mob, span_userdanger("水流将你排斥在外！"))
			playsound(src, 'sound/magic/abyssor_splash.ogg', 70, TRUE)
			rebounded_mob.Knockdown(1 SECONDS)
		AM.throw_at(target_turf, 5, 1)

/obj/structure/roguemachine/dream_pool/redstone_triggered(mob/user)
	..()
	if(!linked_door || linked_door.animating)
		return

	if(linked_door.gate_closed)
		linked_door.open_gate(user)
	else
		linked_door.close_gate(user)
