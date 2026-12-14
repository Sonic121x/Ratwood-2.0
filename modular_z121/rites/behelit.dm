/obj/item/clothing/neck/roguetown/behelit
	parent_type = /obj/item/clothing/ring
	name = "霸王之卵"
	desc = "一枚长着人脸的猩红小卵，血丝盘成指环。戴上以后便无法摘下。"
	icon = 'modular_z121/rites/behelit/behelit.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/rings.dmi'
	sleeved = null
	sleevetype = null
	icon_state = "egg_0"
	slot_flags = ITEM_SLOT_RING
	actions_types = list(/datum/action/item_action/draw_behelit_circle)
	var/offerings = 0
	var/list/sites
	var/datum/hawk_band/band
	var/obj/structure/ritualcircle/behelit/circle

/obj/item/clothing/neck/roguetown/behelit/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	if(!isinhands && default_layer == RING_LAYER)
		override_state = "ring_coral"
	return ..()

/obj/item/clothing/neck/roguetown/behelit/item_action_slot_check(slot, mob/user)
	return slot == SLOT_RING && ishuman(user) && offerings < 4

/obj/item/clothing/neck/roguetown/behelit/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot == SLOT_RING)
		ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)
		to_chat(user, span_warning("卵上的血丝缠紧了我的手指。"))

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
	if(!user.client || user.mind?.current != user || user.wear_ring != src || loc != user)
		return FALSE
	if(band && (band.leader != user.mind || band.leader_dead || band.siege))
		return FALSE
	return isturf(user.loc) && !user.incapacitated()

/datum/action/item_action/draw_behelit_circle
	name = "绘制献祭法阵"
	desc = "查看卵可得知献祭地点。在九格空地上引导五秒绘阵，将祭品置于阵心，再点击法阵。"

/obj/item/clothing/neck/roguetown/behelit/proc/can_draw_at(turf/tile, mob/living/carbon/human/user, datum/mind/artist)
	if(!can_conduct(user) || user.mind != artist || user.loc != tile)
		return FALSE
	return valid_site(tile) && hawk_clear_ground(tile)

/obj/item/clothing/neck/roguetown/behelit/ui_action_click(mob/living/carbon/human/user, actiontype)
	if(!can_conduct(user) || user.doing)
		return
	var/turf/center = user.loc
	var/datum/mind/artist = user.mind
	if(!length(sites) && !final_rite())
		roll_sites()
	if(!can_draw_at(center, user, artist))
		to_chat(user, span_warning("这里无法绘阵。需要完整的九格空地。可用地点：[site_names()]。"))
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
	return !QDELETED(src) && !QDELETED(egg) && egg.circle == src && egg.can_conduct(user) && egg.valid_site(get_turf(src)) && Adjacent(user)

/obj/structure/ritualcircle/behelit/proc/eligible(mob/living/carbon/human/victim, mob/living/carbon/human/user)
	if(!ishuman(victim) || QDELETED(victim) || victim == user || victim.loc != loc || victim.stat == DEAD)
		return FALSE
	if(egg.final_rite())
		return victim == SSticker.rulermob && victim.mind?.current == victim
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
		to_chat(user, span_warning(egg.final_rite() ? "城堡终祭需要在位领主活着躺在阵心。" : "阵心需要一名活着且仍有爵位的正式贵族或王族。"))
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
	var/list/victim_signals = common_signals.Copy()
	if(!egg.final_rite())
		victim_signals += list(SIGNAL_REMOVETRAIT(TRAIT_NOBLE), SIGNAL_ADDTRAIT(TRAIT_DISGRACED_NOBLE), SIGNAL_ADDTRAIT(TRAIT_DEFILED_NOBLE))
	RegisterSignal(user, common_signals, PROC_REF(interrupt_channel))
	RegisterSignal(victim, victim_signals, PROC_REF(interrupt_channel))
	user.visible_message(span_danger("[user]按住指间的卵。[victim]脚下的血纹开始蠕动！"))
	var/success = do_after_mob(user, list(victim), egg.final_rite() ? 12.5 SECONDS : 10 SECONDS, required_mobility_flags = NONE, extra_checks = CALLBACK(src, PROC_REF(channel_valid), user, victim, conductor, offering))
	if(QDELETED(src))
		return
	UnregisterSignal(user, common_signals)
	UnregisterSignal(victim, victim_signals)
	if(!success || !channel_valid(user, victim, conductor, offering))
		channeling = FALSE
		to_chat(user, span_warning("血纹沉寂了。这次献祭未能完成。"))
		return
	if(egg.final_rite())
		egg.band.begin_siege(src, victim)
	else
		egg.take_offering(user, victim)
	if(!QDELETED(src))
		channeling = FALSE

/obj/item/clothing/neck/roguetown/behelit/proc/take_offering(mob/living/carbon/human/user, mob/living/carbon/human/victim)
	var/identity = key_name(victim)
	victim.death()
	if(QDELETED(victim) || victim.stat != DEAD)
		return
	var/datum/status_effect/debuff/devitalised/drained = victim.has_status_effect(/datum/status_effect/debuff/devitalised)
	if(!drained)
		drained = victim.apply_status_effect(/datum/status_effect/debuff/devitalised)
	if(drained)
		drained.duration = max(drained.duration, world.time + 60 MINUTES)
	log_game("[key_name(user)] 以霸王之卵献祭了 [identity]。")
	advance(user)

/obj/item/clothing/neck/roguetown/behelit/proc/advance(mob/living/user)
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
	grant_offering_reward(user, offerings)
	if(band)
		band.complete_stage(offerings)
	var/area/used_site = get_area(circle)
	QDEL_NULL(circle)
	if(offerings < 4 && !final_rite())
		roll_sites(used_site)
	if(offerings < 4)
		to_chat(user, span_notice("卵指引我前往：[site_names()]。"))

/obj/item/clothing/neck/roguetown/behelit/proc/grant_offering_reward(mob/living/user, progress)
	var/static/list/bonuses = list(3, 3, 0, 2)
	var/bonus = bonuses[progress]
	if(bonus)
		for(var/stat in MOBSTATS)
			user.change_stat(stat, bonus)
		// 面板撤销团长时按实际领奖的身体回收，换身后也不会扣错人。
		var/datum/antagonist/hawk/griffith/role = band?.leader?.has_antag_datum(/datum/antagonist/hawk/griffith)
		if(role && band.event_egg == src)
			role.offering_bonuses[WEAKREF(user)] += bonus
			role.egg_source = REF(src)
	if(progress == 4)
		ADD_TRAIT(user, TRAIT_BREADY, REF(src))
