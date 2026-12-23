#define Z121_STAR_REPLY_TIME (15 SECONDS)

// 圣所与其他预留空间可能处于同一层，星影不能越过圣所边界。
/proc/in_star_echo_range(turf/center, turf/position, radius)
	if(!center || !position || position.z != center.z || get_dist(position, center) > radius)
		return FALSE
	return center.loc == position.loc || (!istype(center.loc, /area/rogue/star_sanctuary) && !istype(position.loc, /area/rogue/star_sanctuary))

/obj/effect/temp_visual/z121_star_field/rewind
	name = "昨日重现"
	glyph = "rewind"
	color = "#9affdf"
	var/list/echoes = list()

/obj/effect/temp_visual/z121_star_field/rewind/Initialize(mapload, mob/living/carbon/human/caster)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	for(var/mob/living/carbon/human/actor in range(radius, src))
		if(QDELETED(actor) || actor.stat == DEAD || !isturf(actor.loc) || actor.is_shapeshift_shell())
			continue
		if(!in_star_echo_range(loc, actor.loc, radius))
			continue
		echoes += new /datum/z121_star_echo(actor, src)
		to_chat(actor, span_notice("星光在脚下留下了我的影子。三十秒后，若我还在星域里，新伤便会消退。若归途无阻，我也会回到这里。"))
		actor.z121_combat_ai?.star_notice(src)
	if(!length(echoes))
		to_chat(caster, span_warning("星域中没有可以留下星影的活人。"))
		return INITIALIZE_HINT_QDEL
	addtimer(CALLBACK(src, PROC_REF(warn_return)), duration - 5 SECONDS)

/obj/effect/temp_visual/z121_star_field/rewind/proc/warn_return()
	for(var/datum/z121_star_echo/echo as anything in echoes)
		var/mob/living/carbon/human/actor = echo.body_ref.resolve()
		if(actor && actor.stat != DEAD && echo.still_bound(actor))
			to_chat(actor, span_notice("还有五秒。星影正伸手迎接我……"))
		if(echo.shadow)
			animate(echo.shadow, alpha = 190, pixel_y = 6, time = 5 SECONDS, easing = SINE_EASING)

/obj/effect/temp_visual/z121_star_field/rewind/timed_out()
	// 每道星影自行处理回魂邀请，不让任何一人的回答延迟其他人的归返。
	var/list/returning = echoes
	echoes = list()
	for(var/datum/z121_star_echo/echo as anything in returning)
		echo.return_or_invite()
	return ..()

/obj/effect/temp_visual/z121_star_field/rewind/Destroy()
	for(var/datum/z121_star_echo/echo as anything in echoes)
		qdel(echo)
	echoes = null
	return ..()

/obj/effect/z121_star_shadow
	name = "昨日的星影"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/z121_star_shadow/Initialize(mapload, mob/living/carbon/human/actor)
	. = ..()
	// 只取绘制时的外观，不创建身体、装备或容器副本。
	appearance = actor.appearance
	name = initial(name)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = BELOW_MOB_LAYER
	appearance_flags = KEEP_TOGETHER
	alpha = min(actor.alpha, 90)
	color = "#88ffed"
	add_filter("star_echo", 1, list("type" = "outline", "size" = 1, "color" = "#a1ffe4"))

/obj/effect/z121_star_shadow/ex_act(severity, target)
	return

/datum/z121_star_echo
	var/datum/weakref/body_ref
	var/datum/weakref/mind_ref
	var/datum/weakref/caster_ref
	var/datum/weakref/brain_ref
	var/owner_key
	var/turf/center
	var/turf/origin
	var/radius
	var/started
	var/obj/effect/z121_star_shadow/shadow
	var/list/limb_damage = list()
	var/list/old_wounds = list()
	var/oxygen_loss
	var/toxin_loss
	var/clone_loss
	var/blood
	var/death_time
	var/reply_deadline
	var/client/respondent

/datum/z121_star_echo/New(mob/living/carbon/human/actor, obj/effect/temp_visual/z121_star_field/rewind/field)
	body_ref = WEAKREF(actor)
	if(actor.mind)
		mind_ref = WEAKREF(actor.mind)
	owner_key = actor.ckey || ckey(actor.mind?.key)
	var/obj/item/organ/brain/brain = actor.getorganslot(ORGAN_SLOT_BRAIN)
	if(brain)
		brain_ref = WEAKREF(brain)
	caster_ref = field.caster_ref
	center = get_turf(field)
	radius = field.radius
	origin = actor.loc
	started = world.time
	shadow = new(origin, actor)
	new /obj/effect/temp_visual/star_fx(origin, "rewind", 12, field.color)
	for(var/obj/item/bodypart/limb as anything in actor.bodyparts)
		limb_damage[WEAKREF(limb)] = list(limb.brute_dam, limb.burn_dam)
	for(var/datum/wound/wound as anything in actor.get_wounds())
		old_wounds[WEAKREF(wound)] = TRUE
	oxygen_loss = actor.getOxyLoss()
	toxin_loss = actor.getToxLoss()
	clone_loss = actor.getCloneLoss()
	blood = actor.get_blood_volume()

/datum/z121_star_echo/Destroy()
	QDEL_NULL(shadow)
	respondent = null
	limb_damage = null
	old_wounds = null
	return ..()

/datum/z121_star_echo/proc/still_bound(mob/living/carbon/human/actor)
	if(QDELETED(actor) || actor.is_shapeshift_shell() || !isturf(actor.loc) || !origin || !in_star_echo_range(center, actor.loc, radius))
		return FALSE
	var/datum/mind/original_mind = mind_ref?.resolve()
	if(mind_ref && (!original_mind || original_mind.current != actor))
		return FALSE
	return actor.mind == original_mind && (!actor.client || actor.ckey == owner_key)

// 禁止传送只限制位移。星影仍能在原身所在的位置回溯伤势。
/datum/z121_star_echo/proc/can_relocate(mob/living/carbon/human/actor)
	if(actor.anchored || actor.buckled || actor.has_buckled_mobs() || HAS_TRAIT(actor, TRAIT_NO_TELEPORT))
		return FALSE
	var/turf/current = actor.loc
	var/area/start_area = get_area(actor)
	var/area/destination = get_area(origin)
	if(!start_area || !destination || start_area.noteleport || destination.noteleport || current.is_transition_turf())
		return FALSE
	return isfloorturf(origin) && !islava(origin) && !origin.is_transition_turf() && !is_blocked_turf(origin, TRUE) && !(locate(/obj/effect/portal) in origin)

/datum/z121_star_echo/proc/return_or_invite()
	QDEL_NULL(shadow)
	var/mob/living/carbon/human/actor = body_ref.resolve()
	if(!still_bound(actor))
		qdel(src)
		return
	if(actor.stat != DEAD)
		if(resolve_position(actor) && actor.stat != DEAD)
			var/before = actor.health
			rewind_damage(actor)
			var/datum/z121_ai_fight/session = actor.z121_combat_ai
			if(session?.pilot_can_act())
				session.spell_event("昨日重现", "留影结算", actor.health > before ? "确认自身生命恢复" : "已结算，未确认生命增加")
			if(actor.loc == origin)
				to_chat(actor, span_notice("鲜血回流，我与那道星影重合了。"))
			else
				to_chat(actor, span_notice("归途受阻，星影却循着我的脚步赶来，抚平了新伤。"))
		qdel(src)
		return

	death_time = actor.timeofdeath
	var/mob/soul = willing_candidate(actor)
	if(!soul)
		qdel(src)
		return
	respondent = soul.client
	reply_deadline = world.time + Z121_STAR_REPLY_TIME
	tgui_alert_async(soul, "星影还记得你活着的模样。愿意回到原身，承受复生后的虚弱吗？若无法传送，你将在遗体所在处醒来。十五秒内若不回应，星影便会消散。", "昨日重现", list("愿意归返", "不愿归返"), CALLBACK(src, PROC_REF(answer)), Z121_STAR_REPLY_TIME, FALSE)
	QDEL_IN(src, Z121_STAR_REPLY_TIME)

// 先复查所有不依赖心智在线状态的条件。冥界游魂、其他身体和无权返身的观察者不能借此转移。
/datum/z121_star_echo/proc/willing_candidate(mob/living/carbon/human/actor)
	var/mob/living/carbon/human/caster = caster_ref.resolve()
	if(!caster || caster == actor || !owner_key || actor.stat != DEAD || death_time < started || actor.timeofdeath != death_time)
		return
	if(!actor.mind || ckey(actor.mind.key) != owner_key || actor.suiciding || actor.buried || actor.funeral || (actor.mob_biotypes & MOB_UNDEAD))
		return
	if(HAS_TRAIT(actor, TRAIT_DNR) || HAS_TRAIT(actor, TRAIT_NECRAS_VOW) || actor.has_foreign_brain())
		return
	var/obj/item/bodypart/head/head = actor.get_bodypart(BODY_ZONE_HEAD)
	if(!head || head.rotted || head.skeletonized || head.brainkill || !actor.getorganslot(ORGAN_SLOT_HEART))
		return
	var/obj/item/organ/brain/brain = brain_ref?.resolve()
	if(!brain || actor.getorganslot(ORGAN_SLOT_BRAIN) != brain)
		return
	if(actor.client && actor.mind.active && actor.ckey == owner_key)
		return actor
	var/mob/dead/observer/ghost = actor.get_ghost(FALSE, TRUE)
	if(ghost?.client && ghost.ckey == owner_key && ghost.mind == actor.mind && ghost.can_reenter_corpse && !actor.key)
		return ghost

/datum/z121_star_echo/proc/answer(choice)
	if(QDELETED(src) || world.time >= reply_deadline || choice != "愿意归返" || !respondent)
		return
	reply_deadline = 0
	var/mob/living/carbon/human/actor = body_ref.resolve()
	if(!still_bound(actor))
		return
	var/mob/soul = willing_candidate(actor)
	if(!soul || soul.client != respondent)
		return
	if(isobserver(soul))
		var/mob/dead/observer/ghost = soul
		if(!ghost.reenter_corpse())
			return
	var/mob/living/carbon/human/caster = caster_ref.resolve()
	if(!caster || !still_bound(actor) || actor.client != respondent || !actor.check_revive(caster))
		return
	if(!resolve_position(actor) || actor.stat != DEAD || actor.timeofdeath != death_time || actor.client != respondent || !actor.check_revive(caster))
		return
	rewind_damage(actor)
	if(!actor.revive(full_heal = FALSE, admin_revive = FALSE))
		to_chat(actor, span_warning("星光散去了。这具身体已无法承受生命。"))
		return
	actor.mind?.remove_antag_datum(/datum/antagonist/zombie)
	actor.remove_status_effect(/datum/status_effect/debuff/rotted_zombie)
	actor.apply_status_effect(/datum/status_effect/debuff/revived)
	actor.visible_message(span_notice("[actor]胸口亮起一点星光，随即深吸了一口气。"), span_notice("我听见了自己的心跳。"))
	log_game("[key_name(caster)]通过昨日重现让[key_name(actor)]自愿归返。")
	qdel(src)

/datum/z121_star_echo/proc/resolve_position(mob/living/carbon/human/actor)
	var/turf/start = actor.loc
	if(start != origin && can_relocate(actor))
		do_teleport(actor, origin, channel = TELEPORT_CHANNEL_MAGIC, forced = FALSE)
	// 传送可能被拦截。只接受留在原地或抵达星影，重新核对范围和灵魂归属。
	if(!still_bound(actor) || (actor.loc != start && actor.loc != origin))
		return FALSE
	if(actor.loc != start)
		new /obj/effect/temp_visual/star_fx(start, "spark", 8, "#95ffe6")
	new /obj/effect/temp_visual/star_fx(actor.loc, "rewind", 12, "#d4fff2", 1.6)
	return TRUE

// 按原肢体而非总伤害恢复。已经治好的旧伤不重开，断肢和移植件不重造。
/datum/z121_star_echo/proc/rewind_damage(mob/living/carbon/human/actor)
	var/multiplier = actor.has_status_effect(/datum/status_effect/buff/fortify) ? 1.5 : 1
	for(var/obj/item/bodypart/limb as anything in actor.bodyparts)
		var/list/saved = limb_damage[WEAKREF(limb)]
		if(!saved)
			continue
		var/brute = max(0, limb.brute_dam - saved[1])
		var/burn = max(0, limb.burn_dam - saved[2])
		if(brute || burn)
			limb.heal_damage(brute / multiplier, burn / multiplier, 0, null, FALSE)
	for(var/datum/wound/wound as anything in actor.get_wounds())
		if(!QDELETED(wound) && !old_wounds[WEAKREF(wound)] && wound.whp > 0 && (!wound.bodypart_owner || limb_damage[WEAKREF(wound.bodypart_owner)]))
			wound.heal_wound(wound.whp)
	actor.setOxyLoss(min(oxygen_loss, actor.getOxyLoss()), FALSE)
	actor.setToxLoss(min(toxin_loss, actor.getToxLoss()), FALSE)
	actor.setCloneLoss(min(clone_loss, actor.getCloneLoss()), FALSE)
	actor.set_blood_volume(max(blood, actor.get_blood_volume()))
	actor.updatehealth()
	actor.update_damage_overlays()

#undef Z121_STAR_REPLY_TIME
