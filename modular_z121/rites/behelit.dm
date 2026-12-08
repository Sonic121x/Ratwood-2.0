/obj/item/clothing/neck/roguetown/behelit
	name = "霸王之卵"
	desc = "一枚长着人脸的猩红吊坠。系上以后，便再也解不开了。"
	icon = 'modular_z121/rites/behelit/behelit.dmi'
	mob_overlay_icon = 'modular_z121/rites/behelit/behelit_worn.dmi'
	icon_state = "egg_0"
	slot_flags = ITEM_SLOT_NECK
	actions_types = list(/datum/action/item_action/draw_behelit_circle)
	var/offerings = 0
	var/obj/structure/ritualcircle/behelit/circle

/obj/item/clothing/neck/roguetown/behelit/item_action_slot_check(slot, mob/user)
	return slot == SLOT_NECK && ishuman(user) && offerings < 4

/obj/item/clothing/neck/roguetown/behelit/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot == SLOT_NECK)
		ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)
		to_chat(user, span_warning("系绳在我的颈后收紧，绳结消失了。"))

/obj/item/clothing/neck/roguetown/behelit/dropped(mob/user, silent = FALSE)
	. = ..()
	REMOVE_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)
	QDEL_NULL(circle)

/obj/item/clothing/neck/roguetown/behelit/Destroy()
	QDEL_NULL(circle)
	return ..()

/obj/item/clothing/neck/roguetown/behelit/proc/can_conduct(mob/living/carbon/human/user)
	if(QDELETED(src) || offerings >= 4 || !ishuman(user) || QDELETED(user))
		return FALSE
	if(!user.client || user.mind?.current != user || user.wear_neck != src || loc != user)
		return FALSE
	return isturf(user.loc) && !user.incapacitated()

/datum/action/item_action/draw_behelit_circle
	name = "绘制献祭法阵"
	desc = "在脚下引导5秒绘成法阵。将活着的正式贵族或王族置于阵心，点击法阵即可开始献祭。"

/obj/item/clothing/neck/roguetown/behelit/proc/can_draw_at(turf/tile, mob/living/carbon/human/user, datum/mind/artist)
	if(!can_conduct(user) || user.mind != artist || user.loc != tile)
		return FALSE
	if(!isopenturf(tile) || isopenspace(tile) || tile.is_blocked_turf(exclude_mobs = TRUE))
		return FALSE
	return !(locate(/obj/structure/ritualcircle) in tile)

/obj/item/clothing/neck/roguetown/behelit/ui_action_click(mob/living/carbon/human/user, actiontype)
	if(!can_conduct(user) || user.doing)
		return
	var/turf/center = user.loc
	var/datum/mind/artist = user.mind
	if(!can_draw_at(center, user, artist))
		to_chat(user, span_warning("我脚下的地面无法绘阵。"))
		return
	user.visible_message(span_warning("[user]开始在脚下描绘血色的纹路。"))
	var/success = do_after_mob(user, list(user), 5 SECONDS, required_mobility_flags = NONE, extra_checks = CALLBACK(src, PROC_REF(can_draw_at), center, user, artist))
	if(!success || QDELETED(src) || !can_draw_at(center, user, artist))
		to_chat(user, span_warning("绘阵中断了。"))
		return
	var/obj/structure/ritualcircle/behelit/new_circle = new(center)
	new_circle.egg = src
	QDEL_NULL(circle)
	circle = new_circle
	user.visible_message(span_warning("[user]在地上画下了一道猩红的法阵。"))

/obj/structure/ritualcircle/behelit
	name = "霸王之卵的献祭法阵"
	desc = "血色纹路向中央汇拢。阵心只接受活着的正式贵族或王族。"
	icon = 'modular_z121/rites/behelit/profane_circle.dmi'
	icon_state = "profane_circle"
	pixel_x = -32
	pixel_y = -32
	allow_dreamwalkers = TRUE
	var/obj/item/clothing/neck/roguetown/behelit/egg
	var/channeling = FALSE
	var/interrupted = FALSE

/obj/structure/ritualcircle/behelit/Destroy()
	if(egg?.circle == src)
		egg.circle = null
	egg = null
	return ..()

/obj/structure/ritualcircle/behelit/proc/can_use(mob/living/carbon/human/user)
	return !QDELETED(src) && !QDELETED(egg) && egg.circle == src && egg.can_conduct(user) && Adjacent(user)

/obj/structure/ritualcircle/behelit/proc/eligible(mob/living/carbon/human/victim, mob/living/carbon/human/user)
	if(!ishuman(victim) || QDELETED(victim) || victim == user || victim.loc != loc || victim.stat == DEAD)
		return FALSE
	if(!victim.client || victim.mind?.current != victim || victim.social_rank < SOCIAL_RANK_NOBLE)
		return FALSE
	return HAS_TRAIT(victim, TRAIT_NOBLE) && !HAS_TRAIT(victim, TRAIT_DISGRACED_NOBLE) && !HAS_TRAIT(victim, TRAIT_DEFILED_NOBLE)

/obj/structure/ritualcircle/behelit/proc/channel_valid(mob/living/carbon/human/user, mob/living/carbon/human/victim, datum/mind/conductor, datum/mind/offering)
	return !interrupted && can_use(user) && user.mind == conductor && eligible(victim, user) && victim.mind == offering

/obj/structure/ritualcircle/behelit/proc/interrupt_channel(datum/source)
	SIGNAL_HANDLER
	interrupted = TRUE

/obj/structure/ritualcircle/behelit/attack_hand(mob/living/carbon/human/user)
	if(!..() || !can_use(user) || channeling || user.doing)
		return
	var/datum/mind/conductor = user.mind
	var/progress = egg.offerings
	var/list/candidates = list()
	var/list/minds = list()
	for(var/mob/living/carbon/human/noble in loc)
		if(eligible(noble, user))
			candidates["[length(candidates) + 1]. [noble.name]"] = noble
			minds[noble] = noble.mind
	if(!length(candidates))
		to_chat(user, span_warning("阵心没有合格的祭品。卵只接受仍有爵位的正式贵族或王族。"))
		return
	var/choice = tgui_input_list(user, "选择阵心的一名贵族作为祭品。", name, candidates)
	if(!choice || QDELETED(src) || !can_use(user) || user.mind != conductor || channeling || user.doing || egg.offerings != progress)
		return
	var/mob/living/carbon/human/victim = candidates[choice]
	var/datum/mind/offering = minds[victim]
	if(!eligible(victim, user) || victim.mind != offering)
		to_chat(user, span_warning("选中的祭品已不符合条件。"))
		return
	channeling = TRUE
	interrupted = FALSE
	// 角色在两次读条检查之间离阵又返回、断线又重连，也要中止本次仪式。
	var/list/common_signals = list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGOUT, COMSIG_MIND_TRANSFER, COMSIG_LIVING_DEATH)
	var/list/victim_signals = common_signals + list(SIGNAL_REMOVETRAIT(TRAIT_NOBLE), SIGNAL_ADDTRAIT(TRAIT_DISGRACED_NOBLE), SIGNAL_ADDTRAIT(TRAIT_DEFILED_NOBLE))
	RegisterSignal(user, common_signals, PROC_REF(interrupt_channel))
	RegisterSignal(victim, victim_signals, PROC_REF(interrupt_channel))
	user.visible_message(span_danger("[user]按住颈间的卵。[victim]脚下的血纹开始蠕动！"))
	var/success = do_after_mob(user, list(victim), 10 SECONDS, required_mobility_flags = NONE, extra_checks = CALLBACK(src, PROC_REF(channel_valid), user, victim, conductor, offering))
	if(QDELETED(src))
		return
	UnregisterSignal(user, common_signals)
	UnregisterSignal(victim, victim_signals)
	if(!success || !channel_valid(user, victim, conductor, offering))
		channeling = FALSE
		to_chat(user, span_warning("血纹沉寂了。这次献祭未能完成。"))
		return
	egg.take_offering(user, victim)
	if(!QDELETED(src))
		channeling = FALSE

/obj/item/clothing/neck/roguetown/behelit/proc/take_offering(mob/living/carbon/human/user, mob/living/carbon/human/victim)
	var/datum/mind/offering = victim.mind
	var/mob/living/simple_animal/hostile/rogue/dreamfiend/unbound/servant = new(victim.loc)
	// 主人自己的阵营引用只使这只仆从与其友好。野生梦魇魔要等到终局才承认主人。
	servant.faction |= REF(user)
	offering.transfer_to(servant, TRUE)
	if(offering.current != servant)
		qdel(servant)
		return
	offering.enslaved_to = user
	var/oath = "效忠[user.real_name]，听从这位霸王之卵佩戴者的命令。"
	offering.add_personal_objective(new /datum/objective(oath, offering))
	to_chat(servant, span_userdanger("你已化为梦魇魔。你的主人是[user.real_name]。"))
	log_game("[key_name(user)] 以霸王之卵献祭了 [victim.real_name]（[key_name(servant)]）。")
	victim.unequip_everything()
	qdel(victim)
	offerings++
	icon_state = "egg_[offerings]"
	update_icon()
	for(var/datum/action/item_action/draw_behelit_circle/draw in actions)
		if(offerings == 4)
			draw.Remove(user)
		else
			draw.build_all_button_icons(UPDATE_BUTTON_OVERLAY, TRUE)
	var/static/list/whispers = list(
		"你渴望更多的力量，你到底是怎样的人？",
		"贪婪的秃鹫也配自诩白鹰?",
		"就差一点了...现在无法回头了...",
		"破碎的...梦想...你血腥之旅的最终目的地的礼物是..."
	)
	to_chat(user, span_userdanger(whispers[offerings]))
	var/static/list/bonuses = list(3, 3, 0, 2)
	var/bonus = bonuses[offerings]
	if(bonus)
		for(var/stat in MOBSTATS)
			user.change_stat(stat, bonus)
	if(offerings == 4)
		ADD_TRAIT(user, TRAIT_BREADY, REF(src))
		user.faction |= "dream"
		herald_arrival(user)
		QDEL_NULL(circle)

/obj/item/clothing/neck/roguetown/behelit/proc/herald_arrival(mob/living/carbon/human/user)
	var/sound/arrival = sound('modular_z121/sound/glfs.ogg')
	for(var/client/listener as anything in GLOB.clients)
		if(listener != user.client)
			to_chat(listener, span_userdanger("祂来了..."))
		SEND_SOUND(listener, arrival)
	SSParticleWeather.run_weather(/datum/particle_weather/blood_rain_storm, force = TRUE)
	var/list/sites = list()
	for(var/turf/open/site in orange(3, user))
		if(!isopenspace(site) && !site.teleport_restricted && !site.is_blocked_turf() && !(locate(/mob/living) in site))
			sites += site
	if(!length(sites))
		return
	new /mob/living/simple_animal/hostile/rogue/dreamfiend/major/unbound(pick_n_take(sites))
	var/small_count = min(length(sites), rand(2, 4))
	for(var/i in 1 to small_count)
		new /mob/living/simple_animal/hostile/rogue/dreamfiend/unbound(pick_n_take(sites))
