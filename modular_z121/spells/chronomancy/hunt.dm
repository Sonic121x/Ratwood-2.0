#define CHRONO_HUNT_TRIGGER 7
#define CHRONO_HUNT_RADIUS 18
#define CHRONO_HUNT_GRACE (60 SECONDS)

/datum/component/chronomancy
	var/hunt_stage = 0
	var/next_scroll_at = 0

/datum/component/chronomancy/proc/hunt_chapter_name(n)
	switch(n)
		if(1)
			return "不应存在之物"
		if(2)
			return "遗失的猎犬"
		if(3)
			return "昨日的来客"
	return "已完结"

/datum/component/chronomancy/proc/hunt_target_name(n)
	switch(n)
		if(1)
			return "时空干扰者"
		if(2)
			return "失控的时空猎犬"
		if(3)
			return "叛离者·无名的征召者"
	return "无"

/datum/component/chronomancy/proc/hunt_chapter_cap(n)
	var/base = paradox_base_cap()
	switch(n)
		if(1)
			return base + 20
		if(2)
			return base + 35
		if(3)
			return base + 50
	return base + 50

/datum/component/chronomancy/proc/mark_hunt_completed()
	if(hunt_disabled)
		return FALSE
	if(hunt_completed)
		return FALSE
	if(hunt_stage >= 3)
		return FALSE
	hunt_completed = TRUE
	release_hunt()
	var/mob/living/carbon/human/H = parent
	if(H && !QDELETED(H))
		var/n = min(hunt_stage + 1, 3)
		to_chat(H, span_notice("《零点圣域·昨日的来客》第[n]章「[hunt_chapter_name(n)]」的[hunt_target_name(n)]已被清除！使用「零点圣域追缉卷轴」领取奖励。"))
	return TRUE

/datum/component/chronomancy/proc/claim_hunt_reward(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || H != parent || hunt_stage >= 3)
		return FALSE
	if(hunt_disabled)
		return FALSE
	if(H.stat == DEAD)
		to_chat(H, span_warning("死者无法领取追缉奖励。"))
		return FALSE
	if(!hunt_completed)
		to_chat(H, span_warning("追缉目标尚未伏诛，暂时无法领取奖励。"))
		return FALSE
	var/n = hunt_stage + 1
	hunt_completed = FALSE
	hunt_stage = n
	paradox_max = hunt_chapter_cap(hunt_stage)
	if(hunt_stage >= 3)
		paradox_regen_bonus = 1
		to_chat(H, span_big("追缉完成！第[n]章「[hunt_chapter_name(n)]」已结案，悖论上限提升至[paradox_cap()]，自然恢复提升至[paradox_regen_rate()]/秒。"))
	else
		to_chat(H, span_big("追缉完成！第[n]章「[hunt_chapter_name(n)]」已结案，悖论上限提升至[paradox_cap()]。"))
	for(var/datum/action/A in H.actions)
		if(istype(A, /datum/action/cooldown/spell/chrono) || istype(A, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow))
			A.build_all_button_icons(UPDATE_BUTTON_STATUS)
	H.playsound_local(H, 'sound/magic/chime.ogg', 45, TRUE)
	return TRUE

/datum/component/chronomancy/proc/hunt_status()
	if(hunt_disabled)
		return ""
	if(hunt_stage >= 3)
		return "追缉：《零点圣域·昨日的来客》三章已完结（3/3）"
	var/n = hunt_stage + 1
	var/line = "追缉第[n]章（共3章）· [hunt_chapter_name(n)]"
	if(hunt_completed)
		return "[line] · 已击杀，请在卷轴领奖"
	if(!hunt_center)
		return "[line] · 请展开卷轴定位"
	var/state = hunt_foe ? "战斗中" : "待引出"
	if(istype(hunt_foe?.loc, /obj/effect/quest_spawn))
		state = "正在现身"
	return "[line] · [hunt_target_name(n)]（[state]）· 地标：[hunt_bearing()]"

/datum/component/chronomancy/proc/give_hunt_scroll(mob/living/carbon/human/H)
	if(!H || QDELETED(H))
		return FALSE
	if(hunt_disabled)
		return FALSE
	for(var/obj/item/chrono_hunt_writ/existing in H.get_contents())
		if(!QDELETED(existing))
			to_chat(H, span_notice("你已经带着「零点圣域追缉卷轴」了。"))
			return FALSE
	var/turf/T = get_turf(H)
	var/obj/item/chrono_hunt_writ/W = new(T)
	if(H.put_in_hands(W))
		to_chat(H, span_notice("一卷「零点圣域追缉卷轴」出现在你手中。"))
	else
		to_chat(H, span_notice("一卷「零点圣域追缉卷轴」掉落在你脚边。"))
	return TRUE

/mob/living/carbon/human/proc/chrono_hunt_retrieve()
	set category = "IC"
	set name = "补领追缉卷轴"
	if(!HAS_TRAIT(src, TRAIT_TIME_WARDEN))
		return
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(!C)
		C = LoadComponent(/datum/component/chronomancy)
	if(!C)
		return
	if(C.hunt_disabled)
		return
	if(C.next_scroll_at > world.time)
		to_chat(src, span_warning("你需要稍等片刻才能再次补领追缉卷轴。"))
		return
	if(C.give_hunt_scroll(src))
		C.next_scroll_at = world.time + 600

/obj/item/chrono_hunt_writ
	name = "零点圣域追缉卷轴"
	desc = "一卷由零点圣域封印的追缉文书。展开可查看《零点圣域·昨日的来客》的追缉区域、目标状态与奖励。"
	icon = 'modular_z121/spells/chronomancy/hunt_writ.dmi'
	icon_state = "writ"
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FIRE_PROOF | LAVA_PROOF | INDESTRUCTIBLE | UNACIDABLE
	max_integrity = 1000
	var/opened = FALSE
	var/last_whisper = 0

/obj/item/chrono_hunt_writ/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSprocessing, src)

/obj/item/chrono_hunt_writ/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/item/chrono_hunt_writ/proc/get_hunt_bearer()
	var/atom/itemloc = src.loc
	while(!istype(itemloc, /mob/living))
		if(isnull(itemloc))
			return null
		itemloc = itemloc.loc
		if(istype(itemloc, /turf))
			return null
	return itemloc

/obj/item/chrono_hunt_writ/process()
	if(!opened || world.time < last_whisper + 10 SECONDS)
		return
	last_whisper = world.time
	target_whisper()

/obj/item/chrono_hunt_writ/proc/target_whisper()
	if(!opened)
		return
	var/mob/living/carbon/human/H = get_hunt_bearer()
	if(!H || H.stat != CONSCIOUS || !HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || C.hunt_disabled || C.hunt_stage >= 3 || C.hunt_completed)
		return
	var/list/D = C.hunt_track_data()
	if(!D["available"])
		return
	var/message = "[D["compass_direction"]]"
	if(D["z_hint"])
		message += "，在[D["z_hint"]]"
	if(D["location"])
		message += "（[D["location"]]）"
	to_chat(H, span_info("卷轴向你低语，追缉地标位于[message]。"))
	SStgui.update_uis(src)

/obj/item/chrono_hunt_writ/examine(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		. += span_notice("只有受零点圣域征召的时空守卫和时空法师能解读这卷文书。")
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return
	if(C.hunt_disabled)
		. += span_notice("你已经背离零点圣域，无法解读这卷追缉文书。")
		return
	. += span_notice("《零点圣域·昨日的来客》")
	if(C.hunt_stage >= 3)
		. += span_notice("三章追缉已全部完结。使用卷轴可重温全部故事。")
		. += span_notice("已获奖励：悖论上限[C.paradox_cap()]，自然恢复额外 +1/秒。")
		return
	var/n = C.hunt_stage + 1
	. += span_notice("第[n]章「[C.hunt_chapter_name(n)]」——目标：[C.hunt_target_name(n)]")
	. += span_notice("已结案：[C.hunt_stage]/3 章")
	if(C.hunt_completed)
		. += span_big("状态：待领（在卷轴窗口内领取本章奖励）")
	else
		. += span_notice("地标：[C.hunt_bearing()]")
		if(istype(C.hunt_foe?.loc, /obj/effect/quest_spawn))
			. += span_notice("目标正在凝聚，准备迎战。")
		else if(C.hunt_foe)
			. += span_notice("目标已现身。请在地标同层[CHRONO_HUNT_RADIUS]格内参战并存活至击杀。")
		else
			. += span_notice("在同层[CHRONO_HUNT_TRIGGER]格内看见地标所在格时，在卷轴窗口引出目标。击杀后可在窗口领奖。")
	var/reward = "奖励：悖论上限提升至[C.hunt_chapter_cap(n)]"
	if(n == 3)
		reward += "，自然恢复额外 +1/秒，并解锁完整档案。"
	else
		reward += "，并解锁下一章故事。"
	. += span_notice(reward)

/obj/item/chrono_hunt_writ/fire_act(exposed_temperature, exposed_volume)
	return

/obj/item/chrono_hunt_writ/extinguish()
	return

/obj/item/chrono_hunt_writ/attack_self(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(H.stat != CONSCIOUS)
		to_chat(H, span_warning("你无法在无意识状态下使用追缉卷轴。"))
		return
	if(!H.is_holding(src))
		to_chat(H, span_warning("你需要将追缉卷轴握在手中才能展开。"))
		return
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		to_chat(H, span_warning("只有受零点圣域征召的时空守卫和时空法师能解读这卷文书。"))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || QDELETED(C))
		return
	if(C.hunt_disabled)
		opened = FALSE
		to_chat(H, span_warning("你已经背离零点圣域，无法使用追缉卷轴。"))
		return
	if(!C.hunt_completed && C.hunt_stage < 3 && !C.hunt_site_ok())
		C.hunt_select()
	var/was_opened = opened
	opened = TRUE
	last_whisper = world.time
	if(!was_opened)
		H.playsound_local(H, 'sound/items/book_page.ogg', 20, TRUE)
	ui_interact(H)

/obj/item/chrono_hunt_writ/rmb_self(mob/user)
	if(!opened)
		return
	opened = FALSE
	SStgui.close_uis(src)
	var/mob/living/carbon/human/H = get_hunt_bearer()
	if(H && !QDELETED(H))
		H.playsound_local(H, 'sound/items/book_page.ogg', 20, TRUE)
	to_chat(user, span_notice("你将「零点圣域追缉卷轴」卷起合拢，低语随之停止。"))
