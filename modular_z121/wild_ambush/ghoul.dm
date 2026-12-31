/mob/living/carbon/human/species/human/northern/z121_ghoul
	name = "食尸鬼"
	aggressive = TRUE
	mode = NPC_AI_IDLE
	wander = FALSE
	ambushable = FALSE
	faction = list("undead")
	npc_jump_chance = 0
	possible_rmb_intents = list()
	base_intents = list(INTENT_HELP, INTENT_DISARM, INTENT_GRAB, /datum/intent/unarmed/claw)
	var/outfit_ready = FALSE
	COOLDOWN_DECLARE(z121_grab_cooldown)

/mob/living/carbon/human/species/human/northern/z121_ghoul/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(after_creation)), 1)

/mob/living/carbon/human/species/human/northern/z121_ghoul/after_creation()
	if(outfit_ready || QDELETED(src) || stat == DEAD)
		return
	..()
	name = initial(name)
	real_name = name
	STASTR = 10
	STACON = 8
	STASPD = 8
	STAPER = 10
	STAINT = 2
	STAWIL = 10
	STALUC = 10
	adjust_skillrank(/datum/skill/combat/unarmed, 2 - get_skill_level(/datum/skill/combat/unarmed), TRUE)
	adjust_skillrank(/datum/skill/combat/wrestling, 1 - get_skill_level(/datum/skill/combat/wrestling), TRUE)

	// 先设亡灵再标记腐败，保留可用的手脚和原生的断肢、割肉判定。
	mob_biotypes |= MOB_UNDEAD
	ADD_TRAIT(src, TRAIT_NOMOOD, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_NOHUNGER, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_NOBREATH, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_NOPAIN, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_EASYDISMEMBER, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_SILVER_WEAK, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_STRONGBITE, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_ZOMBIE_IMMUNE, TRAIT_GENERIC)
	set_skin_tone(SKIN_COLOR_ROT)
	var/obj/item/bodypart/head/head_part = get_bodypart(BODY_ZONE_HEAD)
	if(head_part)
		head_part.no_head_bounty = TRUE
	for(var/obj/item/bodypart/part as anything in bodyparts)
		part.set_rotted(TRUE)
		part.update_disabled()
	equipOutfit(/datum/outfit/z121_ghoul)
	update_a_intents()
	queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	outfit_ready = TRUE

/mob/living/carbon/human/species/human/northern/z121_ghoul/process_ai()
	if(!outfit_ready)
		return stat == DEAD
	if(mode == NPC_AI_HUNT && QDELETED(target))
		back_to_idle()
	return ..()

/datum/outfit/z121_ghoul
	name = "食尸鬼"
	armor = /obj/item/clothing/suit/roguetown/shirt/rags
	pants = /obj/item/clothing/under/roguetown/tights/vagrant

/mob/living/carbon/human/species/human/northern/z121_ghoul/equip_item(obj/item/I)
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_ghoul/npc_try_jump_to(atom/jump_destination)
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_ghoul/npc_try_backstep()
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_ghoul/do_best_melee_attack(mob/living/victim)
	if(!has_active_hand() || get_active_held_item() || check_arm_grabbed(active_hand_index))
		swap_hand()
		if(!has_active_hand() || get_active_held_item() || check_arm_grabbed(active_hand_index))
			return FALSE
	used_hand = active_hand_index
	if(ishuman(victim) && COOLDOWN_FINISHED(src, z121_grab_cooldown) && prob(20))
		var/obj/item/bodypart/arm = z121_pick_grab_arm(victim)
		if(arm)
			z121_grab_arm(victim, arm)
			return TRUE
	rog_intent_change(4)
	var/delay = used_intent.clickcd
	UnarmedAttack(victim, TRUE)
	changeNext_move(delay)
	return TRUE

/mob/living/carbon/human/species/human/northern/z121_ghoul/proc/z121_pick_grab_arm(mob/living/carbon/human/prey)
	if(pulling || mouth || get_inactive_held_item() || !(mobility_flags & MOBILITY_STAND))
		return
	if(!has_hand_for_held_index(1, TRUE) || !has_hand_for_held_index(2, TRUE) || check_arm_grabbed(get_inactive_hand_index()))
		return
	var/list/arms = list()
	for(var/zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM))
		var/obj/item/bodypart/arm = prey.get_bodypart(zone)
		// 原生抓取会优先抓住嵌入物并升级抓握。
		if(arm && !length(arm.embedded_objects))
			arms += arm
	if(length(arms))
		return pick(arms)

/mob/living/carbon/human/species/human/northern/z121_ghoul/proc/z121_grab_arm(mob/living/carbon/human/prey, obj/item/bodypart/arm)
	COOLDOWN_START(src, z121_grab_cooldown, 6 SECONDS)
	zone_selected = arm.body_zone
	rog_intent_change(3)
	UnarmedAttack(prey, TRUE)
	changeNext_move(CLICK_CD_GRABBING)
	var/obj/item/grabbing/grip = get_active_held_item()
	if(!istype(grip) || grip.grabbee != src || grip.grabbed != prey)
		// 涂油等判定可在建立拉扯后、创建手部抓握物前失败。
		if(!grip && !get_inactive_held_item() && pulling == prey && prey?.pulledby == src)
			stop_pulling()
		aftermiss()
		return

	// 原生挣脱可能在抓取时立即生效。后续用本次的抓握物和手臂识别抢抓、断臂和换手。
	var/datum/callback/checks = CALLBACK(src, PROC_REF(z121_can_bite_arm), prey, arm, grip)
	if(checks.Invoke())
		playsound(src, 'sound/vo/mobs/zombie/idle (1).ogg', 65, TRUE)
		prey.visible_message(span_danger("[src]低吼一声，张口扑向[prey]的[parse_zone(arm.body_zone)]！"), span_userdanger("[src]低吼着要咬我的[parse_zone(arm.body_zone)]！快挣脱！"))
		if(do_after(src, 1 SECONDS, progress = FALSE, extra_checks = checks) && checks.Invoke())
			zone_selected = arm.body_zone
			var/datum/intent/bite/bite = new(src)
			bite.on_mmb(prey, src)
			qdel(bite)
			// 咬击即使被护甲挡住也可能留下口部抓握，不能让它进入续咬。
			var/obj/item/grabbing/bite/jaws = mouth
			if(istype(jaws) && jaws.grabbee == src && jaws.grabbed == prey)
				qdel(jaws)
	if(!QDELETED(src) && !QDELETED(grip) && is_holding(grip) && grip.grabbee == src && grip.grabbed == prey)
		dropItemToGround(grip)

/mob/living/carbon/human/species/human/northern/z121_ghoul/proc/z121_can_bite_arm(mob/living/carbon/human/prey, obj/item/bodypart/arm, obj/item/grabbing/grip)
	if(QDELETED(prey) || QDELETED(arm) || QDELETED(grip) || client || rts_order || target != prey || mode != NPC_AI_HUNT)
		return FALSE
	if(IsDeadOrIncap() || !(mobility_flags & MOBILITY_STAND) || mouth || !can_bite() || !Adjacent(prey) || !should_target(prey))
		return FALSE
	if(pulling != prey || prey.pulledby != src || grip != get_active_held_item() || grip.grabbee != src || grip.grabbed != prey)
		return FALSE
	if(grip.limb_grabbed != arm || arm.owner != prey || !(grip in arm.grabbedby))
		return FALSE
	return has_hand_for_held_index(1, TRUE) && has_hand_for_held_index(2, TRUE) && !check_arm_grabbed(1) && !check_arm_grabbed(2)
